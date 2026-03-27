import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../../portfolio/models/portfolio_allocation.dart';
import '../../../core/services/openai_service.dart';
import '../../../core/services/ai_cache_service.dart';
import '../../../core/errors/app_exceptions.dart';

/// AI Explanation Service - Generates explainable AI explanations for portfolios
class AIExplanationService {
  final OpenAIService _openAIService;
  final AICacheService _cacheService;

  AIExplanationService({
    OpenAIService? openAIService,
    AICacheService? cacheService,
  })  : _openAIService = openAIService ?? OpenAIService(),
        _cacheService = cacheService ?? AICacheService();

  /// Generate teachable moment (educational content)
  Future<Map<String, dynamic>> generateTeachableMoment({
    required PortfolioRecommendation portfolio,
    required RiskProfile riskProfile,
  }) async {
    try {
      final systemPrompt = '''You are an educational AI assistant for Savvy Bee Invest, serving Nigerian investors. Your goal is to create teachable moments that help users understand investment concepts.

Your approach:
- Explain one key concept related to the portfolio
- Use simple, clear language
- Connect it to the user's portfolio
- Keep it to 2-3 sentences, max 150 words
- Make it actionable and relevant''';

      final userPrompt = '''Generate a teachable moment for a ${riskProfile.riskCategory} investor with this portfolio:
Expected Return: ${portfolio.expectedReturn.toStringAsFixed(1)}%
Expected Volatility: ${portfolio.expectedVolatility.toStringAsFixed(1)}%
Allocations: ${portfolio.allocations.map((a) => '${a.percentage.toStringAsFixed(1)}% ${a.assetClass}').join(', ')}

Focus on one key concept that would help this investor understand their portfolio better.''';

      final response = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 200,
      );

      return {
        'content': response.trim(),
        'topic': 'Portfolio Diversification', // Could be extracted from AI response
      };
    } catch (e) {
      debugPrint('Error generating teachable moment: $e');
      return {
        'content': 'Diversification across multiple asset classes helps reduce risk while maintaining growth potential. Your portfolio is designed to balance these factors based on your risk profile.',
        'topic': 'Diversification',
      };
    }
  }

  /// Generate quiz question related to portfolio
  Future<Map<String, dynamic>> generateQuizQuestion({
    required PortfolioRecommendation portfolio,
    required RiskProfile riskProfile,
  }) async {
    try {
      final systemPrompt = '''You are an educational AI assistant for Savvy Bee Invest. Generate a multiple-choice quiz question that helps users understand their portfolio.

Format your response as:
QUESTION: [the question]
OPTIONS:
A) [option 1]
B) [option 2]
C) [option 3]
D) [option 4]
ANSWER: [the correct option letter]

Keep the question relevant to the portfolio and educational.''';

      final userPrompt = '''Generate a quiz question about portfolio investing for a ${riskProfile.riskCategory} investor with:
Expected Return: ${portfolio.expectedReturn.toStringAsFixed(1)}%
Expected Volatility: ${portfolio.expectedVolatility.toStringAsFixed(1)}%
Allocations: ${portfolio.allocations.map((a) => '${a.percentage.toStringAsFixed(1)}% ${a.assetClass}').join(', ')}''';

      final response = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.8,
        maxTokens: 300,
      );

      // Parse response
      final lines = response.split('\n');
      String? question;
      final options = <String>[];
      String? answer;

      for (final line in lines) {
        if (line.startsWith('QUESTION:')) {
          question = line.substring(9).trim();
        } else if (RegExp(r'^[A-D]\)').hasMatch(line.trim())) {
          options.add(line.trim().substring(3).trim());
        } else if (line.startsWith('ANSWER:')) {
          answer = line.substring(7).trim();
        }
      }

      // Fallback if parsing fails
      if (question == null || options.isEmpty || answer == null) {
        return _generateFallbackQuiz();
      }

      return {
        'question': question,
        'options': options,
        'answer': answer,
      };
    } catch (e) {
      debugPrint('Error generating quiz: $e');
      return _generateFallbackQuiz();
    }
  }

  Map<String, dynamic> _generateFallbackQuiz() {
    return {
      'question': 'What is the primary benefit of diversifying your portfolio across multiple asset classes?',
      'options': [
        'It guarantees higher returns',
        'It reduces risk by spreading investments',
        'It eliminates all investment losses',
        'It requires less monitoring',
      ],
      'answer': 'B) It reduces risk by spreading investments',
    };
  }

  /// Generate overall portfolio explanation (enhanced to 3 paragraphs)
  Future<String> generatePortfolioExplanation({
    required RiskProfile riskProfile,
    required PortfolioRecommendation portfolio,
  }) async {
    // Generate cache key
    final cacheKey = _cacheService.generateCacheKey(
      prompt: 'portfolio_explanation',
      context: {
        'riskCategory': riskProfile.riskCategory,
        'expectedReturn': portfolio.expectedReturn.toString(),
        'allocationsCount': portfolio.allocations.length.toString(),
      },
    );

    // Check cache first
    final cached = await _cacheService.getCachedResponse(cacheKey);
    if (cached != null) {
      return cached;
    }

    try {
      final systemPrompt = '''You are an explainable AI system for investment portfolios at Savvy Bee Invest, serving Nigerian investors. Your goal is to generate a clear, 3-paragraph narrative that explains the portfolio.

Structure:
Paragraph 1: High-level thesis - What is this portfolio designed to achieve?
Paragraph 2: What changed & why - Explain the current allocation and reasoning
Paragraph 3: Recommended action - What should the investor do next?

Your tone should be:
- Clear and educational
- Transparent about reasoning
- Focus on long-term goals
- Use Nigerian market context when relevant

Keep each paragraph to 2-3 sentences, total max 300 words.''';

      final userPrompt = _buildPortfolioExplanationPrompt(
        riskProfile: riskProfile,
        portfolio: portfolio,
      );

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 500, // Increased for 3 paragraphs
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('AI explanation timed out');
        },
      );

      // Cache the response
      await _cacheService.cacheResponse(cacheKey, aiResponse);

      debugPrint('✅ AI Explanation: Generated successfully');
      return aiResponse.trim();
    } catch (e) {
      // Fallback to static explanation
      debugPrint('⚠️ AI explanation failed, using fallback: $e');
      return _generateFallbackPortfolioExplanation(riskProfile, portfolio);
    }
  }

  /// Generate asset-by-asset rationale
  Future<String> generateAssetRationale({
    required PortfolioAllocation allocation,
    required RiskProfile riskProfile,
  }) async {
    // Generate cache key
    final cacheKey = _cacheService.generateCacheKey(
      prompt: 'asset_rationale',
      context: {
        'assetClass': allocation.assetClass,
        'percentage': allocation.percentage.toString(),
        'riskCategory': riskProfile.riskCategory,
      },
    );

    // Check cache first
    final cached = await _cacheService.getCachedResponse(cacheKey);
    if (cached != null) {
      return cached;
    }

    try {
      final systemPrompt = '''You are an explainable AI system explaining individual asset class allocations in investment portfolios for Savvy Bee Invest, serving Nigerian investors.

Your explanations should:
- Explain why this asset class was included
- Connect it to the user's risk profile
- Mention Nigerian market considerations if relevant
- Keep it concise (2-3 sentences, max 100 words)''';

      final userPrompt = '''Explain why ${allocation.percentage.toStringAsFixed(1)}% of the portfolio is allocated to ${allocation.assetClass} for a ${riskProfile.riskCategory} risk profile investor. ${allocation.description}''';

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 200,
      );

      // Cache the response
      await _cacheService.cacheResponse(cacheKey, aiResponse);

      return aiResponse.trim();
    } catch (e) {
      // Fallback to static rationale
      return _generateFallbackAssetRationale(allocation, riskProfile);
    }
  }

  /// Generate risk-return tradeoff explanation
  Future<String> generateRiskReturnExplanation({
    required RiskProfile riskProfile,
    required PortfolioRecommendation portfolio,
  }) async {
    // Generate cache key
    final cacheKey = _cacheService.generateCacheKey(
      prompt: 'risk_return_explanation',
      context: {
        'riskCategory': riskProfile.riskCategory,
        'expectedReturn': portfolio.expectedReturn.toString(),
        'expectedVolatility': portfolio.expectedVolatility.toString(),
      },
    );

    // Check cache first
    final cached = await _cacheService.getCachedResponse(cacheKey);
    if (cached != null) {
      return cached;
    }

    try {
      final systemPrompt = '''You are an explainable AI system explaining risk-return tradeoffs in investment portfolios for Savvy Bee Invest, serving Nigerian investors.

Your explanations should:
- Explain the relationship between risk and return
- Connect it to the user's risk profile
- Provide context about market expectations
- Keep it concise (2-3 sentences, max 150 words)''';

      final userPrompt =
          '''Explain the risk-return tradeoff for a ${riskProfile.riskCategory} portfolio with ${portfolio.expectedReturn.toStringAsFixed(1)}% expected return and ${portfolio.expectedVolatility.toStringAsFixed(1)}% expected volatility. Connect this to the user's risk profile.''';

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 300,
      );

      // Cache the response
      await _cacheService.cacheResponse(cacheKey, aiResponse);

      return aiResponse.trim();
    } catch (e) {
      // Fallback to static explanation
      return _generateFallbackRiskReturnExplanation(riskProfile, portfolio);
    }
  }

  /// Generate Nigerian market considerations explanation
  Future<String> generateNigerianMarketExplanation({
    required PortfolioRecommendation portfolio,
  }) async {
    // Generate cache key
    final cacheKey = _cacheService.generateCacheKey(
      prompt: 'nigerian_market_explanation',
      context: {
        'allocationsCount': portfolio.allocations.length.toString(),
      },
    );

    // Check cache first
    final cached = await _cacheService.getCachedResponse(cacheKey);
    if (cached != null) {
      return cached;
    }

    try {
      final systemPrompt = '''You are an explainable AI system explaining Nigerian market considerations for investment portfolios at Savvy Bee Invest.

Your explanations should:
- Mention Nigerian market-specific factors (inflation, currency, regulation)
- Explain how the portfolio addresses these
- Keep it concise (2-3 sentences, max 150 words)''';

      final userPrompt =
          '''Explain how this portfolio addresses Nigerian market considerations like inflation, currency devaluation risk, and SEC regulatory requirements. The portfolio has ${portfolio.allocations.length} asset classes.''';

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 300,
      );

      // Cache the response
      await _cacheService.cacheResponse(cacheKey, aiResponse);

      return aiResponse.trim();
    } catch (e) {
      // Fallback to static explanation
      return _generateFallbackNigerianMarketExplanation();
    }
  }

  /// Generate tax optimization explanation
  Future<String> generateTaxExplanation({
    required PortfolioRecommendation portfolio,
  }) async {
    // Generate cache key
    final cacheKey = _cacheService.generateCacheKey(
      prompt: 'tax_explanation',
      context: {
        'allocationsCount': portfolio.allocations.length.toString(),
      },
    );

    // Check cache first
    final cached = await _cacheService.getCachedResponse(cacheKey);
    if (cached != null) {
      return cached;
    }

    try {
      final systemPrompt = '''You are an explainable AI system explaining tax optimization strategies in investment portfolios for Savvy Bee Invest, serving Nigerian investors.

Your explanations should:
- Explain Nigerian tax rules relevant to investments
- Show how the portfolio is tax-efficient
- Keep it concise (2-3 sentences, max 150 words)''';

      final userPrompt =
          '''Explain how this portfolio is optimized for Nigerian tax rules, including capital gains tax, dividend withholding tax, and bond taxation. The portfolio has ${portfolio.allocations.length} asset classes.''';

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 300,
      );

      // Cache the response
      await _cacheService.cacheResponse(cacheKey, aiResponse);

      return aiResponse.trim();
    } catch (e) {
      // Fallback to static explanation
      return _generateFallbackTaxExplanation();
    }
  }

  /// Generate diversification benefits explanation
  Future<String> generateDiversificationExplanation({
    required PortfolioRecommendation portfolio,
  }) async {
    // Generate cache key
    final cacheKey = _cacheService.generateCacheKey(
      prompt: 'diversification_explanation',
      context: {
        'allocationsCount': portfolio.allocations.length.toString(),
      },
    );

    // Check cache first
    final cached = await _cacheService.getCachedResponse(cacheKey);
    if (cached != null) {
      return cached;
    }

    try {
      final systemPrompt = '''You are an explainable AI system explaining diversification benefits in investment portfolios for Savvy Bee Invest, serving Nigerian investors.

Your explanations should:
- Explain how diversification reduces risk
- Connect it to the number of asset classes
- Keep it concise (2-3 sentences, max 150 words)''';

      final userPrompt =
          '''Explain how spreading investments across ${portfolio.allocations.length} asset classes protects the portfolio from concentration risk for a Nigerian investor.''';

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 300,
      );

      // Cache the response
      await _cacheService.cacheResponse(cacheKey, aiResponse);

      return aiResponse.trim();
    } catch (e) {
      // Fallback to static explanation
      return _generateFallbackDiversificationExplanation(portfolio);
    }
  }

  // Helper methods

  String _buildPortfolioExplanationPrompt({
    required RiskProfile riskProfile,
    required PortfolioRecommendation portfolio,
  }) {
    final allocationsList = portfolio.allocations
        .map((a) => '${a.percentage.toStringAsFixed(1)}% ${a.assetClass}')
        .join(', ');

    return '''Explain why this portfolio was recommended for a ${riskProfile.riskCategory} risk profile investor:

Expected Return: ${portfolio.expectedReturn.toStringAsFixed(1)}% annually
Expected Volatility: ${portfolio.expectedVolatility.toStringAsFixed(1)}% annually

Allocations: $allocationsList

${portfolio.rationale}

Provide a clear explanation (3-4 sentences) that helps the investor understand why this specific allocation matches their risk profile and goals.''';
  }

  // Fallback methods (static responses if AI fails)

  String _generateFallbackPortfolioExplanation(
    RiskProfile riskProfile,
    PortfolioRecommendation portfolio,
  ) {
    return 'This ${riskProfile.riskCategory.toLowerCase()} portfolio was designed specifically for your risk tolerance and investment goals. The ${portfolio.allocations.length} asset classes are allocated to balance growth potential with risk management, tailored to Nigerian market conditions. This allocation has historically delivered ${portfolio.expectedReturn.toStringAsFixed(1)}% annual returns while keeping volatility at ${portfolio.expectedVolatility.toStringAsFixed(1)}%, making it suitable for your long-term objectives.';
  }

  String _generateFallbackAssetRationale(
    PortfolioAllocation allocation,
    RiskProfile riskProfile,
  ) {
    return '${allocation.percentage.toStringAsFixed(1)}% of your portfolio is allocated to ${allocation.assetClass.toLowerCase()} to ${allocation.description.toLowerCase()}. This allocation aligns with your ${riskProfile.riskCategory.toLowerCase()} risk profile and provides exposure to ${allocation.assetClass.toLowerCase()} in the Nigerian market.';
  }

  String _generateFallbackRiskReturnExplanation(
    RiskProfile riskProfile,
    PortfolioRecommendation portfolio,
  ) {
    return 'Your ${riskProfile.riskCategory.toLowerCase()} portfolio balances risk and return by targeting ${portfolio.expectedReturn.toStringAsFixed(1)}% annual returns with ${portfolio.expectedVolatility.toStringAsFixed(1)}% volatility. This aligns with your risk tolerance: higher expected returns come with increased volatility, but the portfolio is designed to manage that risk through diversification.';
  }

  String _generateFallbackNigerianMarketExplanation() {
    return 'This portfolio addresses Nigerian market considerations like inflation hedging through equities and real assets, currency devaluation risk through diversified holdings, and SEC regulatory compliance through registered instruments. The allocation is designed to thrive in Nigerian market conditions while maintaining appropriate risk levels.';
  }

  String _generateFallbackTaxExplanation() {
    return 'This allocation considers Nigerian tax rules to minimize your tax liability. Bonds and fixed income investments provide tax-efficient returns, while equity gains benefit from favorable capital gains treatment. The portfolio structure optimizes for after-tax returns.';
  }

  String _generateFallbackDiversificationExplanation(PortfolioRecommendation portfolio) {
    return 'By spreading investments across ${portfolio.allocations.length} asset classes, your portfolio is protected from concentration risk. When one asset class underperforms, others can offset losses, creating a more stable long-term return profile that is resilient to Nigerian market volatility.';
  }
}

