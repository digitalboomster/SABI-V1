import '../../../core/interfaces/portfolio_repository.dart';
import '../../../core/services/market_data_service.dart';
import '../models/portfolio_allocation.dart';
import '../models/portfolio_holding.dart' as holdings;
import '../services/portfolio_service.dart';
import '../../risk_profiling/models/risk_question.dart';
import 'dart:math' as math;

/// Portfolio Repository Implementation
/// Wraps PortfolioStateService and PortfolioService to implement IPortfolioRepository
class PortfolioRepositoryImpl implements IPortfolioRepository {
  holdings.PortfolioSummary? _currentPortfolio;
  DateTime? _portfolioCreatedAt;
  final PortfolioService _portfolioService = PortfolioService();
  final MarketDataService _marketData = MarketDataService();

  @override
  holdings.PortfolioSummary? getCurrentPortfolio() {
    return _currentPortfolio;
  }

  @override
  bool hasPortfolio() {
    return _currentPortfolio != null;
  }

  @override
  Future<holdings.PortfolioSummary> createPortfolioFromRecommendation({
    required PortfolioRecommendation recommendation,
    required double initialInvestment,
  }) async {
    // Collect all symbols that need prices
    final symbols = <String>[];
    for (final allocation in recommendation.allocations) {
      if (allocation.holdings == null) continue;
      for (final holding in allocation.holdings!) {
        symbols.add(holding.symbol);
      }
    }

    // Fetch real market prices for all symbols
    final quotes = await _marketData.getQuotes(symbols);

    // Create portfolio with real prices
    final holdingsList = <holdings.PortfolioHolding>[];
    double totalValue = 0;

    for (final allocation in recommendation.allocations) {
      if (allocation.holdings == null) continue;

      for (final holding in allocation.holdings!) {
        final value = (initialInvestment * holding.allocation / 100);
        
        // Get real price from fetched quotes
        final quote = quotes.firstWhere(
          (q) => q.symbol == holding.symbol,
          orElse: () => throw MarketDataException('Quote not found for ${holding.symbol}'),
        );
        
        final price = quote.currentPrice;
        final shares = (value / price).round();
        // Purchase price is the same as current price for new portfolio
        final purchasePrice = price;
        final currentValue = shares * price;
        final totalCost = shares * purchasePrice;
        final gainLoss = currentValue - totalCost;
        final gainLossPercent = (gainLoss / totalCost) * 100;

        holdingsList.add(
          holdings.PortfolioHolding(
            symbol: holding.symbol,
            name: quote.name.isNotEmpty ? quote.name : holding.name,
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

    // Recalculate allocations based on actual values
    final finalHoldings = holdingsList.map((h) {
      final allocation = totalValue > 0 ? (h.totalValue / totalValue) * 100 : 0.0;
      return h.copyWith(allocation: allocation);
    }).toList();

    // Generate performance data from price history
    final performanceData = await _generatePerformanceDataFromHistory(finalHoldings, totalValue);

    final portfolio = holdings.PortfolioSummary(
      totalValue: totalValue,
      totalCost: initialInvestment,
      totalGainLoss: totalValue - initialInvestment,
      totalGainLossPercent: ((totalValue - initialInvestment) / initialInvestment) * 100,
      holdings: finalHoldings,
      performanceData: performanceData,
      lastUpdated: DateTime.now(),
    );

    _currentPortfolio = portfolio;
    _portfolioCreatedAt = DateTime.now();

    return portfolio;
  }

  /// Generate performance data from actual price history
  Future<List<holdings.PerformanceDataPoint>> _generatePerformanceDataFromHistory(
    List<holdings.PortfolioHolding> portfolioHoldings,
    double currentValue,
  ) async {
    try {
      if (portfolioHoldings.isEmpty) {
        return _generatePerformanceData(currentValue);
      }

      // Use the first holding's price history as a proxy for portfolio performance
      final primarySymbol = portfolioHoldings.first.symbol;
      final history = await _marketData.getPriceHistory(
        primarySymbol,
        const Duration(days: 30),
      );

      if (history.isEmpty) {
        return _generatePerformanceData(currentValue);
      }

      // Calculate portfolio value over time based on price history
      final performanceData = <holdings.PerformanceDataPoint>[];
      final baseValue = currentValue;
      final firstPrice = history.first.price;
      final lastPrice = history.last.price;
      final priceMultiplier = currentValue / (lastPrice * portfolioHoldings.first.shares);

      for (final point in history) {
        final value = (point.price * portfolioHoldings.first.shares) * priceMultiplier;
        final change = value - (performanceData.isEmpty ? baseValue : performanceData.last.value);

        performanceData.add(
          holdings.PerformanceDataPoint(
            date: point.date,
            value: value,
            change: change,
          ),
        );
      }

      return performanceData;
    } catch (e) {
      // Return empty list if history can't be fetched (no mock data)
      return [];
    }
  }

  @override
  Future<PortfolioRecommendation> generateRecommendation(RiskProfile riskProfile) async {
    return await _portfolioService.generateRecommendation(riskProfile);
  }

  @override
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

  @override
  void clearPortfolio() {
    _currentPortfolio = null;
    _portfolioCreatedAt = null;
  }

  /// Generate performance data points for chart (fallback when history unavailable)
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
}

