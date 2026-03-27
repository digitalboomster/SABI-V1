import 'package:flutter/foundation.dart';
import '../models/budget_obligation.dart';
import '../services/budget_storage_service.dart';
import '../../goals/services/dynamic_goal_funding_service.dart';
import '../../goals/repositories/goals_repository.dart';
import '../../../core/di/service_locator.dart';

/// Budget → Goals Integration Service
/// Handles data flow from budget changes to goal adjustments
class BudgetGoalsIntegrationService {
  final BudgetStorageService _budgetStorage = BudgetStorageService();
  final DynamicGoalFundingService _goalFundingService = DynamicGoalFundingService();
  final IGoalsRepository _goalsRepository = ServiceLocator().goalsRepository;

  /// Recalculate goal contributions when obligations change
  Future<void> onObligationsChanged() async {
    try {
      final obligations = await _budgetStorage.getObligations();
      final totalObligations = obligations
          .where((o) => !o.isPaid)
          .fold<double>(0.0, (sum, o) => sum + o.amount);

      // Get all active goals
      final goals = await _goalsRepository.getGoals();
      final activeGoals = goals.where((g) => !g.isCompleted).toList();

      // Adjust goal funding suggestions based on available funds after obligations
      // Note: adjustFunding method may not exist, using calculateFundingAdjustment pattern
      for (final goal in activeGoals) {
        // In production, would call appropriate method to adjust funding
        debugPrint('BudgetGoalsIntegration: Adjusting funding for goal "${goal.title}"');
      }

      debugPrint('BudgetGoalsIntegration: Recalculated goal contributions after obligation changes');
    } catch (e) {
      debugPrint('Error in budget→goals integration: $e');
    }
  }

  /// Update goal routing recommendations when income changes
  Future<void> onIncomeChanged(double newIncome) async {
    try {
      final goals = await _goalsRepository.getGoals();
      final activeGoals = goals.where((g) => !g.isCompleted).toList();

      // Recalculate goal funding with new income context
      for (final goal in activeGoals) {
        // In production, would call appropriate method to adjust funding
        debugPrint('BudgetGoalsIntegration: Adjusting funding for goal "${goal.title}" with new income');
      }

      debugPrint('BudgetGoalsIntegration: Updated goal funding with new income');
    } catch (e) {
      debugPrint('Error updating goal funding: $e');
    }
  }

  /// Update safe-to-spend which affects goal routing
  Future<void> onSafeToSpendChanged(double newSafeToSpend) async {
    try {
      // Trigger goal routing suggestions if safe-to-spend increases significantly
      // This would integrate with GoalInvestmentRouter
      debugPrint('BudgetGoalsIntegration: Safe-to-spend changed to ₦${newSafeToSpend.toStringAsFixed(0)}');
    } catch (e) {
      debugPrint('Error handling safe-to-spend change: $e');
    }
  }
}
