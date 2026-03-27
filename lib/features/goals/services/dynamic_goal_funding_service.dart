import 'package:flutter/foundation.dart';
import '../models/goal.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';

/// Dynamic Goal Funding Engine
/// Automatically adjusts contribution amounts based on income variability, spending behavior, and competing goals
class DynamicGoalFundingService {
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;

  /// Calculate adjusted contribution for a goal based on current situation
  Future<GoalFundingAdjustment> calculateFundingAdjustment({
    required Goal goal,
    required double currentIncome,
    required double previousIncome,
    required double monthlyExpenses,
    required List<Goal> competingGoals,
  }) async {
    try {
      // Calculate income change
      final incomeChange = previousIncome > 0
          ? ((currentIncome - previousIncome) / previousIncome) * 100
          : 0.0;

      // Calculate available funds
      final availableFunds = currentIncome - monthlyExpenses;
      final currentContribution = goal.monthlyContributionNeeded;

      // Determine adjustment based on income change and goal progress
      double adjustedContribution = currentContribution;
      String reason = 'No adjustment needed';

      if (incomeChange > 10) {
        // Income increased significantly - increase contribution
        adjustedContribution = currentContribution * 1.2;
        reason = 'Income increased ${incomeChange.toStringAsFixed(0)}% - increasing goal funding';
      } else if (incomeChange < -10) {
        // Income decreased - reduce contribution but extend timeline
        adjustedContribution = currentContribution * 0.7;
        reason = 'Income decreased ${incomeChange.abs().toStringAsFixed(0)}% - reducing contribution, timeline extended';
      }

      // Check if goal is behind schedule
      final progress = goal.progress;
      final expectedProgress = _calculateExpectedProgress(goal);
      
      if (progress < expectedProgress - 0.1) {
        // Behind schedule - suggest increase
        adjustedContribution = (adjustedContribution * 1.15).clamp(0.0, availableFunds * 0.5);
        reason = 'Goal is behind schedule - increasing contribution to catch up';
      }

      // Ensure contribution doesn't exceed available funds
      adjustedContribution = adjustedContribution.clamp(0.0, availableFunds * 0.4);

      // Recalculate timeline if contribution changed
      final newTimelineMonths = adjustedContribution > 0
          ? ((goal.targetAmount - goal.currentAmount) / adjustedContribution).ceil()
          : goal.daysRemaining ~/ 30;

      return GoalFundingAdjustment(
        originalContribution: currentContribution,
        adjustedContribution: adjustedContribution,
        originalTimelineMonths: goal.daysRemaining ~/ 30,
        adjustedTimelineMonths: newTimelineMonths,
        reason: reason,
        shouldAdjust: (adjustedContribution - currentContribution).abs() > 1000,
      );
    } catch (e) {
      debugPrint('⚠️ Failed to calculate funding adjustment: $e');
      return GoalFundingAdjustment(
        originalContribution: goal.monthlyContributionNeeded,
        adjustedContribution: goal.monthlyContributionNeeded,
        originalTimelineMonths: goal.daysRemaining ~/ 30,
        adjustedTimelineMonths: goal.daysRemaining ~/ 30,
        reason: 'Unable to calculate adjustment',
        shouldAdjust: false,
      );
    }
  }

  /// Calculate expected progress based on time elapsed
  double _calculateExpectedProgress(Goal goal) {
    final totalDays = goal.targetDate.difference(goal.createdAt).inDays;
    final elapsedDays = DateTime.now().difference(goal.createdAt).inDays;
    if (totalDays <= 0) return 1.0;
    return (elapsedDays / totalDays).clamp(0.0, 1.0);
  }
}

/// Goal Funding Adjustment
class GoalFundingAdjustment {
  final double originalContribution;
  final double adjustedContribution;
  final int originalTimelineMonths;
  final int adjustedTimelineMonths;
  final String reason;
  final bool shouldAdjust;

  GoalFundingAdjustment({
    required this.originalContribution,
    required this.adjustedContribution,
    required this.originalTimelineMonths,
    required this.adjustedTimelineMonths,
    required this.reason,
    required this.shouldAdjust,
  });
}
