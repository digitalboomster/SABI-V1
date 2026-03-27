import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../models/portfolio_holding.dart' show PortfolioSummary, PerformanceDataPoint;

/// Advanced Analytics Service
/// Calculates institutional-grade portfolio metrics (Sharpe, Sortino, Beta, Alpha, VaR)
class AdvancedAnalyticsService {
  static const double _riskFreeRate = 0.10; // 10% annual risk-free rate (Nigerian context)

  /// Calculate comprehensive portfolio analytics
  PortfolioAnalytics calculateAnalytics({
    required PortfolioSummary portfolio,
    required List<PerformanceDataPoint> performanceHistory,
    double? benchmarkReturn,
    double? benchmarkVolatility,
  }) {
    try {
      // Calculate returns from performance history
      final returns = _extractReturns(performanceHistory);
      
      if (returns.isEmpty) {
        throw Exception('Insufficient performance history for analytics');
      }

      // Calculate basic metrics
      final meanReturn = _calculateMeanReturn(returns);
      final volatility = _calculateVolatility(returns);
      final annualizedReturn = _annualizeReturn(meanReturn, returns.length);
      final annualizedVolatility = _annualizeVolatility(volatility, returns.length);

      // Calculate advanced metrics
      final sharpeRatio = _calculateSharpeRatio(
        annualizedReturn: annualizedReturn,
        annualizedVolatility: annualizedVolatility,
      );
      
      final sortinoRatio = _calculateSortinoRatio(
        annualizedReturn: annualizedReturn,
        returns: returns,
      );

      // Beta and Alpha (if benchmark provided)
      double? beta;
      double? alpha;
      if (benchmarkReturn != null && benchmarkVolatility != null) {
        beta = _calculateBeta(
          portfolioReturns: returns,
          benchmarkVolatility: benchmarkVolatility,
        );
        if (beta != null) {
          alpha = _calculateAlpha(
            portfolioReturn: annualizedReturn,
            benchmarkReturn: benchmarkReturn,
            beta: beta,
          );
        }
      }

      // Value at Risk (VaR)
      final var95 = _calculateVaR(returns, confidence: 0.95);
      final var99 = _calculateVaR(returns, confidence: 0.99);

      // Maximum Drawdown
      final maxDrawdown = _calculateMaxDrawdown(performanceHistory);

      // Additional metrics
      final winRate = _calculateWinRate(returns);
      final avgWin = _calculateAvgWin(returns);
      final avgLoss = _calculateAvgLoss(returns);

      return PortfolioAnalytics(
        sharpeRatio: sharpeRatio,
        sortinoRatio: sortinoRatio,
        beta: beta,
        alpha: alpha,
        var95: var95,
        var99: var99,
        maxDrawdown: maxDrawdown,
        annualizedReturn: annualizedReturn,
        annualizedVolatility: annualizedVolatility,
        winRate: winRate,
        avgWin: avgWin,
        avgLoss: avgLoss,
        calculatedAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('⚠️ Analytics calculation failed: $e');
      rethrow;
    }
  }

  /// Extract returns from performance history
  List<double> _extractReturns(List<PerformanceDataPoint> history) {
    if (history.length < 2) return [];

    final returns = <double>[];
    for (int i = 1; i < history.length; i++) {
      final previousValue = history[i - 1].value;
      final currentValue = history[i].value;
      
      if (previousValue > 0) {
        final returnPercent = ((currentValue - previousValue) / previousValue) * 100;
        returns.add(returnPercent);
      }
    }

    return returns;
  }

  /// Calculate mean return
  double _calculateMeanReturn(List<double> returns) {
    if (returns.isEmpty) return 0.0;
    return returns.reduce((a, b) => a + b) / returns.length;
  }

  /// Calculate volatility (standard deviation)
  double _calculateVolatility(List<double> returns) {
    if (returns.length < 2) return 0.0;
    
    final mean = _calculateMeanReturn(returns);
    final variance = returns
        .map((r) => math.pow(r - mean, 2))
        .reduce((a, b) => a + b) / returns.length;
    
    return math.sqrt(variance);
  }

  /// Annualize return
  double _annualizeReturn(double meanReturn, int periods) {
    // Assuming daily data (252 trading days per year)
    return meanReturn * 252;
  }

  /// Annualize volatility
  double _annualizeVolatility(double volatility, int periods) {
    // Assuming daily data (252 trading days per year)
    return volatility * math.sqrt(252);
  }

  /// Calculate Sharpe Ratio
  /// Sharpe Ratio = (Return - Risk-Free Rate) / Volatility
  double _calculateSharpeRatio({
    required double annualizedReturn,
    required double annualizedVolatility,
  }) {
    if (annualizedVolatility == 0) return 0.0;
    
    final excessReturn = annualizedReturn - (_riskFreeRate * 100); // Convert to percentage
    return excessReturn / annualizedVolatility;
  }

  /// Calculate Sortino Ratio
  /// Sortino Ratio = (Return - Risk-Free Rate) / Downside Deviation
  double _calculateSortinoRatio({
    required double annualizedReturn,
    required List<double> returns,
  }) {
    // Calculate downside deviation (only negative returns)
    final negativeReturns = returns.where((r) => r < 0).toList();
    
    if (negativeReturns.isEmpty) {
      // If no negative returns, Sortino = Sharpe
      final volatility = _calculateVolatility(returns);
      final annualizedVol = _annualizeVolatility(volatility, returns.length);
      return _calculateSharpeRatio(
        annualizedReturn: annualizedReturn,
        annualizedVolatility: annualizedVol,
      );
    }

    final downsideDeviation = _calculateVolatility(negativeReturns);
    final annualizedDownside = _annualizeVolatility(downsideDeviation, negativeReturns.length);
    
    if (annualizedDownside == 0) return 0.0;
    
    final excessReturn = annualizedReturn - (_riskFreeRate * 100);
    return excessReturn / annualizedDownside;
  }

  /// Calculate Beta
  /// Beta = Covariance(Portfolio, Market) / Variance(Market)
  double _calculateBeta({
    required List<double> portfolioReturns,
    required double benchmarkVolatility,
  }) {
    // Simplified Beta calculation (assumes correlation = 0.7 for Nigerian market)
    // In production, this would use actual benchmark returns
    final portfolioVolatility = _calculateVolatility(portfolioReturns);
    final annualizedPortfolioVol = _annualizeVolatility(portfolioVolatility, portfolioReturns.length);
    
    if (benchmarkVolatility == 0) return 1.0;
    
    // Simplified: Beta ≈ (Portfolio Vol / Market Vol) * Correlation
    final correlation = 0.7; // Estimated correlation for Nigerian market
    return (annualizedPortfolioVol / benchmarkVolatility) * correlation;
  }

  /// Calculate Alpha
  /// Alpha = Portfolio Return - (Risk-Free Rate + Beta * (Market Return - Risk-Free Rate))
  double _calculateAlpha({
    required double portfolioReturn,
    required double benchmarkReturn,
    required double beta,
  }) {
    final expectedReturn = _riskFreeRate * 100 + beta * (benchmarkReturn - _riskFreeRate * 100);
    return portfolioReturn - expectedReturn;
  }

  /// Calculate Value at Risk (VaR)
  /// VaR = Portfolio Value * Z-Score * Volatility
  double _calculateVaR(List<double> returns, {required double confidence}) {
    if (returns.isEmpty) return 0.0;

    // Sort returns
    final sortedReturns = List<double>.from(returns)..sort();
    
    // Find percentile based on confidence level
    final index = ((1 - confidence) * sortedReturns.length).floor();
    final varReturn = sortedReturns[index.clamp(0, sortedReturns.length - 1)];

    // Return as percentage
    return varReturn.abs();
  }

  /// Calculate Maximum Drawdown
  double _calculateMaxDrawdown(List<PerformanceDataPoint> history) {
    if (history.length < 2) return 0.0;

    double maxValue = history[0].value;
    double maxDrawdown = 0.0;

    for (final point in history) {
      if (point.value > maxValue) {
        maxValue = point.value;
      }
      
      final drawdown = ((maxValue - point.value) / maxValue) * 100;
      if (drawdown > maxDrawdown) {
        maxDrawdown = drawdown;
      }
    }

    return maxDrawdown;
  }

  /// Calculate Win Rate (% of positive returns)
  double _calculateWinRate(List<double> returns) {
    if (returns.isEmpty) return 0.0;
    
    final positiveReturns = returns.where((r) => r > 0).length;
    return (positiveReturns / returns.length) * 100;
  }

  /// Calculate Average Win
  double _calculateAvgWin(List<double> returns) {
    final positiveReturns = returns.where((r) => r > 0).toList();
    if (positiveReturns.isEmpty) return 0.0;
    
    return positiveReturns.reduce((a, b) => a + b) / positiveReturns.length;
  }

  /// Calculate Average Loss
  double _calculateAvgLoss(List<double> returns) {
    final negativeReturns = returns.where((r) => r < 0).toList();
    if (negativeReturns.isEmpty) return 0.0;
    
    return negativeReturns.reduce((a, b) => a + b) / negativeReturns.length;
  }
}

/// Portfolio Analytics Model
class PortfolioAnalytics {
  final double sharpeRatio;
  final double sortinoRatio;
  final double? beta;
  final double? alpha;
  final double var95; // Value at Risk at 95% confidence
  final double var99; // Value at Risk at 99% confidence
  final double maxDrawdown; // Maximum drawdown %
  final double annualizedReturn;
  final double annualizedVolatility;
  final double winRate; // Percentage of positive returns
  final double avgWin; // Average positive return
  final double avgLoss; // Average negative return
  final DateTime calculatedAt;

  PortfolioAnalytics({
    required this.sharpeRatio,
    required this.sortinoRatio,
    this.beta,
    this.alpha,
    required this.var95,
    required this.var99,
    required this.maxDrawdown,
    required this.annualizedReturn,
    required this.annualizedVolatility,
    required this.winRate,
    required this.avgWin,
    required this.avgLoss,
    required this.calculatedAt,
  });
}

