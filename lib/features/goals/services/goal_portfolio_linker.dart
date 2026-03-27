import 'package:flutter/foundation.dart';
import '../models/goal.dart';
import '../../portfolio/models/portfolio_holding.dart' show PortfolioSummary, PortfolioHolding;
import '../../../core/di/service_locator.dart';
import '../repositories/goals_repository.dart';

/// Goal Portfolio Linker Service
/// Maps portfolio positions to goals and tracks goal progress
class GoalPortfolioLinker {
  final IGoalsRepository _goalsRepository = ServiceLocator().goalsRepository;

  /// Get all active goals with their portfolio-linked progress
  Future<List<GoalWithPortfolioProgress>> getGoalsWithPortfolioProgress({
    PortfolioSummary? portfolio,
  }) async {
    try {
      final goals = await _goalsRepository.getGoals();
      final activeGoals = goals.where((g) => !g.isCompleted).toList();

      if (portfolio == null) {
        return activeGoals.map((g) => GoalWithPortfolioProgress(
          goal: g,
          portfolioValue: 0.0,
          portfolioAllocation: 0.0,
          linkedHoldings: [],
        )).toList();
      }

      // For each goal, calculate portfolio contribution
      // In MVP, we'll use a simple allocation: portfolio value / number of goals
      // In production, this would be more sophisticated (goal-specific allocations)
      final portfolioValue = portfolio.totalValue;
      final perGoalAllocation = activeGoals.isNotEmpty
          ? portfolioValue / activeGoals.length
          : 0.0;

      return activeGoals.map((g) {
        // Find holdings that might contribute to this goal
        // For MVP, we'll link all holdings proportionally
        final linkedHoldings = portfolio.holdings.map((h) {
          final holdingAllocation = (h.totalValue / portfolioValue) * 100;
          final goalAllocation = perGoalAllocation > 0
              ? (perGoalAllocation / portfolioValue) * 100
              : 0.0;
          return LinkedHolding(
            holding: h,
            contributionToGoal: goalAllocation,
          );
        }).toList();

        return GoalWithPortfolioProgress(
          goal: g,
          portfolioValue: perGoalAllocation,
          portfolioAllocation: perGoalAllocation > 0
              ? (perGoalAllocation / portfolioValue) * 100
              : 0.0,
          linkedHoldings: linkedHoldings,
        );
      }).toList();
    } catch (e) {
      debugPrint('⚠️ Failed to get goals with portfolio progress: $e');
      return [];
    }
  }

  /// Get goal progress summary
  Future<GoalProgressSummary> getGoalProgressSummary({
    PortfolioSummary? portfolio,
  }) async {
    final goalsWithProgress = await getGoalsWithPortfolioProgress(portfolio: portfolio);
    
    final totalTarget = goalsWithProgress.fold<double>(
      0.0,
      (sum, g) => sum + g.goal.targetAmount,
    );
    
    final totalCurrent = goalsWithProgress.fold<double>(
      0.0,
      (sum, g) => sum + g.goal.currentAmount + g.portfolioValue,
    );
    
    final onTrackGoals = goalsWithProgress.where((g) {
      final progress = (g.goal.currentAmount + g.portfolioValue) / g.goal.targetAmount;
      final monthsRemaining = (g.goal.targetDate.difference(DateTime.now()).inDays / 30).ceil();
      final requiredProgress = monthsRemaining > 0
          ? ((g.goal.targetDate.difference(g.goal.createdAt).inDays / 30) - monthsRemaining) /
              (g.goal.targetDate.difference(g.goal.createdAt).inDays / 30)
          : 1.0;
      return progress >= requiredProgress * 0.9; // 90% of required progress
    }).length;
    
    return GoalProgressSummary(
      totalGoals: goalsWithProgress.length,
      onTrackGoals: onTrackGoals,
      totalTarget: totalTarget,
      totalCurrent: totalCurrent,
      overallProgress: totalTarget > 0 ? (totalCurrent / totalTarget).clamp(0.0, 1.0) : 0.0,
    );
  }
}

/// Goal with Portfolio Progress
class GoalWithPortfolioProgress {
  final Goal goal;
  final double portfolioValue; // Portfolio value allocated to this goal
  final double portfolioAllocation; // Percentage of portfolio
  final List<LinkedHolding> linkedHoldings;

  GoalWithPortfolioProgress({
    required this.goal,
    required this.portfolioValue,
    required this.portfolioAllocation,
    required this.linkedHoldings,
  });

  /// Total progress (current amount + portfolio value)
  double get totalProgress => goal.currentAmount + portfolioValue;

  /// Progress percentage
  double get progressPercentage => goal.targetAmount > 0
      ? (totalProgress / goal.targetAmount).clamp(0.0, 1.0)
      : 0.0;
}

/// Linked Holding
class LinkedHolding {
  final PortfolioHolding holding;
  final double contributionToGoal; // Percentage contribution

  LinkedHolding({
    required this.holding,
    required this.contributionToGoal,
  });
}

/// Goal Progress Summary
class GoalProgressSummary {
  final int totalGoals;
  final int onTrackGoals;
  final double totalTarget;
  final double totalCurrent;
  final double overallProgress;

  GoalProgressSummary({
    required this.totalGoals,
    required this.onTrackGoals,
    required this.totalTarget,
    required this.totalCurrent,
    required this.overallProgress,
  });
}
