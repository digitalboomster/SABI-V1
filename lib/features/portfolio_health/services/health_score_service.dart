import '../models/health_score.dart';
import '../../portfolio/models/portfolio_allocation.dart';
import '../../portfolio/models/portfolio_holding.dart' show PortfolioSummary, PortfolioHolding, PerformanceDataPoint;
import '../../risk_profiling/models/risk_question.dart';

/// Service for calculating Portfolio Health Score with predictive warnings
class HealthScoreService {
  static final HealthScoreService _instance = HealthScoreService._internal();
  factory HealthScoreService() => _instance;
  HealthScoreService._internal();

  /// Calculate health score based on portfolio and risk profile
  PortfolioHealthScore calculateHealthScore({
    required RiskProfile riskProfile,
    required PortfolioRecommendation portfolio,
    double? currentValue,
    double? goalValue,
    DateTime? goalDeadline,
    List<PortfolioHolding>? currentHoldings,
    double? portfolioVolatility,
  }) {
    // Diversification Score (0-100)
    final diversificationScore = _calculateDiversificationScore(portfolio);

    // Risk Alignment Score (0-100)
    final riskAlignmentScore = _calculateRiskAlignmentScore(
      riskProfile,
      portfolio,
    );

    // Goal Progress Score (0-100)
    final goalProgressScore = _calculateGoalProgressScore(
      currentValue,
      goalValue,
      goalDeadline,
    );

    // Performance Score (0-100)
    final performanceScore = _calculatePerformanceScore(portfolio);

    // Rebalancing Score (0-100)
    final rebalancingScore = _calculateRebalancingScore(
      portfolio,
      currentHoldings,
    );

    // Volatility Score (0-100) - new
    final volatilityScore = _calculateVolatilityScore(
      portfolio,
      portfolioVolatility,
    );

    // Liquidity Score (0-100) - new
    final liquidityScore = _calculateLiquidityScore(
      portfolio,
      currentHoldings,
    );

    final metrics = HealthMetrics(
      diversificationScore: diversificationScore,
      riskAlignmentScore: riskAlignmentScore,
      goalProgressScore: goalProgressScore,
      performanceScore: performanceScore,
      rebalancingScore: rebalancingScore,
      volatilityScore: volatilityScore,
      liquidityScore: liquidityScore,
    );

    final factors = _generateHealthFactors(metrics);

    // Generate predictive warnings
    final warnings = _generatePredictiveWarnings(
      portfolio,
      currentValue,
      goalValue,
      goalDeadline,
      currentHoldings,
      metrics,
    );

    final overallScore = metrics.averageScore;
    final status = _getStatusFromScore(overallScore);

    return PortfolioHealthScore(
      overallScore: overallScore,
      metrics: metrics,
      factors: factors,
      status: status,
      lastUpdated: DateTime.now(),
      warnings: warnings,
    );
  }

  double _calculateGoalProgressScore(
    double? currentValue,
    double? goalValue,
    DateTime? goalDeadline,
  ) {
    if (currentValue == null || goalValue == null) return 75.0;

    final progress = (currentValue / goalValue * 100).clamp(0.0, 100.0);

    // Adjust for deadline if provided
    if (goalDeadline != null) {
      final now = DateTime.now();
      final totalDays = goalDeadline.difference(now).inDays;
      if (totalDays > 0) {
        final daysElapsed = now.difference(now.subtract(Duration(days: totalDays))).inDays;
        final expectedProgress = (daysElapsed / totalDays * 100).clamp(0.0, 100.0);
        // Penalize if behind schedule
        if (progress < expectedProgress - 10) {
          return (progress * 0.8).clamp(0.0, 100.0);
        }
      }
    }

    return progress;
  }

  double _calculatePerformanceScore(PortfolioRecommendation portfolio) {
    // Score based on expected return
    if (portfolio.expectedReturn >= 12) return 90.0;
    if (portfolio.expectedReturn >= 10) return 85.0;
    if (portfolio.expectedReturn >= 8) return 75.0;
    if (portfolio.expectedReturn >= 6) return 65.0;
    return 55.0;
  }

