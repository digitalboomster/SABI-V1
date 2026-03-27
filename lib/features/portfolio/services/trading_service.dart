import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../core/config/app_config.dart';
import '../../../core/config/demo_flags.dart';
import '../../../core/services/market_data_service.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/interfaces/portfolio_repository.dart';
import '../services/virtual_wallet_service.dart';
import '../services/local_transaction_store.dart';
import '../models/transaction.dart' as transaction_models;
import '../models/portfolio_holding.dart' as holdings;
import '../repositories/firestore_portfolio_repository.dart';

/// Trading Service
/// Handles buy/sell orders in the paper trading simulator
class TradingService {
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;
  final MarketDataService _marketData = MarketDataService();
  final IPortfolioRepository _portfolioRepo = ServiceLocator().portfolioRepository;
  final VirtualWalletService _walletService = VirtualWalletService();
  final LocalTransactionStore _localTx = LocalTransactionStore();
  final _uuid = const Uuid();

  FirebaseFirestore get _firebaseFirestore {
    try {
      _firestore ??= FirebaseFirestore.instance;
      return _firestore!;
    } catch (e) {
      throw Exception('Firebase is not initialized. Please restart the app.');
    }
  }

  FirebaseAuth get _firebaseAuth {
    try {
      _auth ??= FirebaseAuth.instance;
      return _auth!;
    } catch (e) {
      throw Exception('Firebase is not initialized. Please restart the app.');
    }
  }

