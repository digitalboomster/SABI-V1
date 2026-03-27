import 'package:flutter/foundation.dart';
import '../../services/savings_wallet_service.dart';
import '../../models/savings_product.dart';
import '../../../goals/models/goal.dart';

/// Goal Pot Service - Extends existing Goal model
/// Links goals to savings products with visual progress tracking
class GoalPotService {
  final SavingsWalletService _walletService;

  GoalPotService(this._walletService);

  /// Create goal pot from existing Goal
  Future<GoalPotProduct> createFromGoal(Goal goal) async {
    final existing = await _walletService.getProductsByType(
      SavingsProductType.goalPot,
    );

    // Check if goal pot already exists for this goal
    final existingPot = existing.cast<GoalPotProduct>().firstWhere(
      (p) => p.goalName == goal.title,
      orElse: () => GoalPotProduct(
        id: '',
        userId: '',
        balance: 0.0,
        targetAmount: 0.0,
        targetDate: DateTime.now(),
        goalName: '',
        createdAt: DateTime.now(),
      ),
    );

    if (existingPot.id.isNotEmpty) {
      return existingPot;
    }

    // Create new goal pot
    final goalPot = GoalPotProduct(
      id: goal.id,
      userId: '', // Will be set by service
      balance: goal.currentAmount,
      targetAmount: goal.targetAmount,
      targetDate: goal.targetDate,
      goalName: goal.title,
      createdAt: goal.createdAt,
    );

    await _walletService.createProduct(goalPot);
    return goalPot;
  }

  /// Deposit to goal pot
  Future<void> deposit(String goalId, double amount, {String? intent}) async {
    await _walletService.depositToProduct(goalId, amount, intent: intent);
  }

  /// Withdraw from goal pot (no lock, but tracks)
  Future<void> withdraw(String goalId, double amount, {String? intent}) async {
    await _walletService.withdrawFromProduct(goalId, amount, intent: intent);
  }

  /// Get all goal pots
  Future<List<GoalPotProduct>> getAllGoalPots() async {
    final products = await _walletService.getProductsByType(
      SavingsProductType.goalPot,
    );
    return products.cast<GoalPotProduct>().toList();
  }

  /// Get goal pot by ID
  Future<GoalPotProduct?> getGoalPot(String goalId) async {
    final product = await _walletService.getProduct(goalId);
    return product is GoalPotProduct ? product : null;
  }

  /// Forecast completion likelihood
  Future<double> forecastCompletionLikelihood(GoalPotProduct goalPot) async {
    final now = DateTime.now();
    final daysRemaining = goalPot.targetDate.difference(now).inDays;
    final amountNeeded = goalPot.targetAmount - goalPot.balance;
    
    if (daysRemaining <= 0) {
      return goalPot.balance >= goalPot.targetAmount ? 1.0 : 0.0;
    }

    final currentMonthlyRate = goalPot.balance / 
        ((now.difference(goalPot.createdAt).inDays / 30).clamp(1, double.infinity));
    final monthsRemaining = daysRemaining / 30;
    final projectedBalance = goalPot.balance + (currentMonthlyRate * monthsRemaining);

    return (projectedBalance / goalPot.targetAmount).clamp(0.0, 1.0);
  }
}

