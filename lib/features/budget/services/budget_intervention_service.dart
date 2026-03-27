import 'package:flutter/foundation.dart';
import '../models/budget_envelope.dart';
import '../services/budget_storage_service.dart';
import '../services/emotional_spend_detector.dart';
import '../../behavioral_intervention/services/ai_intervention_service.dart';
import '../../behavioral_intervention/models/intervention.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../../../core/di/service_locator.dart';

/// Budget Intervention Service
/// Detects overspending patterns and triggers proactive nudges
class BudgetInterventionService {
  final BudgetStorageService _budgetStorage = BudgetStorageService();
  final EmotionalSpendDetector _emotionalDetector = EmotionalSpendDetector();
  final AIInterventionService _aiInterventionService = AIInterventionService();

  /// Check for budget violations and generate interventions
  Future<List<Intervention>> checkAndGenerateInterventions({
    RiskProfile? riskProfile,
  }) async {
    try {
      final envelopes = await _budgetStorage.getEnvelopes();
      final interventions = <Intervention>[];

      for (final envelope in envelopes) {
        // Check spending velocity
        final velocity = _calculateSpendingVelocity(envelope);
        
        // Check if envelope will be empty soon
        final daysUntilEmpty = _calculateDaysUntilEmpty(envelope);
        
        // Generate intervention if needed
        if (velocity > 1.2 || daysUntilEmpty < 7) {
          final intervention = await _generateIntervention(
            envelope: envelope,
            velocity: velocity,
            daysUntilEmpty: daysUntilEmpty,
            riskProfile: riskProfile,
          );
          
          if (intervention != null) {
            interventions.add(intervention);
          }
        }
      }

      return interventions;
    } catch (e) {
      debugPrint('Error checking budget interventions: $e');
      return [];
    }
  }

  /// Calculate spending velocity (current rate vs baseline)
  double _calculateSpendingVelocity(BudgetEnvelope envelope) {
    final allocated = envelope.allocatedAmount;
    final spent = envelope.spentAmount;
    final daysInMonth = DateTime.now().day;
    final expectedSpent = (allocated / 30) * daysInMonth;
    
    if (expectedSpent == 0) return 1.0;
    return spent / expectedSpent;
  }

  /// Calculate days until envelope is empty
  int _calculateDaysUntilEmpty(BudgetEnvelope envelope) {
    final remaining = envelope.allocatedAmount - envelope.spentAmount;
    if (remaining <= 0) return 0;
    
    final dailySpend = envelope.spentAmount / DateTime.now().day;
    if (dailySpend <= 0) return 999; // No spending yet
    
    return (remaining / dailySpend).ceil();
  }

  /// Generate intervention for envelope
  Future<Intervention?> _generateIntervention({
    required BudgetEnvelope envelope,
    required double velocity,
    required int daysUntilEmpty,
    RiskProfile? riskProfile,
  }) async {
    try {
      // Build intervention message
      String message;
      InterventionType type;
      
      if (daysUntilEmpty < 3) {
        message = 'Your "${envelope.name}" envelope will be empty in $daysUntilEmpty days at current spending pace.';
        type = InterventionType.proactiveMessage;
      } else if (velocity > 1.5) {
        message = 'You\'re spending ${(velocity * 100).toStringAsFixed(0)}% faster than usual in "${envelope.name}".';
        type = InterventionType.educationalContent;
      } else if (velocity > 1.2) {
        message = 'Your "${envelope.name}" spending is accelerating. Consider adjusting your budget.';
        type = InterventionType.proactiveMessage;
      } else {
        return null; // No intervention needed
      }

      // Use AI to generate personalized intervention
      final riskProfileForAI = riskProfile ?? RiskProfile(
        userId: null,
        overallRiskScore: 0.5,
        dimensionScores: {},
        riskCategory: 'Moderate',
        detectedBiases: [],
        personalizedRecommendation: '',
      );

      final aiMessage = await _aiInterventionService.generateBudgetIntervention(
        envelopeName: envelope.name,
        spendingVelocity: velocity,
        daysUntilEmpty: daysUntilEmpty,
        riskProfile: riskProfileForAI,
      );

      return Intervention(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        trigger: InterventionTrigger.budgetViolation,
        type: type,
        title: 'Budget Alert: ${envelope.name}',
        message: aiMessage.isNotEmpty ? aiMessage : message,
        recommendation: aiMessage.isNotEmpty ? aiMessage : message,
        createdAt: DateTime.now(),
        data: {
          'envelopeId': envelope.id,
          'envelopeName': envelope.name,
          'velocity': velocity,
          'daysUntilEmpty': daysUntilEmpty,
        },
      );
    } catch (e) {
      debugPrint('Error generating budget intervention: $e');
      return null;
    }
  }

  /// Get high-priority interventions
  Future<List<Intervention>> getHighPriorityInterventions({
    RiskProfile? riskProfile,
  }) async {
    final allInterventions = await checkAndGenerateInterventions(
      riskProfile: riskProfile,
    );
    return allInterventions
        .where((i) => i.type == InterventionType.proactiveMessage ||
            i.type == InterventionType.educationalContent)
        .toList();
  }
}