  double _calculateRebalancingScore(
    PortfolioRecommendation portfolio,
    List<PortfolioHolding>? currentHoldings,
  ) {
    if (currentHoldings == null || currentHoldings.isEmpty) return 90.0;

    // Calculate drift from target allocations
    double totalDrift = 0.0;
    for (final targetAlloc in portfolio.allocations) {
      final currentAlloc = currentHoldings
          .where((h) => _matchesAssetClass(h.type, targetAlloc.assetClass))
          .fold<double>(0.0, (sum, h) => sum + h.allocation);

      final drift = (currentAlloc - targetAlloc.percentage).abs();
      totalDrift += drift;
    }

    // Score decreases with drift
    if (totalDrift < 5) return 95.0;
    if (totalDrift < 10) return 85.0;
    if (totalDrift < 15) return 75.0;
    if (totalDrift < 20) return 65.0;
    return 50.0;
  }

  bool _matchesAssetClass(String holdingType, String assetClass) {
    final lowerType = holdingType.toLowerCase();
    final lowerClass = assetClass.toLowerCase();

    if (lowerClass.contains('equity') || lowerClass.contains('stock')) {
      return lowerType.contains('stock') || lowerType.contains('equity');
    }
    if (lowerClass.contains('bond') || lowerClass.contains('fixed')) {
      return lowerType.contains('bond') || lowerType.contains('fixed');
    }
    if (lowerClass.contains('money market') || lowerClass.contains('cash')) {
      return lowerType.contains('money market') || lowerType.contains('cash') || lowerType.contains('mm');
    }
    return false;
  }

  double _calculateVolatilityScore(
    PortfolioRecommendation portfolio,
    double? portfolioVolatility,
  ) {
    final volatility = portfolioVolatility ?? portfolio.expectedVolatility;

    // Lower volatility is better (for most investors)
    if (volatility < 10) return 95.0;
    if (volatility < 15) return 85.0;
    if (volatility < 20) return 75.0;
    if (volatility < 25) return 65.0;
    return 55.0;
  }

  double _calculateLiquidityScore(
    PortfolioRecommendation portfolio,
    List<PortfolioHolding>? currentHoldings,
  ) {
    // Calculate percentage in liquid assets (money market, cash)
    double liquidPercentage = 0.0;
    if (currentHoldings != null && currentHoldings.isNotEmpty) {
      final totalValue = currentHoldings.fold<double>(0.0, (sum, h) => sum + h.totalValue);
      final liquidValue = currentHoldings
          .where((h) => h.type.toLowerCase().contains('money market') ||
              h.type.toLowerCase().contains('cash') ||
              h.type.toLowerCase().contains('mm'))
          .fold<double>(0.0, (sum, h) => sum + h.totalValue);

      if (totalValue > 0) {
        liquidPercentage = (liquidValue / totalValue) * 100;
      }
    } else {
      // Use target allocation
      liquidPercentage = portfolio.allocations
          .where((a) => a.assetClass.toLowerCase().contains('money market') ||
              a.assetClass.toLowerCase().contains('cash'))
          .fold<double>(0.0, (sum, a) => sum + a.percentage);
    }

    // Optimal liquidity is 5-15%
    if (liquidPercentage >= 5 && liquidPercentage <= 15) return 95.0;
    if (liquidPercentage >= 3 && liquidPercentage <= 20) return 85.0;
    if (liquidPercentage >= 1 && liquidPercentage <= 25) return 75.0;
    if (liquidPercentage < 1) return 50.0; // Too low
    return 65.0; // Too high (opportunity cost)
  }

