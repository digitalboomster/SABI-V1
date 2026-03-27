import 'package:flutter/foundation.dart';
import '../../portfolio_health/services/health_score_service.dart';
import '../products/goal_pots/goal_pot_service.dart';
import '../models/savings_product.dart';

/// Goal Shortfall Predictor Service
/// Extends existing goal shortfall prediction for savings goals
class GoalShortfallPredictorService {
  final GoalPotService _goalPotService;
  final HealthScoreService _healthScoreService = HealthScoreService();

  GoalShortfallPredictorService(this._goalPotService);

  /// Predict shortfall 7+ days ahead
  Future<ShortfallPrediction?> predictShortfall(GoalPotProduct goalPot) async {
    final now = DateTime.now();
    final daysRemaining = goalPot.targetDate.difference(now).inDays;
    
    if (daysRemaining < 7) {
      // Too close to deadline, check immediate shortfall
      return _checkImmediateShortfall(goalPot);
    }

    // Predict future shortfall
    final amountNeeded = goalPot.targetAmount - goalPot.balance;
    final dailyRateNeeded = amountNeeded / daysRemaining;
    
    // Calculate current contribution rate
    final daysElapsed = now.difference(goalPot.createdAt).inDays;
    final currentDailyRate = daysElapsed > 0 
        ? goalPot.balance / daysElapsed 
        : 0.0;

    // Predict if shortfall will occur
    if (currentDailyRate < dailyRateNeeded * 0.9) {
      // 90% threshold - likely to fall short
      final projectedShortfall = (dailyRateNeeded - currentDailyRate) * daysRemaining;
      
      return ShortfallPrediction(
        goalPotId: goalPot.id,
        goalName: goalPot.goalName,
        predictedShortfall: projectedShortfall,
        daysUntilDeadline: daysRemaining,
        currentProgress: goalPot.progress,
        recommendedAction: _generateCatchUpPlan(goalPot, projectedShortfall),
        severity: projectedShortfall > goalPot.targetAmount * 0.2 
            ? ShortfallSeverity.high 
            : ShortfallSeverity.medium,
      );
    }

    return null; // No shortfall predicted
  }

  ShortfallPrediction? _checkImmediateShortfall(GoalPotProduct goalPot) {
    final amountNeeded = goalPot.targetAmount - goalPot.balance;
    
    if (amountNeeded > 0) {
      return ShortfallPrediction(
        goalPotId: goalPot.id,
        goalName: goalPot.goalName,
        predictedShortfall: amountNeeded,
        daysUntilDeadline: goalPot.targetDate.difference(DateTime.now()).inDays,
        currentProgress: goalPot.progress,
        recommendedAction: 'Increase contributions immediately or extend deadline',
        severity: ShortfallSeverity.high,
      );
    }

    return null;
  }

  String _generateCatchUpPlan(GoalPotProduct goalPot, double shortfall) {
    final daysRemaining = goalPot.targetDate.difference(DateTime.now()).inDays;
    final dailyCatchUp = shortfall / daysRemaining;
    final weeklyCatchUp = dailyCatchUp * 7;

    return 'Increase weekly contributions by ₦${weeklyCatchUp.toStringAsFixed(0)} to meet goal on time';
  }

  /// Get all shortfall predictions for user
  Future<List<ShortfallPrediction>> getAllShortfallPredictions() async {
    final goalPots = await _goalPotService.getAllGoalPots();
    final predictions = <ShortfallPrediction>[];

    for (final goalPot in goalPots) {
      final prediction = await predictShortfall(goalPot);
      if (prediction != null) {
        predictions.add(prediction);
      }
    }

    return predictions;
  }
}

class ShortfallPrediction {
  final String goalPotId;
  final String goalName;
  final double predictedShortfall;
  final int daysUntilDeadline;
  final double currentProgress;
  final String recommendedAction;
  final ShortfallSeverity severity;

  ShortfallPrediction({
    required this.goalPotId,
    required this.goalName,
    required this.predictedShortfall,
    required this.daysUntilDeadline,
    required this.currentProgress,
    required this.recommendedAction,
    required this.severity,
  });
}

enum ShortfallSeverity {
  low,
  medium,
  high,
}

