import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../../core/services/market_data_service.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/interfaces/portfolio_repository.dart';
import '../models/portfolio_holding.dart';
import '../models/virtual_wallet.dart';
import '../services/virtual_wallet_service.dart';
import '../repositories/firestore_portfolio_repository.dart';
import 'portfolio_service.dart';

/// Simulator Portfolio Service
/// Tracks positions in virtual instruments and calculates P/L
class SimulatorPortfolioService {
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;
  final MarketDataService _marketData = MarketDataService();
  final VirtualWalletService _walletService = VirtualWalletService();
  final IPortfolioRepository _portfolioRepo = ServiceLocator().portfolioRepository;

  FirebaseFirestore get _firebaseFirestore {
    _firestore ??= FirebaseFirestore.instance;
    return _firestore!;
  }

  FirebaseAuth get _firebaseAuth {
    _auth ??= FirebaseAuth.instance;
    return _auth!;
  }

  String get _userId => _firebaseAuth.currentUser?.uid ?? '';

  /// Get current portfolio (works with both Firestore and Mock repositories)
  Future<PortfolioSummary?> _getCurrentPortfolio() async {
    if (_portfolioRepo is FirestorePortfolioRepository) {
      return await (_portfolioRepo as FirestorePortfolioRepository).getCurrentPortfolioAsync();
    } else {
      return _portfolioRepo.getCurrentPortfolio();
    }
  }

  /// Get current positions
  Future<List<PortfolioHolding>> getPositions() async {
    try {
      final portfolio = await _getCurrentPortfolio();
      return portfolio?.holdings ?? [];
    } catch (e) {
      debugPrint('Error getting positions: $e');
      return [];
    }
  }

  /// Calculate unrealized P/L for all positions
  Future<double> calculateUnrealizedPL() async {
    try {
      final positions = await getPositions();
      double totalUnrealized = 0.0;

      for (final position in positions) {
        // Get current market price
        try {
          final quote = await _marketData.getQuote(position.symbol);
          final currentValue = quote.currentPrice * position.shares;
          final unrealized = currentValue - position.totalCost;
          totalUnrealized += unrealized;
        } catch (e) {
          // If market data unavailable, use stored current price
          totalUnrealized += position.gainLoss;
        }
      }

      return totalUnrealized;
    } catch (e) {
      debugPrint('Error calculating unrealized P/L: $e');
      return 0.0;
    }
  }

  /// Calculate realized P/L from completed trades
  Future<double> calculateRealizedPL() async {
    try {
      final portfolio = await _getCurrentPortfolio();
      if (portfolio == null) return 0.0;

      // Realized P/L is the difference between:
      // - Total proceeds from sales (we'd track this in a separate collection)
      // - Cost basis of sold positions
      
      // For now, we'll estimate based on transaction history
      // In a full implementation, we'd track each sale's cost basis
      
      // Simplified: if totalGainLoss > unrealized, the difference is realized
      final unrealized = await calculateUnrealizedPL();
      final totalGainLoss = portfolio.totalGainLoss;
      
      // Estimate realized as total - unrealized
      return (totalGainLoss - unrealized).clamp(0.0, double.infinity);
    } catch (e) {
      debugPrint('Error calculating realized P/L: $e');
      return 0.0;
    }
  }

  /// Update portfolio positions with latest NAVs (daily update)
  Future<void> updateDailyNAVs() async {
    try {
      final portfolio = await _getCurrentPortfolio();
      if (portfolio == null) return;

      final updatedHoldings = <PortfolioHolding>[];
      double totalValue = 0.0;

      for (final holding in portfolio.holdings) {
        try {
          // Get latest price
          final quote = await _marketData.getQuote(holding.symbol);
          final currentPrice = quote.currentPrice;
          final currentValue = currentPrice * holding.shares;
          final gainLoss = currentValue - holding.totalCost;
          final gainLossPercent = holding.totalCost > 0 
              ? (gainLoss / holding.totalCost) * 100 
              : 0.0;

          updatedHoldings.add(
            holding.copyWith(
              currentPrice: currentPrice,
              totalValue: currentValue,
              gainLoss: gainLoss,
              gainLossPercent: gainLossPercent,
            ),
          );

          totalValue += currentValue;
        } catch (e) {
          // Keep existing holding if market data unavailable
          updatedHoldings.add(holding);
          totalValue += holding.totalValue;
          debugPrint('Error updating NAV for ${holding.symbol}: $e');
        }
      }

      // Recalculate allocations
      final updatedHoldingsWithAllocation = updatedHoldings.map((h) {
        final allocation = totalValue > 0 ? (h.totalValue / totalValue) * 100 : 0.0;
        return h.copyWith(allocation: allocation);
      }).toList();

      // Update portfolio
      final totalCost = updatedHoldings.fold<double>(
        0.0,
        (sum, h) => sum + h.totalCost,
      );
      final totalGainLoss = totalValue - totalCost;
      final totalGainLossPercent = totalCost > 0 
          ? (totalGainLoss / totalCost) * 100 
          : 0.0;

      // Get wallet to calculate invested amount
      final wallet = await _walletService.getOrCreateWallet();
      final investedAmount = totalValue;

      // Update wallet with invested amount
      await _walletService.updateInvestedAmount(investedAmount);

      // Create performance data point
      final performanceData = List<PerformanceDataPoint>.from(portfolio.performanceData);
      final now = DateTime.now();
      
      // Only add if last point is from a different day
      if (performanceData.isEmpty || 
          !_isSameDay(performanceData.last.date, now)) {
        performanceData.add(
          PerformanceDataPoint(
            date: now,
            value: wallet.totalValue,
            change: totalGainLoss,
          ),
        );
      } else {
        // Update today's point
        performanceData[performanceData.length - 1] = PerformanceDataPoint(
          date: now,
          value: wallet.totalValue,
          change: totalGainLoss,
        );
      }

      final updatedPortfolio = portfolio.copyWith(
        holdings: updatedHoldingsWithAllocation,
        totalValue: totalValue,
        totalGainLoss: totalGainLoss,
        totalGainLossPercent: totalGainLossPercent,
        performanceData: performanceData,
        lastUpdated: now,
      );

      // Update portfolio (only works with Firestore repository)
      if (_portfolioRepo is FirestorePortfolioRepository) {
        await (_portfolioRepo as FirestorePortfolioRepository).updatePortfolio(updatedPortfolio);
      } else {
        debugPrint('SimulatorPortfolioService: Mock repository - skipping update');
      }
    } catch (e) {
      debugPrint('Error updating daily NAVs: $e');
      rethrow;
    }
  }

  /// Get portfolio value (cash + invested positions)
  Future<double> getPortfolioValue() async {
    try {
      final wallet = await _walletService.getOrCreateWallet();
      return wallet.totalValue;
    } catch (e) {
      debugPrint('Error getting portfolio value: $e');
      return 0.0;
    }
  }

  /// Get available cash
  Future<double> getAvailableCash() async {
    try {
      final wallet = await _walletService.getOrCreateWallet();
      return wallet.availableCash;
    } catch (e) {
      debugPrint('Error getting available cash: $e');
      return 0.0;
    }
  }

  /// Check if same day
  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Stream of portfolio value updates
  Stream<double> watchPortfolioValue() async* {
    final walletStream = _walletService.watchWallet();
    await for (final wallet in walletStream) {
      if (wallet != null) {
        yield wallet.totalValue;
      } else {
        yield 0.0;
      }
    }
  }
}