  List<PredictiveWarning> _generatePredictiveWarnings(
    PortfolioRecommendation portfolio,
    double? currentValue,
    double? goalValue,
    DateTime? goalDeadline,
    List<PortfolioHolding>? currentHoldings,
    HealthMetrics metrics,
  ) {
    final warnings = <PredictiveWarning>[];

    // 1. Portfolio drift prediction (before 5% threshold)
    if (currentHoldings != null && currentHoldings.isNotEmpty) {
      double maxDrift = 0.0;
      String? driftingAsset;

      for (final targetAlloc in portfolio.allocations) {
        final currentAlloc = currentHoldings
            .where((h) => _matchesAssetClass(h.type, targetAlloc.assetClass))
            .fold<double>(0.0, (sum, h) => sum + h.allocation);

        final drift = (currentAlloc - targetAlloc.percentage).abs();
        if (drift > maxDrift) {
          maxDrift = drift;
          driftingAsset = targetAlloc.assetClass;
        }
      }

      if (maxDrift >= 3.5 && maxDrift < 5.0) {
        warnings.add(PredictiveWarning(
          type: 'drift',
          message: '${driftingAsset ?? "Portfolio"} allocation is drifting (${maxDrift.toStringAsFixed(1)}% from target). Rebalancing may be needed soon.',
          action: 'Consider rebalancing before drift exceeds 5% threshold',
          severity: PredictiveWarningSeverity.medium,
          predictedDate: DateTime.now().add(const Duration(days: 30)),
        ));
      } else if (maxDrift >= 5.0) {
        warnings.add(PredictiveWarning(
          type: 'drift',
          message: 'Portfolio drift detected: ${maxDrift.toStringAsFixed(1)}% deviation from target allocation',
          action: 'Rebalancing recommended to restore target allocation',
          severity: PredictiveWarningSeverity.high,
        ));
      }
    }

    // 2. Goal shortfall warning (6 months ahead)
    if (currentValue != null && goalValue != null && goalDeadline != null) {
      final now = DateTime.now();
      final monthsUntilDeadline = (goalDeadline.difference(now).inDays / 30).ceil();
      
      if (monthsUntilDeadline <= 6 && monthsUntilDeadline > 0) {
        final progress = (currentValue / goalValue * 100).clamp(0.0, 100.0);
        final requiredProgress = ((6 - monthsUntilDeadline) / 6 * 100).clamp(0.0, 100.0);

        if (progress < requiredProgress - 10) {
          final shortfall = goalValue - currentValue;
          warnings.add(PredictiveWarning(
            type: 'goal_shortfall',
            message: 'Goal shortfall detected: ₦${shortfall.toStringAsFixed(0)} needed to reach target',
            action: 'Consider increasing monthly contributions by ${(shortfall / monthsUntilDeadline).toStringAsFixed(0)} to meet goal',
            severity: PredictiveWarningSeverity.high,
            predictedDate: goalDeadline,
          ));
        }
      }
    }

    // 3. Liquidity ratio alerts
    if (metrics.liquidityScore < 60) {
      warnings.add(PredictiveWarning(
        type: 'liquidity',
        message: 'Your liquidity ratio dropped below recommended levels',
        action: 'Consider adding a short-term fund or money market allocation for better liquidity',
        severity: PredictiveWarningSeverity.medium,
      ));
    }

    // 4. Underperformance early detection
    if (metrics.performanceScore < 70) {
      warnings.add(PredictiveWarning(
        type: 'underperformance',
        message: 'Portfolio performance is below target. Review allocation strategy.',
        action: 'Consider reviewing your asset allocation or increasing contributions',
        severity: PredictiveWarningSeverity.medium,
      ));
    }

    return warnings;
  }

  double _calculateDiversificationScore(PortfolioRecommendation portfolio) {
    // More asset classes = better diversification
    final numAssetClasses = portfolio.allocations.length;
    if (numAssetClasses >= 5) return 95.0;
    if (numAssetClasses >= 3) return 85.0;
    return 70.0;
  }

