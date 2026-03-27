import 'package:flutter/foundation.dart';
import '../models/goal.dart';
import '../../portfolio/services/portfolio_service.dart';
import '../../portfolio/models/portfolio_allocation.dart';
import '../../savings/models/savings_product.dart';
import '../../savings/services/savings_wallet_service.dart';
import '../../../core/di/service_locator.dart';

/// Goal Investment Router
/// Routes goal funds to appropriate investments based on time horizon and risk
class GoalInvestmentRouter {
  final PortfolioService _portfolioService = ServiceLocator().portfolioService;
  final SavingsWalletService _savingsWallet = ServiceLocator().savingsWalletService;

  /// Calculate recommended routing for a goal
  Future<GoalRoutingRecommendation> calculateRouting(Goal goal) async {
    final timeHorizon = _calculateTimeHorizon(goal.targetDate);
    final riskLevel = _determineRiskLevel(timeHorizon, goal.type);
    
    // Determine allocation split
    final allocation = _calculateAllocation(timeHorizon, riskLevel);
    
    // Calculate amounts
    final totalAmount = goal.currentAmount;
    final savingsAmount = totalAmount * allocation.savingsPercentage;
    final investmentAmount = totalAmount * allocation.investmentPercentage;
    
    return GoalRoutingRecommendation(
      goalId: goal.id,
      goalTitle: goal.title,
      timeHorizon: timeHorizon,
      riskLevel: riskLevel,
      currentAmount: totalAmount,
      recommendedSavingsAmount: savingsAmount,
      recommendedInvestmentAmount: investmentAmount,
      allocation: allocation,
      rationale: _generateRationale(timeHorizon, riskLevel),
    );
  }

  /// Calculate time horizon in years
  int _calculateTimeHorizon(DateTime targetDate) {
    final now = DateTime.now();
    if (targetDate.isBefore(now)) return 0;
    final difference = targetDate.difference(now);
    return (difference.inDays / 365).ceil();
  }

  /// Determine risk level based on time horizon and goal type
  String _determineRiskLevel(int timeHorizon, GoalType goalType) {
    // Emergency goals should always be conservative
    if (goalType == GoalType.emergency) {
      return 'Conservative';
    }
    
    // Short-term goals: conservative
    if (timeHorizon < 1) {
      return 'Conservative';
    }
    
    // Medium-term: moderate
    if (timeHorizon < 3) {
      return 'Moderate';
    }
    
    // Long-term: aggressive
    return 'Aggressive';
  }

  /// Calculate allocation percentages
  GoalAllocation _calculateAllocation(int timeHorizon, String riskLevel) {
    if (timeHorizon < 1) {
      // Short-term: mostly savings
      return GoalAllocation(
        savingsPercentage: 0.90,
        investmentPercentage: 0.10,
        equityPercentage: 0.05,
        bondPercentage: 0.05,
      );
    } else if (timeHorizon < 3) {
      // Medium-term: balanced
      return GoalAllocation(
        savingsPercentage: 0.40,
        investmentPercentage: 0.60,
        equityPercentage: 0.40,
        bondPercentage: 0.20,
      );
    } else if (timeHorizon < 5) {
      // Medium-long: growth
      return GoalAllocation(
        savingsPercentage: 0.20,
        investmentPercentage: 0.80,
        equityPercentage: 0.60,
        bondPercentage: 0.20,
      );
    } else {
      // Long-term: aggressive
      return GoalAllocation(
        savingsPercentage: 0.10,
        investmentPercentage: 0.90,
        equityPercentage: 0.80,
        bondPercentage: 0.10,
      );
    }
  }

  /// Generate rationale for routing recommendation
  String _generateRationale(int timeHorizon, String riskLevel) {
    if (timeHorizon < 1) {
      return 'Short-term goal: Keeping funds in savings ensures liquidity and safety.';
    } else if (timeHorizon < 3) {
      return 'Medium-term goal: Balanced approach with 60% investments for growth while maintaining liquidity.';
    } else if (timeHorizon < 5) {
      return 'Medium-long term: Growth-focused allocation with 80% investments to maximize returns.';
    } else {
      return 'Long-term goal: Aggressive allocation with 90% investments for maximum growth potential.';
    }
  }

  /// Execute routing - move funds from savings to investments
  Future<void> executeRouting(
    GoalRoutingRecommendation recommendation,
  ) async {
    try {
      // Get goal's current savings products
      final allProducts = await _savingsWallet.getAllProducts();
      final goalProducts = allProducts.where((p) {
        // Match products linked to this goal (would need goal linking in production)
        return p.type == SavingsProductType.goalPot;
      }).toList();

      // Calculate total in goal savings
      final totalSavings = goalProducts.fold<double>(
        0.0,
        (sum, p) => sum + p.balance,
      );

      // Route recommended amount to investments
      if (recommendation.recommendedInvestmentAmount > 0 &&
          totalSavings >= recommendation.recommendedInvestmentAmount) {
        // Create portfolio position for this goal
        // In production, would create actual positions
        debugPrint(
          'Routing ₦${recommendation.recommendedInvestmentAmount.toStringAsFixed(0)} '
          'from goal "${recommendation.goalTitle}" to investments',
        );
      }
    } catch (e) {
      debugPrint('Error executing routing: $e');
      rethrow;
    }
  }
}

/// Goal Routing Recommendation
class GoalRoutingRecommendation {
  final String goalId;
  final String goalTitle;
  final int timeHorizon; // Years
  final String riskLevel;
  final double currentAmount;
  final double recommendedSavingsAmount;
  final double recommendedInvestmentAmount;
  final GoalAllocation allocation;
  final String rationale;

  GoalRoutingRecommendation({
    required this.goalId,
    required this.goalTitle,
    required this.timeHorizon,
    required this.riskLevel,
    required this.currentAmount,
    required this.recommendedSavingsAmount,
    required this.recommendedInvestmentAmount,
    required this.allocation,
    required this.rationale,
  });
}

/// Goal Allocation
class GoalAllocation {
  final double savingsPercentage;
  final double investmentPercentage;
  final double equityPercentage;
  final double bondPercentage;

  GoalAllocation({
    required this.savingsPercentage,
    required this.investmentPercentage,
    required this.equityPercentage,
    required this.bondPercentage,
  });
}
