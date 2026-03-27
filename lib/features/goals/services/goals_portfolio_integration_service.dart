import 'package:flutter/foundation.dart';
import '../models/goal.dart';
import '../repositories/goals_repository.dart';
import '../../portfolio/services/auto_rebalancing_service.dart';
import '../../portfolio/services/portfolio_service.dart';
import '../../../core/di/service_locator.dart';

/// Goals → Portfolio Integration Service
/// Handles data flow from goal changes to portfolio adjustments
class GoalsPortfolioIntegrationService {
  final IGoalsRepository _goalsRepository = ServiceLocator().goalsRepository;
  final AutoRebalancingService _rebalancingService = ServiceLocator().autoRebalancingService;
  final PortfolioService _portfolioService = ServiceLocator().portfolioService;

  /// Trigger rebalancing when goal timeline changes
  Future<void> onGoalTimelineChanged(String goalId) async {
    try {
      final goal = await _goalsRepository.getGoal(goalId);
      if (goal == null) return;

      // If goal timeline shortened, may need more aggressive allocation
      // If timeline extended, can be more conservative
      final timeHorizon = goal.targetDate.difference(DateTime.now()).inDays / 365;

      if (timeHorizon < 1) {
        // Short-term goal: trigger conservative rebalancing
        debugPrint('GoalsPortfolioIntegration: Short-term goal detected, triggering conservative rebalance');
        await _rebalancingService.checkAndRebalance();
      } else if (timeHorizon > 5) {
        // Long-term goal: can be more aggressive
        debugPrint('GoalsPortfolioIntegration: Long-term goal detected, portfolio can be more aggressive');
      }

      debugPrint('GoalsPortfolioIntegration: Processed goal timeline change');
    } catch (e) {
      debugPrint('Error in goals→portfolio integration: $e');
    }
  }

  /// Trigger reinvestment suggestions when goal completes
  Future<void> onGoalCompleted(String goalId) async {
    try {
      final goal = await _goalsRepository.getGoal(goalId);
      if (goal == null || !goal.isCompleted) return;

      // When goal completes, suggest reinvesting the funds
      debugPrint('GoalsPortfolioIntegration: Goal "${goal.title}" completed, suggesting reinvestment');
      
      // This would trigger a notification or suggestion to reinvest
      // In production, would create a reinvestment suggestion
    } catch (e) {
      debugPrint('Error handling goal completion: $e');
    }
  }

  /// Adjust portfolio allocation when goal conflicts detected
  Future<void> onGoalConflictsDetected(List<String> conflictingGoalIds) async {
    try {
      // When goals conflict, may need to adjust portfolio allocation
      debugPrint('GoalsPortfolioIntegration: ${conflictingGoalIds.length} conflicting goals detected');
      
      // Trigger portfolio rebalancing to accommodate conflicting goals
      await _rebalancingService.checkAndRebalance();
    } catch (e) {
      debugPrint('Error handling goal conflicts: $e');
    }
  }
}
