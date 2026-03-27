/// Portfolio Health Score Model
/// Multi-dimensional health assessment with Bee Hive visualization
class PortfolioHealthScore {
  final double overallScore; // 0-100
  final HealthMetrics metrics;
  final List<HealthFactor> factors;
  final String status; // 'Excellent', 'Good', 'Fair', 'Needs Attention'
  final DateTime lastUpdated;
  final List<PredictiveWarning> warnings; // New: predictive warnings

  const PortfolioHealthScore({
    required this.overallScore,
    required this.metrics,
    required this.factors,
    required this.status,
    required this.lastUpdated,
    this.warnings = const [],
  });
}

/// Predictive Warning Model
/// Warnings about potential issues before they become problems
class PredictiveWarning {
  final String type; // 'drift', 'goal_shortfall', 'liquidity', 'underperformance'
  final String message;
  final String action;
  final PredictiveWarningSeverity severity;
  final DateTime? predictedDate; // When the issue might occur

  const PredictiveWarning({
    required this.type,
    required this.message,
    required this.action,
    required this.severity,
    this.predictedDate,
  });
}

enum PredictiveWarningSeverity {
  low,
  medium,
  high,
}

class HealthMetrics {
  final double diversificationScore; // 0-100
  final double riskAlignmentScore; // 0-100
  final double goalProgressScore; // 0-100
  final double performanceScore; // 0-100
  final double rebalancingScore; // 0-100
  final double volatilityScore; // 0-100 (new)
  final double liquidityScore; // 0-100 (new)

  const HealthMetrics({
    required this.diversificationScore,
    required this.riskAlignmentScore,
    required this.goalProgressScore,
    required this.performanceScore,
    required this.rebalancingScore,
    this.volatilityScore = 75.0,
    this.liquidityScore = 75.0,
  });

  double get averageScore {
    return (diversificationScore +
            riskAlignmentScore +
            goalProgressScore +
            performanceScore +
            rebalancingScore +
            volatilityScore +
            liquidityScore) /
        7;
  }
}

class HealthFactor {
  final String name;
  final double score; // 0-100
  final String description;
  final String recommendation;
  final HealthFactorStatus status;

  const HealthFactor({
    required this.name,
    required this.score,
    required this.description,
    required this.recommendation,
    required this.status,
  });
}

enum HealthFactorStatus {
  excellent,
  good,
  fair,
  needsAttention,
}

