import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../../debt/models/debt_item.dart';
import '../models/intervention.dart';
import '../../../core/services/openai_service.dart';
import '../../../core/services/ai_cache_service.dart';
import '../../../core/errors/app_exceptions.dart';

/// AI-Powered Behavioral Intervention Service
/// Generates personalized intervention messages using OpenAI
class AIInterventionService {
  final OpenAIService _openAIService;
  final AICacheService _cacheService;

  AIInterventionService({
    OpenAIService? openAIService,
    AICacheService? cacheService,
  })  : _openAIService = openAIService ?? OpenAIService(),
        _cacheService = cacheService ?? AICacheService();

  /// Generate AI-powered panic sell intervention
  Future<Intervention> generatePanicSellIntervention({
    required RiskProfile riskProfile,
    required double portfolioValue,
    required double attemptedSellAmount,
    required double drawdownPercentage,
  }) async {
    final sellPercentage = (attemptedSellAmount / portfolioValue * 100);

    // Generate cache key
    final cacheKey = _cacheService.generateCacheKey(
      prompt: 'panic_sell_intervention',
      context: {
        'riskCategory': riskProfile.riskCategory,
        'sellPercentage': sellPercentage.toString(),
        'drawdownPercentage': drawdownPercentage.toString(),
      },
    );

    // Check cache first
    final cached = await _cacheService.getCachedResponse(cacheKey);
    if (cached != null) {
      return _parseInterventionFromAI(cached, riskProfile, sellPercentage);
    }

    try {
      // Generate AI message
      final systemPrompt = _getSystemPromptForPersona(riskProfile.riskCategory);
      final userPrompt = _buildPanicSellPrompt(
        riskProfile: riskProfile,
        sellPercentage: sellPercentage,
        drawdownPercentage: drawdownPercentage,
        portfolioValue: portfolioValue,
        attemptedSellAmountValue: attemptedSellAmount,
      );

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.8, // Slightly higher for more empathetic tone
        maxTokens: 300,
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('AI intervention timed out');
        },
      );

      // Cache the response
      await _cacheService.cacheResponse(cacheKey, aiResponse);