  /// Web demo and logged-out native: stable id for local Activity; no Firestore reads.
  String get _effectiveUserId {
    if (kOfflineDemoMvp) return 'web-demo';
    try {
      return _firebaseAuth.currentUser?.uid ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> _tryWriteFirestoreTransaction(
    transaction_models.Transaction transaction,
  ) async {
    if (kOfflineDemoMvp) return;
    final uid = _effectiveUserId;
    if (uid.isEmpty) return;
    try {
      await _firebaseFirestore
          .collection('users')
          .doc(uid)
          .collection('transactions')
          .doc(transaction.id)
          .set(transaction.toFirestore());
    } catch (e) {
      debugPrint('TradingService: Firestore write skipped/failed: $e');
    }
  }

  /// Get current portfolio (works with both Firestore and Mock repositories)
  Future<holdings.PortfolioSummary?> _getCurrentPortfolio() async {
    if (_portfolioRepo is FirestorePortfolioRepository) {
      return await (_portfolioRepo as FirestorePortfolioRepository).getCurrentPortfolioAsync();
    } else {
      return _portfolioRepo.getCurrentPortfolio();
    }
  }

  /// Buy stock
  /// Executes a buy order at current market price
  Future<transaction_models.TradeResult> buyStock(String symbol, int shares) async {
    try {
      // Validate input
      if (shares <= 0) {
        return transaction_models.TradeResult.failure('Number of shares must be greater than 0');
      }

      // Get current market price
      final quote = await _marketData.getQuote(symbol);
      final price = quote.currentPrice;
      final totalCost = price * shares;

      // Get current portfolio
      final portfolio = await _getCurrentPortfolio();
      
      // Wallet is the single source of truth for buying power (Pollinate PRD: invest from wallet).
      final wallet = await _walletService.getOrCreateWallet(
        startingCapital: AppConfig.defaultInitialCashBalance,
      );

      // Validate sufficient funds
      if (wallet.availableCash < totalCost) {
        return transaction_models.TradeResult.failure(
          'Insufficient funds. Required: ₦${totalCost.toStringAsFixed(2)}, Available: ₦${wallet.availableCash.toStringAsFixed(2)}',
        );
      }

      // Reserve cash immediately
      await _walletService.withdrawCash(totalCost);
      final walletAfterWithdraw = await _walletService.getOrCreateWallet(
        startingCapital: AppConfig.defaultInitialCashBalance,
      );

      // Create transaction
      final transaction = transaction_models.Transaction(
        id: _uuid.v4(),
        userId: _effectiveUserId,
        type: transaction_models.TransactionType.buy,
        symbol: symbol,
        name: quote.name,
        shares: shares,
        price: price,
        totalValue: totalCost,
        timestamp: DateTime.now(),
        status: transaction_models.TransactionStatus.completed,
      );

      await _tryWriteFirestoreTransaction(transaction);
      // Always persist locally (offline-first Activity)
      await _localTx.upsert(transaction);

      // Update portfolio
      final newCashBalance = walletAfterWithdraw.availableCash;
      await _updatePortfolioAfterBuy(portfolio, transaction, quote, newCashBalance);

      // Sync invested amount from holdings to wallet so Account totals are consistent.
      final updatedPortfolio = await _getCurrentPortfolio();
      final invested = updatedPortfolio?.holdings.fold<double>(0.0, (sum, h) => sum + h.totalValue) ?? 0.0;
      await _walletService.updateInvestedAmount(invested);
      final walletAfterInvested = await _walletService.getOrCreateWallet(
        startingCapital: AppConfig.defaultInitialCashBalance,
      );

      return transaction_models.TradeResult.success(
        transaction: transaction,
        newCashBalance: walletAfterInvested.availableCash,
        newPortfolioValue: walletAfterInvested.totalValue,
      );
    } catch (e) {
      debugPrint('Error buying stock: $e');
      return transaction_models.TradeResult.failure('Failed to execute buy order: ${e.toString()}');
    }
  }

  /// Sell stock
  /// Executes a sell order at current market price
  Future<transaction_models.TradeResult> sellStock(String symbol, int shares) async {
    try {
      // Validate input
      if (shares <= 0) {
        return transaction_models.TradeResult.failure('Number of shares must be greater than 0');
      }

      // Get current portfolio
      final portfolio = await _getCurrentPortfolio();
      if (portfolio == null) {
        return transaction_models.TradeResult.failure('No portfolio found. Create a portfolio first.');
      }

      // Find holding for this symbol
      final holding = portfolio.holdings.firstWhere(
        (h) => h.symbol == symbol,
        orElse: () => throw Exception('You do not own any shares of $symbol'),
      );

      // Validate sufficient shares
      if (holding.shares < shares) {
        return transaction_models.TradeResult.failure(
          'Insufficient shares. You own ${holding.shares} shares, but trying to sell $shares.',
        );
      }

      // Get current market price
      final quote = await _marketData.getQuote(symbol);
      final price = quote.currentPrice;
      final totalValue = price * shares;

      // Create transaction
      final transaction = transaction_models.Transaction(
        id: _uuid.v4(),
        userId: _effectiveUserId,
        type: transaction_models.TransactionType.sell,
        symbol: symbol,
        name: quote.name,
        shares: shares,
        price: price,
        totalValue: totalValue,
        timestamp: DateTime.now(),
        status: transaction_models.TransactionStatus.completed,
      );

      await _tryWriteFirestoreTransaction(transaction);
      // Always persist locally (offline-first Activity)
      await _localTx.upsert(transaction);

      // Update portfolio
      final walletBeforeSell = await _walletService.getOrCreateWallet(
        startingCapital: AppConfig.defaultInitialCashBalance,
      );
      final newCashBalance = walletBeforeSell.availableCash + totalValue;
      await _updatePortfolioAfterSell(portfolio, transaction, quote, newCashBalance);

      // Credit cash and sync invested amount
      await _walletService.addCash(totalValue);
      final updatedPortfolio = await _getCurrentPortfolio();
      final invested = updatedPortfolio?.holdings.fold<double>(0.0, (sum, h) => sum + h.totalValue) ?? 0.0;
      await _walletService.updateInvestedAmount(invested);
      final walletAfterSell = await _walletService.getOrCreateWallet(
        startingCapital: AppConfig.defaultInitialCashBalance,
      );

      return transaction_models.TradeResult.success(
        transaction: transaction,
        newCashBalance: walletAfterSell.availableCash,
        newPortfolioValue: walletAfterSell.totalValue,
      );
    } catch (e) {
      debugPrint('Error selling stock: $e');
      return transaction_models.TradeResult.failure('Failed to execute sell order: ${e.toString()}');
    }
  }

  /// Get transaction history
  Future<List<transaction_models.Transaction>> getTransactionHistory({
    int? limit,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (kOfflineDemoMvp || _effectiveUserId.isEmpty) {
      var txs = await _localTx.list(limit: limit ?? 500);
      if (startDate != null) {
        txs = txs.where((t) => !t.timestamp.isBefore(startDate)).toList();
      }
      if (endDate != null) {
        txs = txs.where((t) => !t.timestamp.isAfter(endDate)).toList();
      }
      if (limit != null && txs.length > limit) {
        txs = txs.take(limit).toList();
      }
      return txs;
    }
    try {
      Query query = _firebaseFirestore
          .collection('users')
          .doc(_effectiveUserId)
          .collection('transactions')
          .orderBy('timestamp', descending: true);

      if (startDate != null) {
        query = query.where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }

      if (endDate != null) {
        query = query.where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      if (limit != null) {
        query = query.limit(limit);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => transaction_models.Transaction.fromFirestore(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error fetching transaction history: $e');
      return [];
    }
  }

  /// Watch cash balance (stream of updates)
  Stream<double> watchCashBalance() async* {
    // Only works with Firestore repository
    if (_portfolioRepo is! FirestorePortfolioRepository) {
      // For mock repository, just return current balance once
      final portfolio = await _getCurrentPortfolio();
      yield portfolio != null ? _getCashBalance(portfolio) : AppConfig.defaultInitialCashBalance;
      return;
    }
    
    final portfolioStream = (_portfolioRepo as FirestorePortfolioRepository).watchPortfolio();
    await for (final portfolio in portfolioStream) {
      if (portfolio == null) {
        yield AppConfig.defaultInitialCashBalance;
      } else {
        yield _getCashBalance(portfolio);
      }
    }
  }

  /// Get cash balance from portfolio
  /// Cash balance is stored as a negative holding or calculated from totalCost vs totalValue
  double _getCashBalance(holdings.PortfolioSummary portfolio) {
    // Cash balance is the difference between totalCost and totalValue
    // If we've spent less than the portfolio value, we have cash
    // For simplicity, we'll store it as a separate field or calculate it
    // For now, we'll use a simple calculation: initial investment - (totalCost of holdings)
    final totalCostOfHoldings = portfolio.holdings.fold<double>(
      0.0,
      (sum, holding) => sum + holding.totalCost,
    );
    
    // If portfolio has a cashBalance field, use it; otherwise calculate
    // For now, we'll estimate: if totalCost < initial investment, we have cash
    // This is a simplified approach - in production, track cash separately
    final initialInvestment = portfolio.totalCost;
    final cashUsed = totalCostOfHoldings;
    return (initialInvestment - cashUsed).clamp(0.0, double.infinity);
  }

  /// Update portfolio after buy order
  Future<void> _updatePortfolioAfterBuy(
    holdings.PortfolioSummary? portfolio,
    transaction_models.Transaction transaction,
    dynamic quote,
    double newCashBalance,
  ) async {
    if (portfolio == null) {
      // Create new portfolio with this holding
      final holdingsList = [
        holdings.PortfolioHolding(
          symbol: transaction.symbol,
          name: transaction.name,
          type: 'Stock',
          shares: transaction.shares,
          currentPrice: transaction.price,
          purchasePrice: transaction.price,
          totalValue: transaction.totalValue,
          totalCost: transaction.totalValue,
          gainLoss: 0.0,
          gainLossPercent: 0.0,
          allocation: 100.0,
        ),
      ];

      final newPortfolio = holdings.PortfolioSummary(
        holdings: holdingsList,
        performanceData: [],
        totalValue: transaction.totalValue,
        totalCost: transaction.totalValue,
        totalGainLoss: 0.0,
        totalGainLossPercent: 0.0,
        lastUpdated: DateTime.now(),
      );

      // Update portfolio (only works with Firestore repository)
      if (_portfolioRepo is FirestorePortfolioRepository) {
        await (_portfolioRepo as FirestorePortfolioRepository).updatePortfolio(newPortfolio);
      }
      return;
    }

    // Update existing portfolio
    final holdingsList = List<holdings.PortfolioHolding>.from(portfolio.holdings);
    final existingIndex = holdingsList.indexWhere((h) => h.symbol == transaction.symbol);

    if (existingIndex >= 0) {
      // Update existing holding
      final existing = holdingsList[existingIndex];
      final newShares = existing.shares + transaction.shares;
      final newTotalCost = existing.totalCost + transaction.totalValue;
      final newPurchasePrice = newTotalCost / newShares; // Weighted average
      final newTotalValue = newShares * transaction.price;

      holdingsList[existingIndex] = existing.copyWith(
        shares: newShares,
        purchasePrice: newPurchasePrice,
        totalCost: newTotalCost,
        currentPrice: transaction.price,
        totalValue: newTotalValue,
        gainLoss: newTotalValue - newTotalCost,
        gainLossPercent: newTotalCost > 0 ? ((newTotalValue - newTotalCost) / newTotalCost) * 100 : 0.0,
      );
    } else {
      // Add new holding
      holdingsList.add(
        holdings.PortfolioHolding(
          symbol: transaction.symbol,
          name: transaction.name,
          type: 'Stock',
          shares: transaction.shares,
          currentPrice: transaction.price,
          purchasePrice: transaction.price,
          totalValue: transaction.totalValue,
          totalCost: transaction.totalValue,
          gainLoss: 0.0,
          gainLossPercent: 0.0,
          allocation: 0.0, // Will be recalculated
        ),
      );
    }

    // Recalculate totals
    final totalValue = holdingsList.fold<double>(0.0, (sum, h) => sum + h.totalValue);
    final totalCost = holdingsList.fold<double>(0.0, (sum, h) => sum + h.totalCost);
    final totalGainLoss = totalValue - totalCost;
    final totalGainLossPercent = totalCost > 0 ? (totalGainLoss / totalCost) * 100 : 0.0;

    // Recalculate allocations
    final updatedHoldings = holdingsList.map((h) {
      final allocation = totalValue > 0 ? (h.totalValue / totalValue) * 100 : 0.0;
      return h.copyWith(allocation: allocation);
    }).toList();

    final newPortfolio = portfolio.copyWith(
      holdings: updatedHoldings,
      totalValue: totalValue,
      totalCost: totalCost,
      totalGainLoss: totalGainLoss,
      totalGainLossPercent: totalGainLossPercent,
      lastUpdated: DateTime.now(),
    );

    // Update portfolio (only works with Firestore repository)
    if (_portfolioRepo is FirestorePortfolioRepository) {
      await (_portfolioRepo as FirestorePortfolioRepository).updatePortfolio(newPortfolio);
    }
  }

  /// Update portfolio after sell order
  Future<void> _updatePortfolioAfterSell(
    holdings.PortfolioSummary portfolio,
    transaction_models.Transaction transaction,
    dynamic quote,
    double newCashBalance,
  ) async {
    final holdingsList = List<holdings.PortfolioHolding>.from(portfolio.holdings);
    final existingIndex = holdingsList.indexWhere((h) => h.symbol == transaction.symbol);

    if (existingIndex < 0) {
      throw Exception('Holding not found for ${transaction.symbol}');
    }

    final existing = holdingsList[existingIndex];
    final newShares = existing.shares - transaction.shares;

    if (newShares <= 0) {
      // Remove holding completely
      holdingsList.removeAt(existingIndex);
    } else {
      // Update holding (reduce shares, keep purchase price)
      final remainingCost = (existing.totalCost / existing.shares) * newShares;
      final newTotalValue = newShares * transaction.price;

      holdingsList[existingIndex] = existing.copyWith(
        shares: newShares,
        totalCost: remainingCost,
        currentPrice: transaction.price,
        totalValue: newTotalValue,
        gainLoss: newTotalValue - remainingCost,
        gainLossPercent: remainingCost > 0 ? ((newTotalValue - remainingCost) / remainingCost) * 100 : 0.0,
      );
    }

    // Recalculate totals
    final totalValue = holdingsList.fold<double>(0.0, (sum, h) => sum + h.totalValue);
    final totalCost = holdingsList.fold<double>(0.0, (sum, h) => sum + h.totalCost);
    final totalGainLoss = totalValue - totalCost;
    final totalGainLossPercent = totalCost > 0 ? (totalGainLoss / totalCost) * 100 : 0.0;

    // Recalculate allocations
    final updatedHoldings = holdingsList.map((h) {
      final allocation = totalValue > 0 ? (h.totalValue / totalValue) * 100 : 0.0;
      return h.copyWith(allocation: allocation);
    }).toList();

    final newPortfolio = portfolio.copyWith(
      holdings: updatedHoldings,
      totalValue: totalValue,
      totalCost: totalCost,
      totalGainLoss: totalGainLoss,
      totalGainLossPercent: totalGainLossPercent,
      lastUpdated: DateTime.now(),
    );

    // Update portfolio (only works with Firestore repository)
    if (_portfolioRepo is FirestorePortfolioRepository) {
      await (_portfolioRepo as FirestorePortfolioRepository).updatePortfolio(newPortfolio);
    }
  }
}
