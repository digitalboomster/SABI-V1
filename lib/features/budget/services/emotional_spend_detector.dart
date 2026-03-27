import 'package:flutter/foundation.dart';
import '../models/budget_envelope.dart';
import '../services/budget_storage_service.dart';
import '../../savings/services/emotional_transaction_service.dart';
import '../../savings/services/transaction_analysis_service.dart';
import '../../../core/di/service_locator.dart';

/// Emotional Spend Detector (Budget Context)
/// Detects emotional spending patterns within budget envelopes
class EmotionalSpendDetector {
  final BudgetStorageService _budgetStorage = BudgetStorageService();
  final EmotionalTransactionService _emotionalService = ServiceLocator().emotionalTransactionService;

  /// Detect emotional spending patterns per envelope
  Future<Map<String, EmotionalSpendingPattern>> detectEnvelopePatterns({
    int days = 30,
  }) async {
    try {
      final envelopes = await _budgetStorage.getEnvelopes();
      final emotionalData = await _emotionalService.getEmotionalSpendingData(days: days);
      
      final patterns = <String, EmotionalSpendingPattern>{};
      
      for (final envelope in envelopes) {
        // Analyze spending velocity
        final velocity = _calculateSpendingVelocity(envelope);
        
        // Detect acceleration (spending faster than usual)
        final isAccelerating = velocity > 1.2; // 20% faster than baseline
        
        // Detect late-night/impulse patterns (would need transaction timestamps)
        final hasImpulsePattern = _detectImpulsePattern(envelope);
        
        patterns[envelope.id] = EmotionalSpendingPattern(
          envelopeId: envelope.id,
          envelopeName: envelope.name,
          spendingVelocity: velocity,
          isAccelerating: isAccelerating,
          hasImpulsePattern: hasImpulsePattern,
          emotionalTags: emotionalData.emotionalBreakdown,
          riskLevel: _calculateRiskLevel(velocity, hasImpulsePattern),
        );
      }
      
      return patterns;
    } catch (e) {
      debugPrint('Error detecting emotional spending: $e');
      return {};
    }
  }

  /// Calculate spending velocity (current rate vs baseline)
  double _calculateSpendingVelocity(BudgetEnvelope envelope) {
    // For MVP: compare current month spending to allocated amount
    // In production: would analyze historical spending patterns
    final allocated = envelope.allocatedAmount;
    final spent = envelope.spentAmount;
    final daysInMonth = DateTime.now().day;
    final expectedSpent = (allocated / 30) * daysInMonth;
    
    if (expectedSpent == 0) return 1.0;
    return spent / expectedSpent;
  }

  /// Detect impulse spending patterns
  bool _detectImpulsePattern(BudgetEnvelope envelope) {
    // For MVP: simple heuristic based on spending velocity
    // In production: would analyze transaction timestamps and amounts
    final velocity = _calculateSpendingVelocity(envelope);
    return velocity > 1.5; // Spending 50% faster suggests impulse
  }

  /// Calculate risk level
  EmotionalSpendRiskLevel _calculateRiskLevel(
    double velocity,
    bool hasImpulsePattern,
  ) {
    if (velocity > 1.5 || hasImpulsePattern) {
      return EmotionalSpendRiskLevel.high;
    } else if (velocity > 1.2) {
      return EmotionalSpendRiskLevel.medium;
    }
    return EmotionalSpendRiskLevel.low;
  }

  /// Get envelopes with high emotional spending risk
  Future<List<EmotionalSpendingPattern>> getHighRiskEnvelopes() async {
    final patterns = await detectEnvelopePatterns();
    return patterns.values
        .where((p) => p.riskLevel == EmotionalSpendRiskLevel.high)
        .toList();
  }
}

/// Emotional Spending Pattern
class EmotionalSpendingPattern {
  final String envelopeId;
  final String envelopeName;
  final double spendingVelocity;
  final bool isAccelerating;
  final bool hasImpulsePattern;
  final Map<dynamic, double> emotionalTags; // EmotionalTag -> percentage
  final EmotionalSpendRiskLevel riskLevel;

  EmotionalSpendingPattern({
    required this.envelopeId,
    required this.envelopeName,
    required this.spendingVelocity,
    required this.isAccelerating,
    required this.hasImpulsePattern,
    required this.emotionalTags,
    required this.riskLevel,
  });
}

enum EmotionalSpendRiskLevel {
  low,
  medium,
  high,
}
