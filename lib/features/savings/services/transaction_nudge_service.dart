import 'package:flutter/foundation.dart';
import '../services/savings_wallet_service.dart';
import '../products/goal_pots/goal_pot_service.dart';
import '../models/savings_product.dart';

/// Transaction Nudge Service
/// Real-time contextual nudges during transactions
class TransactionNudgeService {
  final SavingsWalletService _walletService;
  final GoalPotService _goalPotService;

  TransactionNudgeService(this._walletService, this._goalPotService);

  /// Generate nudge for transaction
  Future<TransactionNudge?> generateNudge({
    required double transactionAmount,
    required String? category,
    required String? merchant,
  }) async {
    // Check budget overshoot
    final budgetNudge = await _checkBudgetOvershoot(category, transactionAmount);
    if (budgetNudge != null) return budgetNudge;

    // Check goal progress
    final goalNudge = await _checkGoalProgress(transactionAmount);
    if (goalNudge != null) return goalNudge;

    // Positive reinforcement
    final positiveNudge = await _checkPositiveReinforcement();
    if (positiveNudge != null) return positiveNudge;

    return null;
  }

  /// Check if transaction exceeds budget
  Future<TransactionNudge?> _checkBudgetOvershoot(
    String? category,
    double amount,
  ) async {
    // Mock budget check - will be enhanced with real budget tracking
    if (category == 'Food' && amount > 5000) {
      return TransactionNudge(
        type: NudgeType.warning,
        message: 'Food spending: ₦${amount.toStringAsFixed(0)} exceeds typical budget',
        action: 'Consider reducing dining out this week',
        icon: '⚠️',
      );
    }

    return null;
  }

  /// Check goal progress opportunities
  Future<TransactionNudge?> _checkGoalProgress(double amount) async {
    final goalPots = await _goalPotService.getAllGoalPots();
    
    for (final goal in goalPots) {
      final progress = goal.progress;
      if (progress >= 0.9 && progress < 1.0) {
        final remaining = goal.targetAmount - goal.balance;
        if (amount >= remaining * 0.5) {
          return TransactionNudge(
            type: NudgeType.opportunity,
            message: 'You\'re ${(progress * 100).toStringAsFixed(0)}% to your ${goal.goalName} goal!',
            action: 'Consider adding ₦${remaining.toStringAsFixed(0)} to complete it',
            icon: '🎯',
          );
        }
      }
    }

    return null;
  }

  /// Check for positive reinforcement opportunities
  Future<TransactionNudge?> _checkPositiveReinforcement() async {
    final totalSavings = await _walletService.getTotalSavings();
    
    // Check for milestones
    if (totalSavings >= 100000 && totalSavings < 105000) {
      return TransactionNudge(
        type: NudgeType.celebration,
        message: 'Amazing! You\'ve saved over ₦100,000! 🎉',
        action: 'Keep up the great work',
        icon: '🎊',
      );
    }

    return null;
  }
}

class TransactionNudge {
  final NudgeType type;
  final String message;
  final String action;
  final String icon;

  TransactionNudge({
    required this.type,
    required this.message,
    required this.action,
    required this.icon,
  });
}

enum NudgeType {
  warning,
  opportunity,
  celebration,
  reminder,
}

