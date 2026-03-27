import 'dart:async';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import 'openai_service.dart';

/// AI Test Service - Verifies OpenAI API is working correctly
class AITestService {
  final OpenAIService _openAIService;

  AITestService({
    OpenAIService? openAIService,
  }) : _openAIService = openAIService ?? OpenAIService();

  /// Test OpenAI API connection
  Future<AITestResult> testOpenAI() async {
    try {
      if (!AppConfig.isOpenAiConfigured) {
        return AITestResult(
          service: 'OpenAI',
          isWorking: false,
          error: 'API key not configured',
        );
      }

      final testPrompt = 'Say "OpenAI is working" if you can read this.';
      final response = await _openAIService.generateChatCompletion(
        systemPrompt: 'You are a test assistant.',
        userMessage: testPrompt,
        maxTokens: 20,
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('OpenAI API timeout');
        },
      );

      if (response.toLowerCase().contains('working') ||
          response.toLowerCase().contains('openai')) {
        return AITestResult(
          service: 'OpenAI',
          isWorking: true,
          response: response,
        );
      } else {
        return AITestResult(
          service: 'OpenAI',
          isWorking: false,
          error: 'Unexpected response: $response',
        );
      }
    } catch (e) {
      return AITestResult(
        service: 'OpenAI',
        isWorking: false,
        error: e.toString(),
      );
    }
  }

  /// Test OpenAI API
  Future<Map<String, AITestResult>> testAll() async {
    final results = <String, AITestResult>{};

    if (kDebugMode) {
      debugPrint('🧪 Testing OpenAI API...');
    }

    // Test OpenAI
    final openAIResult = await testOpenAI();
    results['openai'] = openAIResult;

    if (kDebugMode) {
      debugPrint(
        '${openAIResult.isWorking ? '✅' : '❌'} OpenAI: ${openAIResult.isWorking ? 'Working' : openAIResult.error}',
      );
    }

    return results;
  }
}

/// AI Test Result
class AITestResult {
  final String service;
  final bool isWorking;
  final String? response;
  final String? error;

  AITestResult({
    required this.service,
    required this.isWorking,
    this.response,
    this.error,
  });
}
