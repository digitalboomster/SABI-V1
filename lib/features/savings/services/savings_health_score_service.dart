import 'package:flutter/foundation.dart';
import '../models/savings_product.dart';
import '../services/savings_wallet_service.dart';
import '../../portfolio/services/virtual_wallet_service.dart';
import '../../budget/services/safe_to_spend_service.dart';

/// Savings Health Score Service
/// Calculates a real-time score reflecting resilience, liquidity, and future-readiness
class SavingsHealthScoreService {
  final SavingsWalletService _savingsWallet;
  final VirtualWalletService _walletService = VirtualWalletService();
  final SafeToSpendService _safeToSpendService = SafeToSpendService();

  SavingsHealthScoreService(this._savingsWallet);

  /// Calculate savings health score (0-100)
  Future<SavingsHealthResult> calculateHealthScore() async {
    try {
      final products = await _savingsWallet.getAllProducts();
      final totalSavings = await _savingsWallet.getTotalSavings();
      final wallet = await _walletService.getOrCreateWallet();
      final safeToSpend = await _safeToSpendService.calculateSafeToSpend();

      // Calculate factors
      final liquidityScore = _calculateLiquidityScore(products, safeToSpend.safeToSpend);
      final resilienceScore = _calculateResilienceScore(products, wallet.totalValue);
      final diversificationScore = _calculateDiversificationScore(products);
      final consistencyScore = _calculateConsistencyScore(products);

      // Weighted average
      final overallScore = (
        liquidityScore * 0.30 +
        resilienceScore * 0.30 +
        diversificationScore * 0.20 +
        consistencyScore * 0.20
      ).clamp(0.0, 100.0);

      String status;
      if (overallScore >= 80) {
        status = 'Excellent';
      } else if (overallScore >= 60) {
        status = 'Good';
      } else if (overallScore >= 40) {
        status = 'Fair';
      } else {
        status = 'Needs Attention';
      }

      return SavingsHealthResult(
        score: overallScore,
        status: status,
        liquidityScore: liquidityScore,
        resilienceScore: resilienceScore,
        diversificationScore: diversificationScore,
        consistencyScore: consistencyScore,
        factors: _generateFactors(
          liquidityScore,
          resilienceScore,
          diversificationScore,
          consistencyScore,
        ),
      );
    } catch (e) {
      debugPrint('⚠️ Failed to calculate savings health score: $e');
      return SavingsHealthResult(
        score: 0.0,
        status: 'Unknown',
        liquidityScore: 0.0,
        resilienceScore: 0.0,
        diversificationScore: 0.0,
        consistencyScore: 0.0,
        factors: ['Unable to calculate health score'],
      );
    }
  }

  /// Calculate liquidity score (0-100)
  double _calculateLiquidityScore(
    List<SavingsProduct> products,
    double safeToSpend,
  ) {
    final flexiSave = products
        .where((p) => p.type == SavingsProductType.flexisave)
        .fold<double>(0.0, (sum, p) => sum + p.balance);

    // Ideal: 3-6 months expenses in liquid savings
    // For MVP, assume ₦50k minimum for good liquidity
    final idealLiquidity = 50000.0;
    final liquidityRatio = flexiSave > 0 ? (flexiSave / idealLiquidity).clamp(0.0, 2.0) : 0.0;

    return (liquidityRatio * 50).clamp(0.0, 100.0);
  }

  /// Calculate resilience score (0-100)
  double _calculateResilienceScore(
    List<SavingsProduct> products,
    double totalValue,
  ) {
    // Check for emergency fund
    final emergencyFunds = products
        .where((p) => p.type == SavingsProductType.goalPot)
        .where((p) {
          final pot = p as GoalPotProduct;
          return pot.goalName.toLowerCase().contains('emergency') ||
              pot.goalName.toLowerCase().contains('buffer');
        })
        .fold<double>(0.0, (sum, p) => sum + p.balance);

    // Ideal: 3-6 months expenses
    final idealEmergency = totalValue * 0.10; // 10% of total value
    final emergencyRatio = idealEmergency > 0
        ? (emergencyFunds / idealEmergency).clamp(0.0, 2.0)
        : 0.0;

    return (emergencyRatio * 50).clamp(0.0, 100.0);
  }

  /// Calculate diversification score (0-100)
  double _calculateDiversificationScore(List<SavingsProduct> products) {
    if (products.isEmpty) return 0.0;

    // Count unique product types
    final uniqueTypes = products.map((p) => p.type).toSet().length;
    final maxTypes = SavingsProductType.values.length;

    // Diversification bonus for having multiple product types
    final typeDiversity = (uniqueTypes / maxTypes) * 50;

    // Balance distribution bonus
    final totalBalance = products.fold<double>(0.0, (sum, p) => sum + p.balance);
    if (totalBalance == 0) return typeDiversity;

    double balanceDiversity = 0.0;
    for (final product in products) {
      final allocation = product.balance / totalBalance;
      // Reward balanced distribution (not too concentrated)
      if (allocation > 0.1 && allocation < 0.5) {
        balanceDiversity += 10;
      }
    }

    return (typeDiversity + balanceDiversity).clamp(0.0, 100.0);
  }

  /// Calculate consistency score (0-100)
  double _calculateConsistencyScore(List<SavingsProduct> products) {
    // For MVP, assume consistency based on number of active products
    // In production, would analyze transaction history
    final activeProducts = products.where((p) => p.balance > 0).length;
    final consistency = (activeProducts * 20.0).clamp(0.0, 100.0);
    return consistency;
  }

  /// Generate factors affecting the score
  List<String> _generateFactors(
    double liquidity,
    double resilience,
    double diversification,
    double consistency,
  ) {
    final factors = <String>[];

    if (liquidity < 60) {
      factors.add('Low liquidity - consider increasing FlexiSave balance');
    }
    if (resilience < 60) {
      factors.add('Emergency fund below recommended level');
    }
    if (diversification < 50) {
      factors.add('Limited product diversification');
    }
    if (consistency < 50) {
      factors.add('Inconsistent savings activity');
    }

    if (factors.isEmpty) {
      factors.add('All metrics are healthy');
    }

    return factors;
  }
}

/// Savings Health Result
class SavingsHealthResult {
  final double score; // 0-100
  final String status; // 'Excellent', 'Good', 'Fair', 'Needs Attention'
  final double liquidityScore;
  final double resilienceScore;
  final double diversificationScore;
  final double consistencyScore;
  final List<String> factors;

  SavingsHealthResult({
    required this.score,
    required this.status,
    required this.liquidityScore,
    required this.resilienceScore,
    required this.diversificationScore,
    required this.consistencyScore,
    required this.factors,
  });
}