  double _calculateRiskAlignmentScore(
    RiskProfile riskProfile,
    PortfolioRecommendation portfolio,
  ) {
    // Check if portfolio risk matches profile risk
    final riskMatch = portfolio.riskCategory == riskProfile.riskCategory;
    if (riskMatch) return 95.0;

    // Close match (e.g., Conservative vs Moderate)
    final riskLevels = [
      'Conservative',
      'Moderate',
      'Aggressive',
      'VeryAggressive'
    ];
    final profileIndex = riskLevels.indexOf(riskProfile.riskCategory);
    final portfolioIndex = riskLevels.indexOf(portfolio.riskCategory);

    if ((profileIndex - portfolioIndex).abs() == 1) return 80.0;
    return 60.0;
  }

  List<HealthFactor> _generateHealthFactors(HealthMetrics metrics) {
    return [
      HealthFactor(
        name: 'Diversification',
        score: metrics.diversificationScore,
        description: 'Your portfolio is well-diversified across asset classes',
        recommendation: metrics.diversificationScore < 80
            ? 'Consider adding more asset classes for better diversification'
            : 'Excellent diversification - maintain current allocation',
        status: _getFactorStatus(metrics.diversificationScore),
      ),
      HealthFactor(
        name: 'Risk Alignment',
        score: metrics.riskAlignmentScore,
        description: 'Portfolio matches your risk tolerance',
        recommendation: metrics.riskAlignmentScore < 80
            ? 'Review your risk profile to ensure alignment'
            : 'Perfect alignment with your risk profile',
        status: _getFactorStatus(metrics.riskAlignmentScore),
      ),
      HealthFactor(
        name: 'Goal Progress',
        score: metrics.goalProgressScore,
        description: 'On track to meet your financial goals',
        recommendation: metrics.goalProgressScore < 70
            ? 'Consider increasing contributions to accelerate progress'
            : 'Keep up the great work!',
        status: _getFactorStatus(metrics.goalProgressScore),
      ),
      HealthFactor(
        name: 'Performance',
        score: metrics.performanceScore,
        description: 'Portfolio performing well relative to targets',
        recommendation: metrics.performanceScore < 75
            ? 'Review allocation strategy for improvement opportunities'
            : 'Strong performance - maintain strategy',
        status: _getFactorStatus(metrics.performanceScore),
      ),
      HealthFactor(
        name: 'Rebalancing',
        score: metrics.rebalancingScore,
        description: 'Portfolio is well-balanced',
        recommendation: metrics.rebalancingScore < 80
            ? 'Time to rebalance - consider adjusting allocations'
            : 'Portfolio is balanced - no action needed',
        status: _getFactorStatus(metrics.rebalancingScore),
      ),
      HealthFactor(
        name: 'Volatility',
        score: metrics.volatilityScore,
        description: 'Portfolio volatility is within acceptable range',
        recommendation: metrics.volatilityScore < 70
            ? 'High volatility detected - consider adding more stable assets'
            : 'Volatility is well-managed',
        status: _getFactorStatus(metrics.volatilityScore),
      ),
      HealthFactor(
        name: 'Liquidity',
        score: metrics.liquidityScore,
        description: 'Adequate liquidity for short-term needs',
        recommendation: metrics.liquidityScore < 70
            ? 'Your liquidity ratio dropped; consider adding a short-term fund'
            : 'Good liquidity balance maintained',
        status: _getFactorStatus(metrics.liquidityScore),
      ),
    ];
  }

  HealthFactorStatus _getFactorStatus(double score) {
    if (score >= 85) return HealthFactorStatus.excellent;
    if (score >= 70) return HealthFactorStatus.good;
    if (score >= 55) return HealthFactorStatus.fair;
    return HealthFactorStatus.needsAttention;
  }

  String _getStatusFromScore(double score) {
    if (score >= 85) return 'Excellent';
    if (score >= 70) return 'Good';
    if (score >= 55) return 'Fair';
    return 'Needs Attention';
  }
}

