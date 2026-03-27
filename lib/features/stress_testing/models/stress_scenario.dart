/// Stress test scenario model
class StressScenario {
  final String id;
  final String name;
  final String description;
  final String icon;
  final double marketDropPercent; // How much market drops
  final int durationMonths; // How long the downturn lasts
  final Map<String, double> assetClassImpacts; // How each asset class performs

  const StressScenario({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.marketDropPercent,
    required this.durationMonths,
    required this.assetClassImpacts,
  });
}

/// Stress test result
class StressTestResult {
  final StressScenario scenario;
  final double portfolioValueBefore;
  final double portfolioValueAfter;
  final double portfolioLossPercent;
  final double portfolioRecoveryMonths;
  final String resilienceRating; // Excellent, Good, Fair, Poor
  final String analysis;

  const StressTestResult({
    required this.scenario,
    required this.portfolioValueBefore,
    required this.portfolioValueAfter,
    required this.portfolioLossPercent,
    required this.portfolioRecoveryMonths,
    required this.resilienceRating,
    required this.analysis,
  });
}