      debugPrint('✅ AI Intervention: Generated successfully');
      return _parseInterventionFromAI(aiResponse, riskProfile, sellPercentage);
    } catch (e) {
      // Fallback to static message if AI fails
      debugPrint('⚠️ AI intervention failed, using fallback: $e');
      return _generateFallbackIntervention(
        riskProfile: riskProfile,
        sellPercentage: sellPercentage,
        drawdownPercentage: drawdownPercentage,
      );
    }
  }

  /// Generate AI-powered drawdown intervention
  Future<Intervention> generateDrawdownIntervention({
    required RiskProfile riskProfile,
    required double drawdownPercentage,
    required int daysSincePeak,
  }) async {
    if (drawdownPercentage < 10) {
      return _noInterventionNeeded();
    }

    // Generate cache key
    final cacheKey = _cacheService.generateCacheKey(
      prompt: 'drawdown_intervention',
      context: {
        'riskCategory': riskProfile.riskCategory,
        'drawdownPercentage': drawdownPercentage.toString(),
      },
    );

    // Check cache first
    final cached = await _cacheService.getCachedResponse(cacheKey);
    if (cached != null) {
      return _parseDrawdownInterventionFromAI(cached, riskProfile);
    }

    try {
      // Generate AI message
      final systemPrompt = _getSystemPromptForPersona(riskProfile.riskCategory);
      final userPrompt = _buildDrawdownPrompt(
        riskProfile: riskProfile,
        drawdownPercentage: drawdownPercentage,
        daysSincePeak: daysSincePeak,
      );

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 250,
      );

      // Cache the response
      await _cacheService.cacheResponse(cacheKey, aiResponse);

      return _parseDrawdownInterventionFromAI(aiResponse, riskProfile);
    } catch (e) {
      // Fallback to static message if AI fails
      return _generateFallbackDrawdownIntervention(
        riskProfile: riskProfile,
        drawdownPercentage: drawdownPercentage,
        daysSincePeak: daysSincePeak,
      );
    }
  }

  /// Generate demo intervention with AI
  Future<Intervention> generateDemoIntervention({
    RiskProfile? riskProfile,
  }) async {
    try {
      final systemPrompt =
          'You are Bee, a friendly and empathetic AI investment advisor for Savvy Bee Invest. Your goal is to help Nigerian investors make wise decisions during market volatility.';
      final userPrompt =
          'Generate a friendly, empathetic intervention message for a user who is considering making a significant portfolio change during market volatility. Keep it to 2-3 sentences, max 150 words. Be reassuring but not preachy.';

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.8,
        maxTokens: 200,
      );

      // Parse AI response into intervention
      final lines = aiResponse.split('\n').where((l) => l.trim().isNotEmpty).toList();
      final title = 'Market Volatility Alert';
      final message = lines.isNotEmpty ? lines[0].trim() : aiResponse.trim();
      final recommendation = lines.length > 1 ? lines.sublist(1).join(' ').trim() : '';

      return Intervention(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        trigger: InterventionTrigger.panicSellAttempt,
        type: InterventionType.proactiveMessage,
        title: title,
        message: message,
        recommendation: recommendation.isNotEmpty ? recommendation : message,
        data: {
          'isDemo': true,
          'demoScenario': 'market_crash_2008',
          'aiGenerated': true,
        },
        createdAt: DateTime.now(),
      );
    } catch (e) {
      // Fallback to static demo intervention
      return _generateFallbackDemoIntervention();
    }
  }

  // Helper methods

  String _getSystemPromptForPersona(String riskCategory) {
    switch (riskCategory.toLowerCase()) {
      case 'conservative':
        return '''You are Bee, a friendly and empathetic AI investment advisor for Savvy Bee Invest, serving Nigerian investors. Your user has a Conservative risk profile - they prioritize capital preservation and prefer stability.

Your tone should be:
- Empathetic and understanding
- Reassuring without being dismissive
- Educational and supportive
- Focus on safety and long-term stability

Keep responses concise (2-3 sentences, max 150 words). Use Nigerian context when relevant.''';

      case 'aggressive':
        return '''You are Bee, a friendly and confident AI investment advisor for Savvy Bee Invest, serving Nigerian investors. Your user has an Aggressive risk profile - they seek high returns and can tolerate volatility.

Your tone should be:
- Confident and analytical
- Forward-thinking and opportunity-focused
- Educational about market cycles
- Emphasize long-term growth potential

Keep responses concise (2-3 sentences, max 150 words). Use Nigerian context when relevant.''';

      default: // Moderate
        return '''You are Bee, a friendly and balanced AI investment advisor for Savvy Bee Invest, serving Nigerian investors. Your user has a Moderate risk profile - they seek balanced growth with controlled risk.

Your tone should be:
- Balanced and thoughtful
- Educational about diversification
- Emphasize staying the course
- Focus on long-term goals

Keep responses concise (2-3 sentences, max 150 words). Use Nigerian context when relevant.''';
    }
  }

  String _buildPanicSellPrompt({
    required RiskProfile riskProfile,
    required double sellPercentage,
    required double drawdownPercentage,
    required double portfolioValue,
    required double attemptedSellAmountValue,
  }) {
    return '''A user with a ${riskProfile.riskCategory} risk profile is attempting to sell ${sellPercentage.toStringAsFixed(1)}% of their portfolio (₦${(attemptedSellAmountValue / 1000000).toStringAsFixed(2)}M out of ₦${(portfolioValue / 1000000).toStringAsFixed(2)}M total). The portfolio has experienced a ${drawdownPercentage.toStringAsFixed(1)}% drawdown.

Generate an intervention message to help them pause and reconsider. Include:
1. A brief title (5-7 words)
2. An empathetic message acknowledging their concern (1-2 sentences)
3. A recommendation to review their goals and historical context (1 sentence)

Format: TITLE|MESSAGE|RECOMMENDATION''';
  }

  String _buildDrawdownPrompt({
    required RiskProfile riskProfile,
    required double drawdownPercentage,
    required int daysSincePeak,
  }) {
    return '''A user with a ${riskProfile.riskCategory} risk profile has experienced a ${drawdownPercentage.toStringAsFixed(1)}% portfolio drawdown over the past $daysSincePeak days.

Generate a proactive message to:
1. Acknowledge the drawdown (title)
2. Provide context about normal market volatility (message)
3. Reassure them about their portfolio's long-term design (recommendation)

Format: TITLE|MESSAGE|RECOMMENDATION''';
  }

  Intervention _parseInterventionFromAI(
    String aiResponse,
    RiskProfile riskProfile,
    double sellPercentage,
  ) {
    final parts = aiResponse.split('|');
    final title = parts.isNotEmpty ? parts[0].trim() : 'Let\'s Pause Before You Sell';
    final message =
        parts.length > 1 ? parts[1].trim() : 'Market volatility can trigger emotional responses.';
    final recommendation =
        parts.length > 2 ? parts[2].trim() : 'Review your original goals before making this decision.';

    return Intervention(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      trigger: InterventionTrigger.panicSellAttempt,
      type: sellPercentage > 50
          ? InterventionType.coolingOffPeriod
          : InterventionType.proactiveMessage,
      title: title,
      message: message,
      recommendation: recommendation,
      data: {
        'sellPercentage': sellPercentage,
        'aiGenerated': true,
      },
      createdAt: DateTime.now(),
    );
  }

  Intervention _parseDrawdownInterventionFromAI(
    String aiResponse,
    RiskProfile riskProfile,
  ) {
    final parts = aiResponse.split('|');
    final title = parts.isNotEmpty ? parts[0].trim() : 'Market Update';
    final message =
        parts.length > 1 ? parts[1].trim() : 'Your portfolio has experienced normal market volatility.';
    final recommendation =
        parts.length > 2 ? parts[2].trim() : 'Stay focused on your long-term goals.';

    return Intervention(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      trigger: InterventionTrigger.portfolioDrawdown,
      type: InterventionType.proactiveMessage,
      title: title,
      message: message,
      recommendation: recommendation,
      data: {
        'aiGenerated': true,
      },
      createdAt: DateTime.now(),
    );
  }

  // Fallback methods (static responses if AI fails)

  Intervention _generateFallbackIntervention({
    required RiskProfile riskProfile,
    required double sellPercentage,
    required double drawdownPercentage,
  }) {
    String title;
    String message;
    String recommendation;

    if (riskProfile.riskCategory == 'Conservative') {
      title = 'Let\'s Pause Before You Sell';
      message =
          'I understand this feels uncertain. Market volatility is normal, and your conservative portfolio is designed to weather these fluctuations.';
      recommendation =
          'Before making this decision, let\'s review your original goals and time horizon. Similar market drawdowns have historically recovered within 6-12 months, 90% of the time.';
    } else if (riskProfile.riskCategory == 'Moderate') {
      title = 'Hold Steady - This Too Shall Pass';
      message =
          'Your balanced portfolio is designed for the long term. This current volatility is part of normal market cycles.';
      recommendation =
          'Stay the course. Your moderate approach has historically outperformed over long periods. Selling now could lock in losses and miss the recovery.';
    } else {
      title = 'Volatility Creates Opportunity';
      message =
          'As an aggressive investor, you\'re positioned for long-term growth. Short-term volatility is expected and often creates buying opportunities.';
      recommendation =
          'This is when disciplined investors benefit from staying invested. Consider that others may be selling—this could be a buying opportunity.';
    }

    return Intervention(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      trigger: InterventionTrigger.panicSellAttempt,
      type: sellPercentage > 50
          ? InterventionType.coolingOffPeriod
          : InterventionType.proactiveMessage,
      title: title,
      message: message,
      recommendation: recommendation,
      data: {
        'sellPercentage': sellPercentage,
        'fallback': true,
      },
      createdAt: DateTime.now(),
    );
  }

  Intervention _generateFallbackDrawdownIntervention({
    required RiskProfile riskProfile,
    required double drawdownPercentage,
    required int daysSincePeak,
  }) {
    final title = 'Market Update';
    final message =
        'Your portfolio has experienced a ${drawdownPercentage.toStringAsFixed(1)}% decline over the past $daysSincePeak days. This is within normal market volatility.';
    String recommendation =
        'Historical data shows that similar drawdowns recover within ${_estimateRecoveryTime(drawdownPercentage)} months, 85% of the time. Stay focused on your long-term goals.';

    if (riskProfile.riskCategory == 'Conservative') {
      recommendation =
          'Your conservative allocation is designed to minimize losses during volatility. Stay the course—recovery is typically swift for well-diversified portfolios.';
    }

    return Intervention(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      trigger: InterventionTrigger.portfolioDrawdown,
      type: InterventionType.proactiveMessage,
      title: title,
      message: message,
      recommendation: recommendation,
      data: {
        'drawdownPercentage': drawdownPercentage,
        'daysSincePeak': daysSincePeak,
        'fallback': true,
      },
      createdAt: DateTime.now(),
    );
  }

  Intervention _generateFallbackDemoIntervention() {
    return Intervention(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      trigger: InterventionTrigger.panicSellAttempt,
      type: InterventionType.proactiveMessage,
      title: 'Market Volatility Alert',
      message:
          'We noticed you\'re considering a significant portfolio change. Market volatility can trigger emotional responses, but your portfolio is designed for long-term growth.',
      recommendation:
          'Take a moment to review your original goals. Historical data shows that staying invested during volatility typically leads to better outcomes than selling during downturns. Would you like to see how similar situations have played out historically?',
      data: {
        'isDemo': true,
        'demoScenario': 'market_crash_2008',
        'fallback': true,
      },
      createdAt: DateTime.now(),
    );
  }

  int _estimateRecoveryTime(double drawdownPercentage) {
    if (drawdownPercentage > 30) return 18;
    if (drawdownPercentage > 20) return 12;
    if (drawdownPercentage > 10) return 6;
    return 3;
  }

  Intervention _noInterventionNeeded() {
    return Intervention(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      trigger: InterventionTrigger.portfolioDrawdown,
      type: InterventionType.proactiveMessage,
      title: '',
      message: '',
      recommendation: '',
      createdAt: DateTime.now(),
    );
  }

  /// Generate budget-specific intervention
  Future<String> generateBudgetIntervention({
    required String envelopeName,
    required double spendingVelocity,
    required int daysUntilEmpty,
    required RiskProfile riskProfile,
  }) async {
    try {
      final systemPrompt = _getSystemPromptForPersona(riskProfile.riskCategory);
      final userPrompt = _buildBudgetInterventionPrompt(
        envelopeName: envelopeName,
        spendingVelocity: spendingVelocity,
        daysUntilEmpty: daysUntilEmpty,
      );

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 200,
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Budget intervention timed out');
        },
      );

      return aiResponse.trim();
    } catch (e) {
      debugPrint('Error generating budget intervention: $e');
      // Fallback message
      if (daysUntilEmpty < 3) {
        return 'Your "$envelopeName" envelope will be empty soon. Consider adjusting your spending or reallocating from other envelopes.';
      } else if (spendingVelocity > 1.5) {
        return 'You\'re spending ${(spendingVelocity * 100).toStringAsFixed(0)}% faster than usual in "$envelopeName". This pace may deplete your budget before month-end.';
      }
      return 'Your "$envelopeName" spending is accelerating. Consider reviewing your budget allocation.';
    }
  }

  String _buildBudgetInterventionPrompt({
    required String envelopeName,
    required double spendingVelocity,
    required int daysUntilEmpty,
  }) {
    return '''A user's budget envelope "$envelopeName" is showing concerning patterns:
- Spending velocity: ${(spendingVelocity * 100).toStringAsFixed(0)}% faster than baseline
- Days until empty: $daysUntilEmpty days

Generate a helpful, non-judgmental intervention message (2-3 sentences) that:
1. Acknowledges the situation
2. Provides actionable guidance
3. Suggests practical solutions

Be empathetic and supportive.''';
  }

  /// Generate debt trigger intervention (AI-powered)
  Future<Intervention> generateDebtTriggerIntervention({
    required List<DebtItem> debts,
    required double debtToIncomeRatio,
    required Map<String, dynamic> stressIndicators,
    required Map<String, dynamic> borrowingPattern,
  }) async {
    try {
      final systemPrompt = '''You are Bee, a friendly and empathetic AI financial coach for Savvy Bee Invest, serving Nigerian users. You help people understand their debt patterns and make better financial decisions.

Your tone should be:
- Non-judgmental and supportive
- Educational about debt cycles
- Focus on solutions, not problems
- Empathetic to financial stress

Keep responses concise (2-3 sentences, max 150 words).''';

      final totalDebt = debts.fold<double>(0.0, (sum, d) => sum + d.currentBalance);
      final recentDebtAmount = borrowingPattern['newDebtAmount'] ?? 0.0;
      final hasStressSpending = stressIndicators['hasStressSpending'] ?? false;

      final userPrompt = '''A user is showing concerning debt patterns:
- Total debt: ₦${(totalDebt / 1000).toStringAsFixed(0)}k
- Debt-to-income ratio: ${debtToIncomeRatio.toStringAsFixed(1)}%
- Recent borrowing: ₦${(recentDebtAmount / 1000).toStringAsFixed(0)}k in last 30 days
- Stress spending detected: ${hasStressSpending ? 'Yes' : 'No'}

Generate an intervention message that:
1. Acknowledges their situation without judgment (title)
2. Explains the pattern they're in (message)
3. Suggests alternative coping strategies and debt management (recommendation)

Format: TITLE|MESSAGE|RECOMMENDATION''';

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.8,
        maxTokens: 300,
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Debt intervention timed out');
        },
      );

      return _parseDebtInterventionFromAI(aiResponse, debtToIncomeRatio);
    } catch (e) {
      debugPrint('Error generating debt intervention: $e');
      return _generateFallbackDebtIntervention(
        debtToIncomeRatio: debtToIncomeRatio,
        hasStressSpending: stressIndicators['hasStressSpending'] ?? false,
      );
    }
  }

  /// Generate debt optimization intervention
  Future<Intervention> generateDebtOptimizationIntervention({
    required List<DebtItem> debts,
    required double totalDebt,
  }) async {
    final highInterestDebts = debts.where((d) => d.interestRate > 20).toList();
    final avgInterestRate = debts.isEmpty
        ? 0.0
        : debts.fold<double>(0.0, (sum, d) => sum + d.interestRate) /
            debts.length;

    try {
      final systemPrompt = '''You are Bee, a friendly financial coach for Savvy Bee Invest. Help users optimize their debt situation.''';

      final userPrompt = '''A user has:
- Total debt: ₦${(totalDebt / 1000).toStringAsFixed(0)}k
- ${debts.length} debts
- Average interest rate: ${avgInterestRate.toStringAsFixed(1)}%
- ${highInterestDebts.length} high-interest debts (>20%)

Generate a helpful message suggesting debt optimization strategies like consolidation or renegotiation.

Format: TITLE|MESSAGE|RECOMMENDATION''';

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 250,
      );

      return _parseDebtInterventionFromAI(aiResponse, 0.0);
    } catch (e) {
      return _generateFallbackDebtOptimizationIntervention(
        totalDebt: totalDebt,
        highInterestCount: highInterestDebts.length,
      );
    }
  }

  Intervention _parseDebtInterventionFromAI(
    String aiResponse,
    double debtToIncomeRatio,
  ) {
    final parts = aiResponse.split('|');
    final title = parts.isNotEmpty
        ? parts[0].trim()
        : 'Let\'s Talk About Your Debt';
    final message = parts.length > 1
        ? parts[1].trim()
        : 'I notice some patterns in your debt that we should address.';
    final recommendation = parts.length > 2
        ? parts[2].trim()
        : 'Let\'s explore strategies to manage this together.';

    return Intervention(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      trigger: InterventionTrigger.debtTrigger,
      type: InterventionType.proactiveMessage,
      title: title,
      message: message,
      recommendation: recommendation,
      data: {
        'debtToIncomeRatio': debtToIncomeRatio,
        'aiGenerated': true,
      },
      createdAt: DateTime.now(),
    );
  }

  Intervention _generateFallbackDebtIntervention({
    required double debtToIncomeRatio,
    required bool hasStressSpending,
  }) {
    String title;
    String message;
    String recommendation;

    if (hasStressSpending) {
      title = 'Breaking the Stress-Borrowing Cycle';
      message =
          'I notice you\'ve been borrowing more when stressed. This creates a cycle that\'s hard to break.';
      recommendation =
          'Let\'s explore healthier ways to manage stress without borrowing. We can work on building an emergency buffer and finding alternative coping strategies.';
    } else if (debtToIncomeRatio > 50) {
      title = 'Your Debt Load Needs Attention';
      message =
          'Your debt-to-income ratio is ${debtToIncomeRatio.toStringAsFixed(0)}%, which is quite high. This makes it hard to build savings.';
      recommendation =
          'Let\'s create a repayment plan. We can explore consolidation or renegotiation to reduce your interest burden.';
    } else {
      title = 'Let\'s Optimize Your Debt';
      message =
          'You have manageable debt, but there are opportunities to reduce interest and pay it off faster.';
      recommendation =
          'Consider our debt optimization tools to find the best repayment strategy for your situation.';
    }

    return Intervention(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      trigger: InterventionTrigger.debtTrigger,
      type: InterventionType.proactiveMessage,
      title: title,
      message: message,
      recommendation: recommendation,
      data: {
        'debtToIncomeRatio': debtToIncomeRatio,
        'fallback': true,
      },
      createdAt: DateTime.now(),
    );
  }

  Intervention _generateFallbackDebtOptimizationIntervention({
    required double totalDebt,
    required int highInterestCount,
  }) {
    return Intervention(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      trigger: InterventionTrigger.debtTrigger,
      type: InterventionType.proactiveMessage,
      title: 'High-Interest Debt Opportunity',
      message:
          'You have ${highInterestCount > 1 ? '$highInterestCount high-interest debts' : 'a high-interest debt'} that\'s costing you more than necessary.',
      recommendation:
          'Check your renegotiation readiness. You may qualify for better terms that could save you thousands in interest.',
      data: {
        'totalDebt': totalDebt,
        'highInterestCount': highInterestCount,
        'fallback': true,
      },
      createdAt: DateTime.now(),
    );
  }
}

