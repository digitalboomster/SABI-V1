import 'package:flutter/foundation.dart';
import '../errors/app_exceptions.dart';
import 'openai_service.dart';

/// AI Orchestration Service
/// Routes all AI requests to OpenAI
enum AIUseCase {
  conversational, // OpenAI - best for conversations
  fastAnalysis, // OpenAI - fast responses
  marketSentiment, // OpenAI - market analysis
  predictiveInsights, // OpenAI - forward-looking analysis
  newsRelevance, // OpenAI - news analysis
}

/// AI Orchestration Service - OpenAI-only routing
class AIOrchestrationService {
  final OpenAIService _openAIService;

  AIOrchestrationService({
    OpenAIService? openAIService,
  }) : _openAIService = openAIService ?? OpenAIService();

  /// Generate response using OpenAI
  Future<String> generateResponse({
    required AIUseCase useCase,
    required String systemPrompt,
    required String userMessage,
    List<ChatMessage>? conversationHistory,
    Map<String, dynamic>? contextData,
    double? temperature,
    int? maxTokens,
  }) async {
    try {
      return await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userMessage,
        conversationHistory: conversationHistory ?? const [],
        temperature: temperature ?? 0.7,
        maxTokens: maxTokens ?? 500,
      );
    } catch (e) {
      debugPrint('⚠️ OpenAI service failed: $e');
      throw AppError('OpenAI service error: $e');
    }
  }

  /// Generate market analysis (uses OpenAI)
  Future<String> generateMarketAnalysis({
    required String symbol,
    required Map<String, dynamic> priceData,
    Map<String, dynamic>? technicalIndicators,
  }) async {
    final systemPrompt = '''You are a financial analyst for Savvy Bee Invest, a Nigerian investment platform.
Provide concise, actionable market analysis in 2-3 sentences.
Focus on:
- Current price trends
- Key technical indicators
- Nigerian market context (if applicable)
- Risk assessment
Be professional and clear.''';

    final userPrompt = '''Analyze ${symbol}:
Current Price: \$${priceData['price']}
Change: ${priceData['changePercent']}%
Volume: ${priceData['volume']}
${technicalIndicators != null ? 'Technical Indicators: ${technicalIndicators.toString()}' : ''}

Provide a brief market analysis.''';

    return await _openAIService.generateChatCompletion(
      systemPrompt: systemPrompt,
      userMessage: userPrompt,
      temperature: 0.5,
      maxTokens: 200,
    );
  }

  /// Generate quick insight (uses OpenAI)
  Future<String> generateQuickInsight({
    required String context,
    required Map<String, dynamic> data,
  }) async {
    final systemPrompt = '''You are an AI assistant for Savvy Bee Invest.
Provide concise, one-sentence insights based on portfolio or market data.
Be specific and actionable.''';

    final userPrompt = '''Context: $context
Data: ${data.toString()}
Provide a one-sentence insight.''';

    return await _openAIService.generateChatCompletion(
      systemPrompt: systemPrompt,
      userMessage: userPrompt,
      temperature: 0.6,
      maxTokens: 100,
    );
  }

  /// Generate conversational response (uses OpenAI)
  Future<String> generateConversationalResponse({
    required String systemPrompt,
    required String userMessage,
    List<ChatMessage>? conversationHistory,
    double? temperature,
    int? maxTokens,
  }) async {
    return await _openAIService.generateChatCompletion(
      systemPrompt: systemPrompt,
      userMessage: userMessage,
      conversationHistory: conversationHistory ?? const [],
      temperature: temperature ?? 0.7,
      maxTokens: maxTokens ?? 500,
    );
  }

  /// Generate sentiment analysis (uses OpenAI)
  Future<String> generateSentimentAnalysis({
    required String symbol,
    required Map<String, dynamic> priceData,
    List<String>? newsHeadlines,
  }) async {
    final systemPrompt = '''You are a market sentiment analyst for Savvy Bee Invest, a Nigerian investment platform.
Analyze market sentiment based on price movements and news.
Provide insights on:
- Overall sentiment (bullish/bearish/neutral)
- Key drivers
- Nigerian market implications
- Risk factors
Be concise and actionable (2-3 paragraphs).''';

    final newsContext = newsHeadlines != null && newsHeadlines.isNotEmpty
        ? '\nRecent News:\n${newsHeadlines.map((h) => '- $h').join('\n')}'
        : '';

    final userPrompt = '''Analyze market sentiment for ${symbol}:
Current Price: \$${priceData['price']}
Change: ${priceData['changePercent']}%
Volume: ${priceData['volume']}
High: \$${priceData['high']}
Low: \$${priceData['low']}$newsContext

Provide a sentiment analysis.''';

    return await _openAIService.generateChatCompletion(
      systemPrompt: systemPrompt,
      userMessage: userPrompt,
      temperature: 0.6,
      maxTokens: 300,
    );
  }

  /// Generate predictive insights (uses OpenAI)
  Future<String> generatePredictiveInsights({
    required String context,
    required Map<String, dynamic> historicalData,
    required Map<String, dynamic> currentMetrics,
  }) async {
    final systemPrompt = '''You are a predictive analyst for Savvy Bee Invest.
Analyze historical patterns and current metrics to provide forward-looking insights.
Focus on:
- Likely short-term trends
- Potential risks
- Opportunities
- Time horizon considerations
Be data-driven and realistic (1-2 paragraphs).''';

    final userPrompt = '''Context: $context
Historical Data: ${historicalData.toString()}
Current Metrics: ${currentMetrics.toString()}
Provide predictive insights.''';

    return await _openAIService.generateChatCompletion(
      systemPrompt: systemPrompt,
      userMessage: userPrompt,
      temperature: 0.5,
      maxTokens: 250,
    );
  }
}
