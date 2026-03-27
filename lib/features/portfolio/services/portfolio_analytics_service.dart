import 'dart:math' as math;
import '../models/portfolio_holding.dart' as holdings;
import '../../../core/services/market_data_service.dart';

/// Advanced Portfolio Analytics Service
/// Calculates institutional-grade metrics like Sharpe Ratio, Sortino Ratio, Beta, Alpha, etc.
class PortfolioAnalyticsService {
  final MarketDataService _marketDataService = MarketDataService();

  /// Calculate Sharpe Ratio (risk-adjusted returns)
  /// Formula: (Portfolio Return - Risk-Free Rate) / Standard Deviation
  /// Higher is better (typically > 1 is good, > 2 is excellent)
  Future<double> calculateSharpeRatio({
    required holdings.PortfolioSummary portfolio,
    double riskFreeRate = 0.10, // 10% annual risk-free rate (Nigerian context)
  }) async {
    try {
      final performanceData = portfolio.performanceData;
      if (performanceData.length < 2) return 0.0;

      // Calculate returns
      final returns = <double>[];
      for (int i = 1; i < performanceData.length; i++) {
        final prevValue = performanceData[i - 1].value;
        final currValue = performanceData[i].value;
        if (prevValue > 0) {
          returns.add((currValue - prevValue) / prevValue);
        }
      }

      if (returns.isEmpty) return 0.0;

      // Calculate mean return (annualized)
      final meanReturn = returns.reduce((a, b) => a + b) / returns.length;
      final annualizedReturn = meanReturn * 252; // Assuming daily data

      // Calculate standard deviation (annualized)
      final variance = returns.map((r) => math.pow(r - meanReturn, 2)).reduce((a, b) => a + b) / returns.length;
      final stdDev = math.sqrt(variance) * math.sqrt(252); // Annualized

      if (stdDev == 0) return 0.0;

      // Sharpe Ratio
      return (annualizedReturn - riskFreeRate) / stdDev;
    } catch (e) {
      return 0.0;
    }
  }

  /// Calculate Sortino Ratio (downside risk-adjusted returns)
  /// Similar to Sharpe but only penalizes downside volatility
  /// Higher is better
  Future<double> calculateSortinoRatio({
    required holdings.PortfolioSummary portfolio,
    double riskFreeRate = 0.10,
  }) async {
    try {
      final performanceData = portfolio.performanceData;
      if (performanceData.length < 2) return 0.0;

      // Calculate returns
      final returns = <double>[];
      for (int i = 1; i < performanceData.length; i++) {
        final prevValue = performanceData[i - 1].value;
        final currValue = performanceData[i].value;
        if (prevValue > 0) {
          returns.add((currValue - prevValue) / prevValue);
        }
      }

      if (returns.isEmpty) return 0.0;

      // Calculate mean return (annualized)
      final meanReturn = returns.reduce((a, b) => a + b) / returns.length;
      final annualizedReturn = meanReturn * 252;

      // Calculate downside deviation (only negative returns)
      final downsideReturns = returns.where((r) => r < 0).toList();
      if (downsideReturns.isEmpty) return double.infinity; // No downside risk

      final downsideVariance = downsideReturns.map((r) => math.pow(r, 2)).reduce((a, b) => a + b) / returns.length;
      final downsideStdDev = math.sqrt(downsideVariance) * math.sqrt(252);

      if (downsideStdDev == 0) return 0.0;

      // Sortino Ratio
      return (annualizedReturn - riskFreeRate) / downsideStdDev;
    } catch (e) {
      return 0.0;
    }
  }

  /// Calculate Maximum Drawdown
  /// Largest peak-to-trough decline
  /// Lower (less negative) is better
  double calculateMaxDrawdown(holdings.PortfolioSummary portfolio) {
    try {
      final performanceData = portfolio.performanceData;
      if (performanceData.isEmpty) return 0.0;

      double peak = performanceData[0].value;
      double maxDrawdown = 0.0;

      for (final point in performanceData) {
        if (point.value > peak) {
          peak = point.value;
        }
        final drawdown = (point.value - peak) / peak;
        if (drawdown < maxDrawdown) {
          maxDrawdown = drawdown;
        }
      }

      return maxDrawdown * 100; // Return as percentage
    } catch (e) {
      return 0.0;
    }
  }

