import '../../features/portfolio/models/portfolio_allocation.dart';
import '../../features/portfolio/models/portfolio_holding.dart' as holdings;
import '../../features/risk_profiling/models/risk_question.dart';

/// Portfolio Repository Interface
/// Defines contract for portfolio data access
abstract class IPortfolioRepository {
  /// Get current portfolio (derived from user inputs)
  holdings.PortfolioSummary? getCurrentPortfolio();

  /// Check if user has a portfolio
  bool hasPortfolio();

  /// Create actual portfolio from recommendation
  /// Fetches real market prices asynchronously
  Future<holdings.PortfolioSummary> createPortfolioFromRecommendation({
    required PortfolioRecommendation recommendation,
    required double initialInvestment,
  });

  /// Get portfolio recommendation based on risk profile
  Future<PortfolioRecommendation> generateRecommendation(RiskProfile riskProfile);

  /// Get performance for specific timeframe
  List<holdings.PerformanceDataPoint> getPerformanceForTimeframe(
    List<holdings.PerformanceDataPoint> data,
    String timeframe,
  );

  /// Clear portfolio (for testing/reset)
  void clearPortfolio();
}

