import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/config/app_config.dart';
import '../../../core/services/market_data_service.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/interfaces/portfolio_repository.dart';
import '../models/portfolio_holding.dart' as holdings;
import '../repositories/firestore_portfolio_repository.dart';

/// Portfolio Update Service
/// Periodically refreshes portfolio prices and updates Firestore
class PortfolioUpdateService {
  final MarketDataService _marketData = MarketDataService();
  final IPortfolioRepository _portfolioRepo = ServiceLocator().portfolioRepository;
  
  Timer? _updateTimer;
  bool _isUpdating = false;

  /// Start periodic price updates
  void startPeriodicUpdates() {
    if (_updateTimer != null) {
      return; // Already running
    }

    // Update immediately
    _updatePortfolioPrices();

    // Then update every 5 minutes
    _updateTimer = Timer.periodic(
      AppConfig.priceUpdateInterval,
      (_) => _updatePortfolioPrices(),
    );

    debugPrint('PortfolioUpdateService: Started periodic updates');
  }

  /// Stop periodic price updates
  void stopPeriodicUpdates() {
    _updateTimer?.cancel();
    _updateTimer = null;
    debugPrint('PortfolioUpdateService: Stopped periodic updates');
  }

  /// Manually trigger a price update
  Future<void> updateNow() async {
    await _updatePortfolioPrices();
  }

  /// Update portfolio prices with real market data
  Future<void> _updatePortfolioPrices() async {
    if (_isUpdating) {
      debugPrint('PortfolioUpdateService: Update already in progress, skipping');
      return;
    }

    _isUpdating = true;

    try {
      // Use async method if available (Firestore), otherwise use sync method (Mock)
      holdings.PortfolioSummary? portfolio;
      if (_portfolioRepo is FirestorePortfolioRepository) {
        portfolio = await (_portfolioRepo as FirestorePortfolioRepository).getCurrentPortfolioAsync();
      } else {
        portfolio = _portfolioRepo.getCurrentPortfolio();
      }
      
      if (portfolio == null) {
        debugPrint('PortfolioUpdateService: No portfolio found');
        return;
      }

      if (portfolio.holdings.isEmpty) {
        debugPrint('PortfolioUpdateService: Portfolio has no holdings');
        return;
      }

      // Get all symbols
      final symbols = portfolio.holdings.map((h) => h.symbol).toList();
      debugPrint('PortfolioUpdateService: Updating prices for ${symbols.length} holdings');

      // Fetch quotes
      final quotes = await _marketData.getQuotes(symbols);

      // Update holdings with new prices
      final updatedHoldings = <holdings.PortfolioHolding>[];
      double totalValue = 0.0;

      for (final holding in portfolio.holdings) {
        try {
          final quote = quotes.firstWhere(
            (q) => q.symbol == holding.symbol,
            orElse: () {
              debugPrint('PortfolioUpdateService: Quote not found for ${holding.symbol}, keeping current price');
              throw Exception('Quote not found for ${holding.symbol}');
            },
          );

          final currentPrice = quote.currentPrice;
          final totalValueForHolding = holding.shares * currentPrice;
          final gainLoss = totalValueForHolding - holding.totalCost;
          final gainLossPercent = holding.totalCost > 0 
              ? (gainLoss / holding.totalCost) * 100 
              : 0.0;

          updatedHoldings.add(
            holding.copyWith(
              currentPrice: currentPrice,
              totalValue: totalValueForHolding,
              gainLoss: gainLoss,
              gainLossPercent: gainLossPercent,
            ),
          );

          totalValue += totalValueForHolding;
        } catch (e) {
          debugPrint('PortfolioUpdateService: Error updating ${holding.symbol}: $e');
          // Keep existing holding if update fails
          updatedHoldings.add(holding);
          totalValue += holding.totalValue;
        }
      }

      // Recalculate allocations
      final finalHoldings = updatedHoldings.map((h) {
        final allocation = totalValue > 0 ? (h.totalValue / totalValue) * 100 : 0.0;
        return h.copyWith(allocation: allocation);
      }).toList();

      // Recalculate totals
      final totalCost = portfolio.totalCost;
      final totalGainLoss = totalValue - totalCost;
      final totalGainLossPercent = totalCost > 0 
          ? (totalGainLoss / totalCost) * 100 
          : 0.0;

      // Generate updated performance data from price history
      final performanceData = await _generatePerformanceDataFromHistory(
        portfolio,
        totalValue,
      );

      final updatedPortfolio = portfolio.copyWith(
        holdings: finalHoldings,
        totalValue: totalValue,
        totalGainLoss: totalGainLoss,
        totalGainLossPercent: totalGainLossPercent,
        performanceData: performanceData,
        lastUpdated: DateTime.now(),
      );

      // Update portfolio (only works with Firestore repository)
      if (_portfolioRepo is FirestorePortfolioRepository) {
        await (_portfolioRepo as FirestorePortfolioRepository).updatePortfolio(updatedPortfolio);
        debugPrint('PortfolioUpdateService: Successfully updated portfolio prices');
      } else {
        debugPrint('PortfolioUpdateService: Mock repository - skipping update');
      }
    } catch (e) {
      debugPrint('PortfolioUpdateService: Error updating portfolio: $e');
    } finally {
      _isUpdating = false;
    }
  }

  /// Generate performance data from actual price history
  Future<List<holdings.PerformanceDataPoint>> _generatePerformanceDataFromHistory(
    holdings.PortfolioSummary portfolio,
    double currentValue,
  ) async {
    try {
      // Get price history for the primary holding (or first holding)
      if (portfolio.holdings.isEmpty) {
        return portfolio.performanceData;
      }

      final primarySymbol = portfolio.holdings.first.symbol;
      final history = await _marketData.getPriceHistory(
        primarySymbol,
        const Duration(days: 30),
      );

      if (history.isEmpty) {
        return portfolio.performanceData;
      }

      // Calculate portfolio value over time based on price history
      final performanceData = <holdings.PerformanceDataPoint>[];
      final baseValue = portfolio.totalCost;
      final firstPrice = history.first.price;
      final lastPrice = history.last.price;
      final priceMultiplier = currentValue / (lastPrice * portfolio.holdings.first.shares);

      for (final point in history) {
        final value = (point.price * portfolio.holdings.first.shares) * priceMultiplier;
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
      debugPrint('PortfolioUpdateService: Error generating performance data: $e');
      return portfolio.performanceData;
    }
  }

  /// Dispose resources
  void dispose() {
    stopPeriodicUpdates();
  }
}
