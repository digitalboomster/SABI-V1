import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../errors/app_exceptions.dart';
import '../utils/retry_helper.dart';
import '../utils/circuit_breaker.dart';

/// Chat Message Model
class ChatMessage {
  final String role; // 'system', 'user', 'assistant'
  final String content;

  const ChatMessage({
    required this.role,
    required this.content,
  });

  Map<String, dynamic> toJson() => {
        'role': role,
        'content': content,
      };
}

/// OpenAI Service - Handles all OpenAI API interactions
class OpenAIService {
  final Dio _httpClient;
  final String _apiKey;
  final CircuitBreaker _circuitBreaker;

  OpenAIService({
    Dio? httpClient,
    String? apiKey,
  })  : _httpClient = httpClient ?? Dio(),
        _apiKey = apiKey ?? AppConfig.openAiApiKey,
        _circuitBreaker = CircuitBreakerManager().getBreaker(
          'openai',
          failureThreshold: 5,
          timeout: const Duration(seconds: 30),
          resetTimeout: const Duration(seconds: 60),
        ) {
    _setupHttpClient();
  }

  void _setupHttpClient() {
    _httpClient.options.baseUrl = AppConfig.openAiBaseUrl;
    _httpClient.options.headers = {
      'Authorization': 'Bearer $_apiKey',
      'Content-Type': 'application/json',
    };
    _httpClient.options.connectTimeout = const Duration(seconds: 30);
    _httpClient.options.receiveTimeout = const Duration(seconds: 30);
  }

  /// Generate chat completion (conversational AI)
  Future<String> generateChatCompletion({
    required String systemPrompt,
    required String userMessage,
    List<ChatMessage> conversationHistory = const [],
    double temperature = AppConfig.defaultTemperature,
    int maxTokens = AppConfig.defaultMaxTokens,
  }) async {
    if (!AppConfig.isOpenAiConfigured) {
      debugPrint('❌ OpenAI API key not configured');
      throw AppError('OpenAI API key not configured');
    }
    
    debugPrint('🤖 OpenAI: Starting chat completion...');

    // Use circuit breaker and retry logic
    return RetryHelper.retry(
      operation: () => _circuitBreaker.execute(() async {
        try {
          return await _generateChatCompletionInternal(
            systemPrompt: systemPrompt,
            userMessage: userMessage,
            conversationHistory: conversationHistory,
            temperature: temperature,
            maxTokens: maxTokens,
          );
        } catch (e) {
          // Re-throw to let circuit breaker track failures
          rethrow;
        }
      }),
      config: RetryConfig.api,
      operationName: 'generateChatCompletion',
    );
  }

  /// Internal chat completion (without retry/circuit breaker)
  Future<String> _generateChatCompletionInternal({
    required String systemPrompt,
    required String userMessage,
    List<ChatMessage> conversationHistory = const [],
    double temperature = AppConfig.defaultTemperature,
    int maxTokens = AppConfig.defaultMaxTokens,
  }) async {
    try {
      final messages = <Map<String, dynamic>>[
        {'role': 'system', 'content': systemPrompt},
        ...conversationHistory.map((msg) => msg.toJson()),
        {'role': 'user', 'content': userMessage},
      ];

      final response = await _httpClient.post(
        '/chat/completions',
        data: {
          'model': AppConfig.openAiModel,
          'messages': messages,
          'temperature': temperature,
          'max_tokens': maxTokens,
        },
      );

      if (response.statusCode == 200) {
        final choices = response.data['choices'] as List;
        if (choices.isNotEmpty) {
          final content = choices[0]['message']['content'] as String;
          debugPrint('✅ OpenAI: Response received (${content.length} chars)');
          return content.trim();
        } else {
          debugPrint('❌ OpenAI: No choices in response');
          throw AppError('No response from OpenAI');
        }
      } else {
        debugPrint('❌ OpenAI: HTTP ${response.statusCode} - ${response.data}');
        throw NetworkException(
          'OpenAI API error: ${response.statusCode}',
          originalError: response.data,
        );
      }
    } on DioException catch (e) {
      debugPrint('❌ OpenAI: DioException - ${e.type} - ${e.message}');
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw NetworkException(
          'Request timeout. Please try again.',
          originalError: e,
        );
      } else if (e.type == DioExceptionType.badResponse) {
        final statusCode = e.response?.statusCode;
        debugPrint('❌ OpenAI: Bad response - Status $statusCode');
        if (statusCode == 429) {
          throw NetworkException(
            'Rate limit exceeded. Please try again later.',
            originalError: e,
          );
        } else if (statusCode == 401) {
          debugPrint('❌ OpenAI: Invalid API key');
          throw AppError('Invalid API key. Please check configuration.');
        } else {
          throw NetworkException(
            'OpenAI API error: $statusCode',
            originalError: e,
          );
        }
      } else {
        throw NetworkException(
          'Network error: ${e.message}',
          originalError: e,
        );
      }
    } catch (e) {
      debugPrint('❌ OpenAI: Unexpected error - $e');
      if (e is AppException) {
        rethrow;
      }
      throw AppError('Unexpected error: ${e.toString()}', originalError: e);
    }
  }

  /// Generate simple response from prompt (no conversation history)
  Future<String> generateResponse(
    String prompt, {
    String? systemPrompt,
    double temperature = AppConfig.defaultTemperature,
    int maxTokens = AppConfig.defaultMaxTokens,
  }) async {
    return generateChatCompletion(
      systemPrompt: systemPrompt ??
          'You are a helpful AI assistant for Savvy Bee Invest, an investment platform for Nigerian investors.',
      userMessage: prompt,
      conversationHistory: const [],
      temperature: temperature,
      maxTokens: maxTokens,
    );
  }

  /// Stream chat completion (for real-time UI updates)
  /// Note: Simplified implementation - for production, use proper SSE parsing
  Stream<String> streamChatCompletion({
    required String systemPrompt,
    required String userMessage,
    List<ChatMessage> conversationHistory = const [],
    double temperature = AppConfig.defaultTemperature,
    int maxTokens = AppConfig.defaultMaxTokens,
  }) async* {
    if (!AppConfig.isOpenAiConfigured) {
      throw AppError('OpenAI API key not configured');
    }

    // For now, return non-streaming response
    // Full SSE streaming can be implemented later
    try {
      final response = await generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userMessage,
        conversationHistory: conversationHistory,
        temperature: temperature,
        maxTokens: maxTokens,
      );

      // Simulate streaming by yielding chunks
      const chunkSize = 20;
      for (int i = 0; i < response.length; i += chunkSize) {
        final end = (i + chunkSize < response.length) ? i + chunkSize : response.length;
        yield response.substring(i, end);
        await Future.delayed(const Duration(milliseconds: 50)); // Simulate streaming delay
      }
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException('Stream error: ${e.toString()}', originalError: e);
    }
  }
}