  /// Calculate Beta (market correlation)
  /// Measures portfolio sensitivity to market movements
  /// Beta < 1: Less volatile than market, Beta > 1: More volatile
  Future<double> calculateBeta({
    required holdings.PortfolioSummary portfolio,
    String benchmarkSymbol = 'SPY', // S&P 500 as default benchmark
  }) async {
    try {
      // This is a simplified calculation
      // In production, you'd compare portfolio returns to benchmark returns
      // For now, we'll use a heuristic based on portfolio composition
      
      // Conservative portfolios typically have lower beta
      // Aggressive portfolios have higher beta
      final totalValue = portfolio.totalValue;
      if (totalValue == 0) return 1.0;

      // Weighted average of asset betas (simplified)
      double weightedBeta = 0.0;
      for (final holding in portfolio.holdings) {
        // Simplified: assume stocks have beta ~1.0, bonds ~0.3, etc.
        double assetBeta = 1.0; // Default for stocks
        if (holding.symbol.contains('BOND') || holding.symbol.contains('TREASURY')) {
          assetBeta = 0.3;
        } else if (holding.symbol.contains('CRYPTO')) {
          assetBeta = 1.5;
        }
        
        final weight = holding.totalValue / totalValue;
        weightedBeta += assetBeta * weight;
      }

      return weightedBeta;
    } catch (e) {
      return 1.0; // Default to market beta
    }
  }

  /// Calculate Alpha (outperformance vs benchmark)
  /// Positive alpha = outperformance, Negative = underperformance
  Future<double> calculateAlpha({
    required holdings.PortfolioSummary portfolio,
    double benchmarkReturn = 0.12, // 12% annual benchmark return
    double riskFreeRate = 0.10,
  }) async {
    try {
      final performanceData = portfolio.performanceData;
      if (performanceData.length < 2) return 0.0;

      // Calculate portfolio return
      final initialValue = performanceData.first.value;
      final finalValue = performanceData.last.value;
      if (initialValue == 0) return 0.0;

      final totalReturn = (finalValue - initialValue) / initialValue;
      
      // Annualize (assuming data spans ~1 year, adjust as needed)
      final days = performanceData.length;
      final annualizedReturn = math.pow(1 + totalReturn, 365 / days) - 1;

      // Calculate beta
      final beta = await calculateBeta(portfolio: portfolio);

      // Alpha = Portfolio Return - (Risk-Free Rate + Beta * (Benchmark Return - Risk-Free Rate))
      final expectedReturn = riskFreeRate + beta * (benchmarkReturn - riskFreeRate);
      final alpha = annualizedReturn - expectedReturn;

      return alpha * 100; // Return as percentage
    } catch (e) {
      return 0.0;
    }
  }

  /// Calculate Value at Risk (VaR)
  /// Maximum expected loss at a given confidence level
  /// Returns negative value (loss)
  Future<double> calculateVaR({
    required holdings.PortfolioSummary portfolio,
    double confidenceLevel = 0.95, // 95% confidence
  }) async {
    try {
      final performanceData = portfolio.performanceData;
      if (performanceData.length < 2) return 0.0;

      // Calculate returns
      final returns = <double>[];
      for (int i = 1; i < performanceData.length; i++) {
        final prevValue = performanceData[i - 1].value;
        final currValue = performanceData[i].value;
        if (prevValue > 0) {
          returns.add((currValue - prevValue) / prevValue);
        }
      }

      if (returns.isEmpty) return 0.0;

      // Sort returns
      returns.sort();

      // Find percentile
      final index = ((1 - confidenceLevel) * returns.length).floor();
      final varReturn = index < returns.length ? returns[index] : returns.first;

      // VaR as percentage of portfolio value
      return varReturn * 100;
    } catch (e) {
      return 0.0;
    }
  }

  /// Get comprehensive analytics summary
  Future<PortfolioAnalytics> getAnalytics(holdings.PortfolioSummary portfolio) async {
    final sharpe = await calculateSharpeRatio(portfolio: portfolio);
    final sortino = await calculateSortinoRatio(portfolio: portfolio);
    final maxDrawdown = calculateMaxDrawdown(portfolio);
    final beta = await calculateBeta(portfolio: portfolio);
    final alpha = await calculateAlpha(portfolio: portfolio);
    final var95 = await calculateVaR(portfolio: portfolio, confidenceLevel: 0.95);

    return PortfolioAnalytics(
      sharpeRatio: sharpe,
      sortinoRatio: sortino,
      maxDrawdown: maxDrawdown,
      beta: beta,
      alpha: alpha,
      var95: var95,
    );
  }
}

/// Portfolio Analytics Data Model
class PortfolioAnalytics {
  final double sharpeRatio;
  final double sortinoRatio;
  final double maxDrawdown;
  final double beta;
  final double alpha;
  final double var95; // Value at Risk at 95% confidence

  PortfolioAnalytics({
    required this.sharpeRatio,
    required this.sortinoRatio,
    required this.maxDrawdown,
    required this.beta,
    required this.alpha,
    required this.var95,
  });
}

