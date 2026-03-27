import 'dart:math' as math;

import '../../../core/interfaces/portfolio_repository.dart';
import '../../../core/services/asset_data_service.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../models/portfolio_allocation.dart';
import '../models/portfolio_holding.dart' as holdings;
import '../services/portfolio_service.dart';

/// In-memory portfolio repository for demos / offline presentations.
/// It bypasses Firebase and market data calls by fabricating consistent positions.
class MockPortfolioRepository implements IPortfolioRepository {
  final PortfolioService _portfolioService = PortfolioService();
  final math.Random _random = math.Random(42);
  final AssetDataService _assetDataService = AssetDataService();

  holdings.PortfolioSummary? _portfolio;

  @override
  holdings.PortfolioSummary? getCurrentPortfolio() => _portfolio;

  @override
  bool hasPortfolio() => _portfolio != null;

  @override
  Future<holdings.PortfolioSummary> createPortfolioFromRecommendation({
    required PortfolioRecommendation recommendation,
    required double initialInvestment,
  }) async {
    final generatedHoldings = <holdings.PortfolioHolding>[];
    double currentValue = 0;

    for (final allocation in recommendation.allocations) {
      final allocationHoldings = allocation.holdings ?? [];
      if (allocationHoldings.isEmpty) continue;

      for (final holding in allocationHoldings) {
        // Use provided allocation if available, otherwise split evenly.
        final targetAllocation = holding.allocation > 0
            ? holding.allocation
            : allocation.percentage / allocationHoldings.length;

        final targetValue = (initialInvestment * targetAllocation) / 100;
        
        // Use AssetDataService for realistic prices
        final basePrice = _assetDataService.getBasePrice(holding.symbol);
        
        // Simulate purchase 6 months ago
        final purchaseDate = DateTime.now().subtract(const Duration(days: 180));
        final priceHistory = _assetDataService.generatePriceHistory(
          symbol: holding.symbol,
          days: 180,
          startDate: purchaseDate,
        );
        
        // Purchase price is the first price in history (6 months ago)
        final purchasePrice = priceHistory.isNotEmpty 
            ? priceHistory.first.price 
            : basePrice;
        
        // Current price is the last price in history (now)
        final currentPrice = priceHistory.isNotEmpty 
            ? priceHistory.last.price 
            : basePrice;
        
        // For bonds and cash, keep price stable
        final metadata = _assetDataService.getAssetMetadata(holding.symbol);
        final isStable = metadata?.type == 'Bond' || metadata?.type == 'Cash';
        final finalCurrentPrice = isStable 
            ? purchasePrice * (1.0 + (_random.nextDouble() * 0.02 - 0.01))
            : currentPrice;
        
        final shares = math.max(1, (targetValue / purchasePrice).round()).toInt();
        final holdingValue = shares * finalCurrentPrice;
        final totalCost = shares * purchasePrice;
        
        // Calculate gain/loss using AssetDataService
        final gainLoss = _assetDataService.calculateGainLoss(
          purchasePrice: purchasePrice,
          currentPrice: finalCurrentPrice,
          shares: shares,
        );
        
        final gainLossPercent = _assetDataService.calculateGainLossPercent(
          purchasePrice: purchasePrice,
          currentPrice: finalCurrentPrice,
        );

        generatedHoldings.add(
          holdings.PortfolioHolding(
            symbol: holding.symbol,
            name: holding.name,
            type: holding.type,
            shares: shares,
            currentPrice: finalCurrentPrice,
            purchasePrice: purchasePrice,
            totalValue: holdingValue,
            totalCost: totalCost,
            gainLoss: gainLoss,
            gainLossPercent: gainLossPercent,
            allocation: targetAllocation,
          ),
        );

        currentValue += holdingValue;
      }
    }

    // Normalize allocations so totals equal 100%.
    final normalizedHoldings = generatedHoldings.map((holding) {
      final allocation =
          currentValue == 0 ? 0.0 : (holding.totalValue / currentValue) * 100;
      return holding.copyWith(allocation: allocation);
    }).toList();

    final portfolio = holdings.PortfolioSummary(
      totalValue: currentValue,
      totalCost: initialInvestment,
      totalGainLoss: currentValue - initialInvestment,
      totalGainLossPercent: initialInvestment == 0
          ? 0
          : ((currentValue - initialInvestment) / initialInvestment) * 100,
      holdings: normalizedHoldings,
      performanceData:
          _generatePerformanceData(currentValue == 0 ? initialInvestment : currentValue),
      lastUpdated: DateTime.now(),
    );

    _portfolio = portfolio;
    return portfolio;
  }

  @override
  Future<PortfolioRecommendation> generateRecommendation(
    RiskProfile riskProfile,
  ) async {
    return _portfolioService.generateRecommendation(riskProfile);
  }

  @override
  List<holdings.PerformanceDataPoint> getPerformanceForTimeframe(
    List<holdings.PerformanceDataPoint> data,
    String timeframe,
  ) {
    final now = DateTime.now();
    Duration duration;

    switch (timeframe) {
      case '1W':
        duration = const Duration(days: 7);
        break;
      case '1M':
        duration = const Duration(days: 30);
        break;
      case '3M':
        duration = const Duration(days: 90);
        break;
      case '6M':
        duration = const Duration(days: 180);
        break;
      case '1Y':
        duration = const Duration(days: 365);
        break;
      default:
        duration = const Duration(days: 30);
    }

    final cutoff = now.subtract(duration);
    return data.where((point) => point.date.isAfter(cutoff)).toList();
  }

  @override
  void clearPortfolio() {
    _portfolio = null;
  }


  List<holdings.PerformanceDataPoint> _generatePerformanceData(
    double baseValue,
  ) {
    final data = <holdings.PerformanceDataPoint>[];
    double current = baseValue;
    
    // Generate 90 days of performance data for better chart quality
    final days = 90;
    final dailyVolatility = 0.02; // 2% daily volatility
    final dailyTrend = 0.0003; // Slight upward trend (~0.03% daily)

    for (int i = 0; i < days; i++) {
      // Use Box-Muller transform for normal distribution
      var u1 = _random.nextDouble();
      final u2 = _random.nextDouble();
      if (u1 == 0) u1 = 0.0001;
      final z = math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
      
      final randomChange = z * dailyVolatility;
      final trendComponent = dailyTrend;
      final change = current * (randomChange + trendComponent);
      
      current = math.max(current + change, baseValue * 0.7); // Floor at 70% of base
      
      data.add(
        holdings.PerformanceDataPoint(
          date: DateTime.now().subtract(Duration(days: days - 1 - i)),
          value: current,
          change: change,
        ),
      );
    }

    return data;
  }
}

