import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../../core/interfaces/portfolio_repository.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/services/market_data_service.dart';
import '../models/portfolio_allocation.dart';
import '../models/portfolio_holding.dart' as holdings;
import '../services/portfolio_service.dart';
import '../../risk_profiling/models/risk_question.dart';
import 'dart:math' as math;

/// Firestore Portfolio Repository Implementation
/// Stores and retrieves portfolio data from Firestore
class FirestorePortfolioRepository implements IPortfolioRepository {
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;
  final PortfolioService _portfolioService = PortfolioService();
  final MarketDataService _marketData = MarketDataService();

  FirebaseFirestore get _firebaseFirestore {
    try {
      _firestore ??= FirebaseFirestore.instance;
      return _firestore!;
    } catch (e) {
      throw AppError('Firebase is not initialized. Please restart the app.');
    }
  }

  FirebaseAuth get _firebaseAuth {
    try {
      _auth ??= FirebaseAuth.instance;
      return _auth!;
    } catch (e) {
      throw AppError('Firebase is not initialized. Please restart the app.');
    }
  }

  String get _userId => _firebaseAuth.currentUser?.uid ?? '';

  CollectionReference get _portfoliosCollection {
    if (_userId.isEmpty) {
      throw AppError('User must be authenticated to access portfolio');
    }
    return _firebaseFirestore.collection('users').doc(_userId).collection('portfolios');
  }

  DocumentReference get _currentPortfolioDoc {
    return _portfoliosCollection.doc('current');
  }

  @override
  holdings.PortfolioSummary? getCurrentPortfolio() {
    // This is synchronous, so we can't fetch from Firestore here
    // Use async method instead: getCurrentPortfolioAsync()
    return null;
  }

  /// Async version to fetch from Firestore
  Future<holdings.PortfolioSummary?> getCurrentPortfolioAsync() async {
    try {
      final doc = await _currentPortfolioDoc.get();
      if (!doc.exists) return null;
      return _portfolioFromDocument(doc);
    } catch (e) {
      throw PortfolioException(
        'Failed to fetch portfolio: ${e.toString()}',
        originalError: e,
      );
    }
  }

  /// Stream of portfolio updates
  Stream<holdings.PortfolioSummary?> watchPortfolio() {
    return _currentPortfolioDoc.snapshots().map((doc) {
      if (!doc.exists) return null;
      return _portfolioFromDocument(doc);
    });
  }

  @override
  bool hasPortfolio() {
    // Synchronous check - use async version for Firestore
    return false;
  }

