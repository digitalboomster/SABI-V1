import '../models/portfolio_allocation.dart';
import '../models/portfolio_holding.dart' as holdings;
import 'dart:math' as math;
import 'package:intl/intl.dart';

/// Portfolio State Service - Stores user's portfolio derived from their risk profile
/// This is the single source of truth for the user's actual portfolio holdings
/// In a real app, this would be stored in Firebase/Firestore
class PortfolioStateService {
  static final PortfolioStateService _instance = PortfolioStateService._internal();
  factory PortfolioStateService() => _instance;
  PortfolioStateService._internal();

  holdings.PortfolioSummary? _currentPortfolio;
  DateTime? _portfolioCreatedAt;

  /// Create actual portfolio from recommendation (derived from user's risk profile)
  /// This converts the allocation percentages into actual holdings with prices, shares, values
  holdings.PortfolioSummary createPortfolioFromRecommendation({
    required PortfolioRecommendation recommendation,
    required double initialInvestment, // User's initial investment amount
  }) {
    final holdingsList = <holdings.PortfolioHolding>[];
    double totalValue = 0;

    // Convert each allocation into actual holdings
    for (final allocation in recommendation.allocations) {
      if (allocation.holdings == null) continue;

      for (final holding in allocation.holdings!) {
        // Calculate actual value based on allocation percentage
        final value = (initialInvestment * holding.allocation / 100);
        
        // Get realistic price for Nigerian market (mock prices that vary based on asset type)
        final price = _getMockPrice(holding.symbol, holding.type);
        
        // Calculate shares/units
        final shares = (value / price).round();
        
        // Purchase price (slightly different from current to show gains/losses)
        final purchasePrice = price * (0.95 + math.Random(holding.symbol.hashCode).nextDouble() * 0.1);
        
        final currentValue = shares * price;
        final totalCost = shares * purchasePrice;
        final gainLoss = currentValue - totalCost;
        final gainLossPercent = (gainLoss / totalCost) * 100;

        holdingsList.add(
          holdings.PortfolioHolding(
            symbol: holding.symbol,
            name: holding.name,
            type: holding.type,
            shares: shares,
            currentPrice: price,
            purchasePrice: purchasePrice,
            totalValue: currentValue,
            totalCost: totalCost,
            gainLoss: gainLoss,
            gainLossPercent: gainLossPercent,
            allocation: holding.allocation,
          ),
        );

        totalValue += currentValue;
      }
    }

    // Generate performance data based on portfolio value
    final performanceData = _generatePerformanceData(totalValue);

    final portfolio = holdings.PortfolioSummary(
      totalValue: totalValue,
      totalCost: initialInvestment,
      totalGainLoss: totalValue - initialInvestment,
      totalGainLossPercent: ((totalValue - initialInvestment) / initialInvestment) * 100,
      holdings: holdingsList,
      performanceData: performanceData,
      lastUpdated: DateTime.now(),
    );

    _currentPortfolio = portfolio;
    _portfolioCreatedAt = DateTime.now();

    return portfolio;
  }

  /// Get current portfolio (derived from user inputs)
  holdings.PortfolioSummary? getCurrentPortfolio() {
    return _currentPortfolio;
  }

  /// Check if user has a portfolio
  bool hasPortfolio() {
    return _currentPortfolio != null;
  }

  /// Clear portfolio (for testing/reset)
  void clearPortfolio() {
    _currentPortfolio = null;
    _portfolioCreatedAt = null;
  }

  /// Get realistic mock prices for Nigerian market instruments
  double _getMockPrice(String symbol, String type) {
    final prices = {
      // Equities
      'DANGCEM': 350.50,
      'GTCO': 42.80,
      'MTNN': 195.25,
      'AIRTELAFRI': 1450.00,
      'NESTLE': 875.50,
      'BUACEMENT': 125.00,
      'SEPLAT': 2800.00,
      'ZENITHBANK': 38.50,
      'UBA': 22.75,
      'ACCESS': 18.90,
      // Bonds
      'FGN 2027': 98.50, // Face value 100, current price
      'FGN 2030': 97.25,
      'GTCO Bond': 102.00,
      'ACCESS Bond': 101.50,
      // Cash & Alternatives
      'MMF': 1.00, // Money Market Fund - always 1 Naira per unit
      'REIT': 125.00,
      'COMMODITIES': 50.00,
      'PE': 1000.00,
      'T-Bills': 98.00,
    };

    return prices[symbol] ?? 100.0;
  }

  /// Generate performance data points for chart (30 days of historical data)
  List<holdings.PerformanceDataPoint> _generatePerformanceData(double currentValue) {
    final now = DateTime.now();
    final data = <holdings.PerformanceDataPoint>[];
    final random = math.Random(42); // Fixed seed for consistent data

    // Generate 30 days of data with realistic variation
    double value = currentValue * 0.95; // Start 5% lower
    for (int i = 30; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      // Random walk with slight upward trend
      final change = (random.nextDouble() - 0.45) * currentValue * 0.02; // Max 2% daily change
      value = (value + change).clamp(currentValue * 0.90, currentValue * 1.10);

      data.add(
        holdings.PerformanceDataPoint(
          date: date,
          value: value,
          change: change,
        ),
      );
    }

    return data;
  }

  /// Get performance for specific timeframe
  List<holdings.PerformanceDataPoint> getPerformanceForTimeframe(
    List<holdings.PerformanceDataPoint> data,
    String timeframe,
  ) {
    final now = DateTime.now();
    Duration days;

    switch (timeframe) {
      case '1W':
        days = const Duration(days: 7);
        break;
      case '1M':
        days = const Duration(days: 30);
        break;
      case '3M':
        days = const Duration(days: 90);
        break;
      case '6M':
        days = const Duration(days: 180);
        break;
      case '1Y':
        days = const Duration(days: 365);
        break;
      default:
        days = const Duration(days: 30);
    }

    final cutoff = now.subtract(days);
    return data.where((point) => point.date.isAfter(cutoff)).toList();
  }
}

