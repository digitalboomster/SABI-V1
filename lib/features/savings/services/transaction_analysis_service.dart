import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';

/// Transaction Analysis Service
/// Analyzes transactions for emotional context and auto-tagging
class TransactionAnalysisService {
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;

  /// Analyze transaction for emotional context
  Future<EmotionalTag> analyzeEmotionalContext({
    required double amount,
    required String? merchant,
    required String? category,
    required DateTime timestamp,
    required List<Map<String, dynamic>> recentTransactions,
  }) async {
    try {
      // Build context from recent transactions
      final recentSpending = recentTransactions
          .where((t) => t['type'] == 'expense' || t['amount'] < 0)
          .length;
      
      final prompt = '''
Analyze this transaction for emotional context:

Amount: ₦${amount.toStringAsFixed(0)}
Merchant: ${merchant ?? 'Unknown'}
Category: ${category ?? 'Unknown'}
Time: ${timestamp.hour}:${timestamp.minute}
Recent spending: $recentSpending transactions today

Classify the emotional context:
- STRESS: Stress spending, emotional purchases
- CELEBRATION: Celebration, reward purchases
- BOREDOM: Boredom spending, impulse buys
- ROUTINE: Routine, planned purchases

Respond with only one word: STRESS, CELEBRATION, BOREDOM, or ROUTINE
''';

      final response = await _aiService.generateResponse(
        useCase: AIUseCase.fastAnalysis,
        systemPrompt: 'You are a financial AI analyzing spending patterns for emotional context.',
        userMessage: prompt,
        temperature: 0.3,
        maxTokens: 10,
      );

      return _parseEmotionalTag(response);
    } catch (e) {
      debugPrint('Error analyzing emotional context: $e');
      return EmotionalTag.routine; // Default fallback
    }
  }

  /// Detect intent from transaction description
  Future<String?> detectIntent(String description) async {
    try {
      final prompt = '''
Extract the intent/purpose from this transaction description:
"$description"

Respond with a short phrase (max 5 words) describing the intent, or "UNKNOWN" if unclear.
Examples: "for mom's meds", "Lagos trip", "rent payment"
''';

      final response = await _aiService.generateResponse(
        useCase: AIUseCase.fastAnalysis,
        systemPrompt: 'You are a financial AI extracting transaction intent.',
        userMessage: prompt,
        temperature: 0.3,
        maxTokens: 20,
      );

      final intent = response.trim();
      return intent.toUpperCase() == 'UNKNOWN' ? null : intent;
    } catch (e) {
      debugPrint('Error detecting intent: $e');
      return null;
    }
  }

  /// Auto-categorize transaction
  Future<String> autoCategorize({
    required double amount,
    required String? merchant,
    required String? description,
  }) async {
    try {
      final prompt = '''
Categorize this transaction:
Amount: ₦${amount.toStringAsFixed(0)}
Merchant: ${merchant ?? 'Unknown'}
Description: ${description ?? 'Unknown'}

Respond with ONE category: Food, Transport, Shopping, Bills, Entertainment, Health, Education, Other
''';

      final response = await _aiService.generateResponse(
        useCase: AIUseCase.fastAnalysis,
        systemPrompt: 'You are a financial AI categorizing transactions.',
        userMessage: prompt,
        temperature: 0.2,
        maxTokens: 10,
      );

      return response.trim().split('\n').first;
    } catch (e) {
      debugPrint('Error auto-categorizing: $e');
      return 'Other';
    }
  }

  /// Analyze spending patterns
  Future<SpendingPattern> analyzeSpendingPattern(
    List<Map<String, dynamic>> transactions,
  ) async {
    final emotionalTags = <EmotionalTag, int>{};
    final categories = <String, double>{};
    double totalSpending = 0.0;

    for (final transaction in transactions) {
      final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
      if (amount < 0) {
        totalSpending += amount.abs();
        
        final tag = EmotionalTag.values.firstWhere(
          (e) => e.name == (transaction['emotionalTag'] as String?),
          orElse: () => EmotionalTag.routine,
        );
        emotionalTags[tag] = (emotionalTags[tag] ?? 0) + 1;

        final category = transaction['category'] as String? ?? 'Other';
        categories[category] = (categories[category] ?? 0.0) + amount.abs();
      }
    }

    return SpendingPattern(
      totalSpending: totalSpending,
      emotionalDistribution: emotionalTags,
      categoryDistribution: categories,
      dominantEmotion: emotionalTags.entries.isNotEmpty
          ? emotionalTags.entries.reduce((a, b) => a.value > b.value ? a : b).key
          : EmotionalTag.routine,
    );
  }

  EmotionalTag _parseEmotionalTag(String response) {
    final upper = response.trim().toUpperCase();
    if (upper.contains('STRESS')) return EmotionalTag.stress;
    if (upper.contains('CELEBRATION')) return EmotionalTag.celebration;
    if (upper.contains('BOREDOM')) return EmotionalTag.boredom;
    return EmotionalTag.routine;
  }
}

enum EmotionalTag {
  stress,
  celebration,
  boredom,
  routine,
}

class SpendingPattern {
  final double totalSpending;
  final Map<EmotionalTag, int> emotionalDistribution;
  final Map<String, double> categoryDistribution;
  final EmotionalTag dominantEmotion;

  SpendingPattern({
    required this.totalSpending,
    required this.emotionalDistribution,
    required this.categoryDistribution,
    required this.dominantEmotion,
  });
}