  /// Async version to check if portfolio exists
  Future<bool> hasPortfolioAsync() async {
    try {
      final doc = await _currentPortfolioDoc.get();
      return doc.exists;
    } catch (e) {
      return false;
    }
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

    // Generate basic performance data immediately (don't wait for history)
    // Price history can be fetched later in the background
    final performanceData = _generatePerformanceData(totalValue);

    final portfolio = holdings.PortfolioSummary(
      totalValue: totalValue,
      totalCost: initialInvestment,
      totalGainLoss: totalValue - initialInvestment,
      totalGainLossPercent: ((totalValue - initialInvestment) / initialInvestment) * 100,
      holdings: finalHoldings,
      performanceData: performanceData,
      lastUpdated: DateTime.now(),
    );

    // Save to Firestore (await to ensure it's saved, but don't wait for history)
    await _savePortfolioToFirestore(portfolio);

    // Fetch detailed performance data in background (non-blocking)
    // This will update the portfolio later with real history
    _generatePerformanceDataFromHistory(finalHoldings, totalValue).then((detailedData) async {
      try {
        // Update portfolio with detailed data
        final updatedPortfolio = portfolio.copyWith(performanceData: detailedData);
        await _savePortfolioToFirestore(updatedPortfolio);
      } catch (e) {
        debugPrint('Background portfolio update error: $e');
      }
    }).catchError((e) {
      debugPrint('Background performance data generation error: $e');
    });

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
      debugPrint('Error generating performance data from history: $e');
      return _generatePerformanceData(currentValue);
    }
  }

  /// Save portfolio to Firestore
  Future<void> _savePortfolioToFirestore(holdings.PortfolioSummary portfolio) async {
    try {
      await _currentPortfolioDoc.set(_portfolioToMap(portfolio));
    } catch (e) {
      throw PortfolioException(
        'Failed to save portfolio: ${e.toString()}',
        originalError: e,
      );
    }
  }

  /// Update portfolio in Firestore
  Future<void> updatePortfolio(holdings.PortfolioSummary portfolio) async {
    try {
      await _currentPortfolioDoc.update(_portfolioToMap(portfolio));
    } catch (e) {
      throw PortfolioException(
        'Failed to update portfolio: ${e.toString()}',
        originalError: e,
      );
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
    _currentPortfolioDoc.delete();
  }

  /// Convert Firestore document to PortfolioSummary
  holdings.PortfolioSummary _portfolioFromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final holdingsData = (data['holdings'] as List?)
            ?.map((h) => _holdingFromMap(h as Map<String, dynamic>))
            .toList() ??
        [];
    final performanceData = (data['performanceData'] as List?)
            ?.map((p) => _performancePointFromMap(p as Map<String, dynamic>))
            .toList() ??
        [];

    return holdings.PortfolioSummary(
      totalValue: (data['totalValue'] ?? 0).toDouble(),
      totalCost: (data['totalCost'] ?? 0).toDouble(),
      totalGainLoss: (data['totalGainLoss'] ?? 0).toDouble(),
      totalGainLossPercent: (data['totalGainLossPercent'] ?? 0).toDouble(),
      holdings: holdingsData,
      performanceData: performanceData,
      lastUpdated: (data['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert PortfolioSummary to Firestore map
  Map<String, dynamic> _portfolioToMap(holdings.PortfolioSummary portfolio) {
    return {
      'totalValue': portfolio.totalValue,
      'totalCost': portfolio.totalCost,
      'totalGainLoss': portfolio.totalGainLoss,
      'totalGainLossPercent': portfolio.totalGainLossPercent,
      'holdings': portfolio.holdings.map((h) => _holdingToMap(h)).toList(),
      'performanceData':
          portfolio.performanceData.map((p) => _performancePointToMap(p)).toList(),
      'lastUpdated': Timestamp.fromDate(portfolio.lastUpdated),
      'createdAt': Timestamp.now(),
    };
  }

  holdings.PortfolioHolding _holdingFromMap(Map<String, dynamic> map) {
    return holdings.PortfolioHolding(
      symbol: map['symbol'] ?? '',
      name: map['name'] ?? '',
      type: map['type'] ?? '',
      shares: map['shares'] ?? 0,
      currentPrice: (map['currentPrice'] ?? 0).toDouble(),
      purchasePrice: (map['purchasePrice'] ?? 0).toDouble(),
      totalValue: (map['totalValue'] ?? 0).toDouble(),
      totalCost: (map['totalCost'] ?? 0).toDouble(),
      gainLoss: (map['gainLoss'] ?? 0).toDouble(),
      gainLossPercent: (map['gainLossPercent'] ?? 0).toDouble(),
      allocation: (map['allocation'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> _holdingToMap(holdings.PortfolioHolding holding) {
    return {
      'symbol': holding.symbol,
      'name': holding.name,
      'type': holding.type,
      'shares': holding.shares,
      'currentPrice': holding.currentPrice,
      'purchasePrice': holding.purchasePrice,
      'totalValue': holding.totalValue,
      'totalCost': holding.totalCost,
      'gainLoss': holding.gainLoss,
      'gainLossPercent': holding.gainLossPercent,
      'allocation': holding.allocation,
    };
  }

  holdings.PerformanceDataPoint _performancePointFromMap(Map<String, dynamic> map) {
    return holdings.PerformanceDataPoint(
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      value: (map['value'] ?? 0).toDouble(),
      change: (map['change'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> _performancePointToMap(holdings.PerformanceDataPoint point) {
    return {
      'date': Timestamp.fromDate(point.date),
      'value': point.value,
      'change': point.change,
    };
  }

  /// Generate performance data points for chart
  List<holdings.PerformanceDataPoint> _generatePerformanceData(double currentValue) {
    final now = DateTime.now();
    final data = <holdings.PerformanceDataPoint>[];
    final random = math.Random(42);

    double value = currentValue * 0.95;
    for (int i = 30; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final change = (random.nextDouble() - 0.45) * currentValue * 0.02;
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

