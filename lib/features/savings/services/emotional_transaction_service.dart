import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'transaction_analysis_service.dart';
import '../services/savings_wallet_service.dart';

/// Emotional Transaction Service
/// Visualizes emotional spending patterns and provides insights
class EmotionalTransactionService {
  final TransactionAnalysisService _analysisService;
  final SavingsWalletService _walletService;

  EmotionalTransactionService(
    this._analysisService,
    this._walletService,
  );

  /// Get emotional spending visualization data
  Future<EmotionalSpendingData> getEmotionalSpendingData({int days = 30}) async {
    // Get all transactions
    final allProducts = await _walletService.getAllProducts();
    final allTransactions = <Map<String, dynamic>>[];

    for (final product in allProducts) {
      final transactions = await _walletService.getProductTransactions(product.id);
      allTransactions.addAll(transactions);
    }

    // Filter to last N days
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    final recentTransactions = allTransactions.where((t) {
      final timestamp = t['timestamp'] as Timestamp;
      return timestamp.toDate().isAfter(cutoffDate);
    }).toList();

    // Analyze patterns
    final pattern = await _analysisService.analyzeSpendingPattern(recentTransactions);

    return EmotionalSpendingData(
      totalSpending: pattern.totalSpending,
      emotionalBreakdown: pattern.emotionalDistribution.map((key, value) {
        return MapEntry(key, value / recentTransactions.length);
      }),
      categoryBreakdown: pattern.categoryDistribution,
      dominantEmotion: pattern.dominantEmotion,
      insights: _generateInsights(pattern),
    );
  }

  List<String> _generateInsights(SpendingPattern pattern) {
    final insights = <String>[];

    if (pattern.emotionalDistribution[EmotionalTag.stress] != null &&
        pattern.emotionalDistribution[EmotionalTag.stress]! > 3) {
      insights.add('Noticed stress spending patterns - consider setting spending limits');
    }

    if (pattern.emotionalDistribution[EmotionalTag.boredom] != null &&
        pattern.emotionalDistribution[EmotionalTag.boredom]! > 2) {
      insights.add('Boredom purchases detected - try the "No-Spend Weekend" challenge');
    }

    if (pattern.emotionalDistribution[EmotionalTag.celebration] != null &&
        pattern.emotionalDistribution[EmotionalTag.celebration]! > 0) {
      insights.add('Celebration spending is healthy - keep it balanced');
    }

    return insights;
  }
}

class EmotionalSpendingData {
  final double totalSpending;
  final Map<EmotionalTag, double> emotionalBreakdown;
  final Map<String, double> categoryBreakdown;
  final EmotionalTag dominantEmotion;
  final List<String> insights;

  EmotionalSpendingData({
    required this.totalSpending,
    required this.emotionalBreakdown,
    required this.categoryBreakdown,
    required this.dominantEmotion,
    required this.insights,
  });
}

