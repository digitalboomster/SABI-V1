import 'package:flutter/foundation.dart';
import '../models/budget_envelope.dart';
import '../services/budget_storage_service.dart';
import '../../portfolio/services/virtual_wallet_service.dart';

/// Budget Autopilot Service
/// AI-driven envelope rebalancing within user-defined guardrails
class BudgetAutopilotService {
  final BudgetStorageService _budgetStorage = BudgetStorageService();
  final VirtualWalletService _walletService = VirtualWalletService();

  /// Rebalance envelopes based on spending velocity and income changes
  Future<AutopilotResult> rebalanceEnvelopes({
    required double incomeChange, // Percentage change in income
    required Map<String, double> spendingVelocity, // Envelope ID -> spending rate multiplier
  }) async {
    try {
      final envelopes = await _budgetStorage.getEnvelopes();
      final wallet = await _walletService.getOrCreateWallet();
      final totalBudget = envelopes.fold<double>(0.0, (sum, e) => sum + e.allocatedAmount);
      final availableCash = wallet.availableCash;

      final adjustments = <EnvelopeAdjustment>[];
      final explanations = <String>[];

      // If income increased, proportionally increase all envelopes
      if (incomeChange > 5) {
        final increaseFactor = 1 + (incomeChange / 100);
        for (final envelope in envelopes) {
          final newAmount = envelope.allocatedAmount * increaseFactor;
          final adjustedAmount = _applyGuardrails(envelope, newAmount, totalBudget);
          
          if ((adjustedAmount - envelope.allocatedAmount).abs() > 100) {
            adjustments.add(EnvelopeAdjustment(
              envelopeId: envelope.id,
              oldAmount: envelope.allocatedAmount,
              newAmount: adjustedAmount,
              reason: 'Income increased ${incomeChange.toStringAsFixed(0)}%',
            ));
            explanations.add('${envelope.name}: ₦${envelope.allocatedAmount.toStringAsFixed(0)} → ₦${adjustedAmount.toStringAsFixed(0)}');
          }
        }
      }

      // Adjust envelopes based on spending velocity
      for (final envelope in envelopes) {
        final velocity = spendingVelocity[envelope.id] ?? 1.0;
        
        // If spending is accelerating (velocity > 1.2), increase allocation
        if (velocity > 1.2 && envelope.spentPercentage > 0.7) {
          final newAmount = envelope.allocatedAmount * 1.1;
          final adjustedAmount = _applyGuardrails(envelope, newAmount, totalBudget);
          
          if ((adjustedAmount - envelope.allocatedAmount).abs() > 100) {
            adjustments.add(EnvelopeAdjustment(
              envelopeId: envelope.id,
              oldAmount: envelope.allocatedAmount,
              newAmount: adjustedAmount,
              reason: 'Spending velocity increased ${((velocity - 1) * 100).toStringAsFixed(0)}%',
            ));
            explanations.add('${envelope.name}: Increased due to higher spending rate');
          }
        }
        
        // If spending is slowing (velocity < 0.8), decrease allocation
        if (velocity < 0.8 && envelope.spentPercentage < 0.5) {
          final newAmount = envelope.allocatedAmount * 0.9;
          final adjustedAmount = _applyGuardrails(envelope, newAmount, totalBudget);
          
          if ((adjustedAmount - envelope.allocatedAmount).abs() > 100) {
            adjustments.add(EnvelopeAdjustment(
              envelopeId: envelope.id,
              oldAmount: envelope.allocatedAmount,
              newAmount: adjustedAmount,
              reason: 'Spending velocity decreased ${((1 - velocity) * 100).toStringAsFixed(0)}%',
            ));
            explanations.add('${envelope.name}: Reduced due to lower spending rate');
          }
        }
      }

      return AutopilotResult(
        adjustments: adjustments,
        explanations: explanations,
        hasChanges: adjustments.isNotEmpty,
      );
    } catch (e) {
      debugPrint('⚠️ Failed to rebalance envelopes: $e');
      return AutopilotResult(
        adjustments: [],
        explanations: ['Unable to rebalance: $e'],
        hasChanges: false,
      );
    }
  }

  /// Apply guardrails to envelope allocation
  double _applyGuardrails(BudgetEnvelope envelope, double newAmount, double totalBudget) {
    double adjusted = newAmount;

    // Apply min/max allocation guardrails
    if (envelope.minAllocation != null) {
      final minAmount = totalBudget * (envelope.minAllocation! / 100);
      adjusted = adjusted.clamp(minAmount, double.infinity);
    }
    if (envelope.maxAllocation != null) {
      final maxAmount = totalBudget * (envelope.maxAllocation! / 100);
      adjusted = adjusted.clamp(0.0, maxAmount);
    }

    return adjusted;
  }

  /// Apply autopilot adjustments
  Future<void> applyAdjustments(List<EnvelopeAdjustment> adjustments) async {
    try {
      final envelopes = await _budgetStorage.getEnvelopes();
      
      for (final adjustment in adjustments) {
        final index = envelopes.indexWhere((e) => e.id == adjustment.envelopeId);
        if (index != -1) {
          envelopes[index] = envelopes[index].copyWith(
            allocatedAmount: adjustment.newAmount,
            lastUpdated: DateTime.now(),
          );
        }
      }

      await _budgetStorage.saveEnvelopes(envelopes);
    } catch (e) {
      debugPrint('⚠️ Failed to apply autopilot adjustments: $e');
      rethrow;
    }
  }
}

/// Autopilot Result
class AutopilotResult {
  final List<EnvelopeAdjustment> adjustments;
  final List<String> explanations;
  final bool hasChanges;

  AutopilotResult({
    required this.adjustments,
    required this.explanations,
    required this.hasChanges,
  });
}

/// Envelope Adjustment
class EnvelopeAdjustment {
  final String envelopeId;
  final double oldAmount;
  final double newAmount;
  final String reason;

  EnvelopeAdjustment({
    required this.envelopeId,
    required this.oldAmount,
    required this.newAmount,
    required this.reason,
  });
}
