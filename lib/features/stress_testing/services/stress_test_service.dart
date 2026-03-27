import '../models/stress_scenario.dart';
import '../../portfolio/models/portfolio_allocation.dart';
import '../../portfolio/services/portfolio_service.dart';
import '../../risk_profiling/models/risk_question.dart';

/// Service for stress testing portfolio resilience
class StressTestService {
  static final StressTestService _instance = StressTestService._internal();
  factory StressTestService() => _instance;
  StressTestService._internal();

  final PortfolioService _portfolioService = PortfolioService();

  /// Get available stress test scenarios
  List<StressScenario> getScenarios() {
    return [
      StressScenario(
        id: '2008_crash',
        name: '2008 Financial Crisis',
        description: 'Simulate the 2008 global financial crisis',
        icon: '📉',
        marketDropPercent: 37.0,
        durationMonths: 18,
        assetClassImpacts: const {
          'Equities': -50.0,
          'Bonds & Fixed Income': -10.0,
          'Alternatives': -30.0,
          'Cash & Short-term': 0.0,
          'Cash & Alternatives': -5.0,
          'Bonds & Cash': -5.0,
        },
      ),
      StressScenario(
        id: 'covid_crash',
        name: '2020 COVID-19 Crash',
        description: 'Simulate the March 2020 market crash',
        icon: '🦠',
        marketDropPercent: 34.0,
        durationMonths: 3,
        assetClassImpacts: const {
          'Equities': -35.0,
          'Bonds & Fixed Income': -5.0,
          'Alternatives': -25.0,
          'Cash & Short-term': 0.0,
          'Cash & Alternatives': -10.0,
          'Bonds & Cash': -3.0,
        },
      ),
      StressScenario(
        id: 'inflation_spike',
        name: 'High Inflation Scenario',
        description: 'Simulate rapid inflation and interest rate hikes',
        icon: '📊',
        marketDropPercent: 20.0,
        durationMonths: 12,
        assetClassImpacts: const {
          'Equities': -15.0,
          'Bonds & Fixed Income': -12.0,
          'Alternatives': 5.0, // Real assets often do well
          'Cash & Short-term': -8.0,
          'Cash & Alternatives': -3.0,
          'Bonds & Cash': -10.0,
        },
      ),
      StressScenario(
        id: 'tech_crash',
        name: 'Tech Sector Crash',
        description: 'Simulate a technology sector downturn',
        icon: '💻',
        marketDropPercent: 25.0,
        durationMonths: 9,
        assetClassImpacts: const {
          'Equities': -30.0,
          'Bonds & Fixed Income': 2.0, // Bonds rally in equity crashes
          'Alternatives': -10.0,
          'Cash & Short-term': 0.0,
          'Cash & Alternatives': -5.0,
          'Bonds & Cash': 1.0,
        },
      ),
    ];
  }

  /// Run stress test on portfolio
  Future<StressTestResult> runStressTest(
    StressScenario scenario,
    RiskProfile riskProfile,
  ) async {
    final portfolio = await _portfolioService.generateRecommendation(riskProfile);
    final initialValue = 1000000.0; // Mock portfolio value: ₦1M

    // Calculate portfolio impact based on asset class allocations
    double totalImpact = 0.0;
    for (var allocation in portfolio.allocations) {
      final impact = scenario.assetClassImpacts[allocation.assetClass] ?? 0.0;
      totalImpact += (allocation.percentage / 100) * impact;
    }

    final portfolioValueAfter = initialValue * (1 + totalImpact / 100);
    final portfolioLossPercent = (portfolioValueAfter - initialValue) / initialValue * 100;

    // Estimate recovery time (conservative portfolios recover faster)
    double recoveryMonths;
    String resilienceRating;
    if (riskProfile.riskCategory == 'Conservative') {
      recoveryMonths = scenario.durationMonths * 0.8;
      resilienceRating = portfolioLossPercent.abs() < 15 ? 'Excellent' : 'Good';
    } else if (riskProfile.riskCategory == 'Moderate') {
      recoveryMonths = scenario.durationMonths * 1.2;
      resilienceRating = portfolioLossPercent.abs() < 25 ? 'Good' : 'Fair';
    } else {
      recoveryMonths = scenario.durationMonths * 1.5;
      resilienceRating = portfolioLossPercent.abs() < 35 ? 'Fair' : 'Poor';
    }

    // Generate analysis
    String analysis;
    if (resilienceRating == 'Excellent') {
      analysis =
          'Your portfolio is highly resilient. The ${riskProfile.riskCategory.toLowerCase()} allocation protected your capital well during this crisis. Bonds and cash provided stability while equities eventually recovered.';
    } else if (resilienceRating == 'Good') {
      analysis =
          'Your portfolio weathered the storm reasonably well. The balanced allocation helped limit losses. Recovery is expected within ${recoveryMonths.toStringAsFixed(0)} months.';
    } else if (resilienceRating == 'Fair') {
      analysis =
          'Your portfolio experienced significant volatility, which is expected for ${riskProfile.riskCategory.toLowerCase()} allocations during major crises. However, historical data shows recovery typically occurs within ${recoveryMonths.toStringAsFixed(0)} months.';
    } else {
      analysis =
          'Your aggressive allocation amplified losses during this crisis. However, with a long-term perspective, aggressive portfolios historically recover stronger. Recovery may take ${recoveryMonths.toStringAsFixed(0)} months, but you positioned yourself for superior long-term returns.';
    }

    return StressTestResult(
      scenario: scenario,
      portfolioValueBefore: initialValue,
      portfolioValueAfter: portfolioValueAfter,
      portfolioLossPercent: portfolioLossPercent,
      portfolioRecoveryMonths: recoveryMonths,
      resilienceRating: resilienceRating,
      analysis: analysis,
    );
  }
}

