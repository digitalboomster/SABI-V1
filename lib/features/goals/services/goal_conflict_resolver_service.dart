import 'package:flutter/foundation.dart';
import '../models/goal.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';

/// Multi-Goal Conflict Resolver
/// Acts as a mediator when goals compete, showing trade-offs and suggesting reordering or splitting funding
class GoalConflictResolverService {
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;

  /// Detect conflicts between goals
  Future<GoalConflictAnalysis> analyzeConflicts({
    required List<Goal> goals,
    required double availableFunds,
  }) async {
    try {
      final totalRequired = goals.fold<double>(
        0.0,
        (sum, g) => sum + g.monthlyContributionNeeded,
      );

      final hasConflict = totalRequired > availableFunds;
      final shortfall = hasConflict ? (totalRequired - availableFunds) : 0.0;

      if (!hasConflict) {
        return GoalConflictAnalysis(
          hasConflict: false,
          shortfall: 0.0,
          recommendations: [],
          suggestedPriorities: goals,
        );
      }

      // Generate recommendations
      final recommendations = _generateRecommendations(goals, availableFunds, shortfall);

      // Suggest priorities
      final suggestedPriorities = _suggestPriorities(goals);

      return GoalConflictAnalysis(
        hasConflict: true,
        shortfall: shortfall,
        recommendations: recommendations,
        suggestedPriorities: suggestedPriorities,
      );
    } catch (e) {
      debugPrint('⚠️ Failed to analyze goal conflicts: $e');
      return GoalConflictAnalysis(
        hasConflict: false,
        shortfall: 0.0,
        recommendations: [],
        suggestedPriorities: goals,
      );
    }
  }

  /// Generate conflict resolution recommendations
  List<ConflictRecommendation> _generateRecommendations(
    List<Goal> goals,
    double availableFunds,
    double shortfall,
  ) {
    final recommendations = <ConflictRecommendation>[];

    // Option 1: Prioritize by deadline
    final sortedByDeadline = List<Goal>.from(goals)
      ..sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));

    recommendations.add(ConflictRecommendation(
      type: ConflictResolutionType.prioritizeByDeadline,
      description: 'Focus on goals with nearest deadlines first',
      affectedGoals: sortedByDeadline.take(2).toList(),
      impact: 'Some goals may be delayed',
    ));

    // Option 2: Split funding proportionally
    final totalRequired = goals.fold<double>(
      0.0,
      (sum, g) => sum + g.monthlyContributionNeeded,
    );

    final proportionalGoals = goals.map((g) {
      final ratio = g.monthlyContributionNeeded / totalRequired;
      final adjustedContribution = availableFunds * ratio;
      return Goal(
        id: g.id,
        title: g.title,
        description: g.description,
        type: g.type,
        targetAmount: g.targetAmount,
        currentAmount: g.currentAmount,
        targetDate: g.targetDate,
        createdAt: g.createdAt,
        isCompleted: g.isCompleted,
        targetAllocation: g.targetAllocation,
      );
    }).toList();

    recommendations.add(ConflictRecommendation(
      type: ConflictResolutionType.splitProportionally,
      description: 'Split available funds proportionally across all goals',
      affectedGoals: proportionalGoals,
      impact: 'All goals will be delayed proportionally',
    ));

    // Option 3: Pause less critical goals
    final criticalGoals = goals.where((g) {
      return g.type == GoalType.emergency ||
          g.daysRemaining < 180; // Less than 6 months
    }).toList();

    if (criticalGoals.length < goals.length) {
      recommendations.add(ConflictRecommendation(
        type: ConflictResolutionType.pauseNonCritical,
        description: 'Pause non-critical goals temporarily',
        affectedGoals: goals.where((g) => !criticalGoals.contains(g)).toList(),
        impact: 'Non-critical goals paused until funds available',
      ));
    }

    return recommendations;
  }

  /// Suggest goal priorities
  List<Goal> _suggestPriorities(List<Goal> goals) {
    // Sort by: emergency first, then by deadline, then by progress
    return List<Goal>.from(goals)
      ..sort((a, b) {
        // Emergency goals first
        if (a.type == GoalType.emergency && b.type != GoalType.emergency) return -1;
        if (a.type != GoalType.emergency && b.type == GoalType.emergency) return 1;

        // Then by deadline
        final deadlineCompare = a.daysRemaining.compareTo(b.daysRemaining);
        if (deadlineCompare != 0) return deadlineCompare;

        // Then by progress (behind schedule first)
        return a.progress.compareTo(b.progress);
      });
  }
}

/// Goal Conflict Analysis
class GoalConflictAnalysis {
  final bool hasConflict;
  final double shortfall;
  final List<ConflictRecommendation> recommendations;
  final List<Goal> suggestedPriorities;

  GoalConflictAnalysis({
    required this.hasConflict,
    required this.shortfall,
    required this.recommendations,
    required this.suggestedPriorities,
  });
}

/// Conflict Recommendation
class ConflictRecommendation {
  final ConflictResolutionType type;
  final String description;
  final List<Goal> affectedGoals;
  final String impact;

  ConflictRecommendation({
    required this.type,
    required this.description,
    required this.affectedGoals,
    required this.impact,
  });
}

/// Conflict Resolution Type
enum ConflictResolutionType {
  prioritizeByDeadline,
  splitProportionally,
  pauseNonCritical,
  increaseIncome,
}
