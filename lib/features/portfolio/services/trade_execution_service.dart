import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../../core/services/market_data_service.dart';
import '../models/transaction.dart' as transaction_models;
import '../models/virtual_wallet.dart';
import '../services/virtual_wallet_service.dart';
import '../services/simulator_portfolio_service.dart';
import '../services/trading_service.dart';
import '../repositories/firestore_portfolio_repository.dart';

/// Trade Execution Service
/// Handles market orders with T+1 settlement for Investopedia-style simulator
class TradeExecutionService {
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;
  final MarketDataService _marketData = MarketDataService();
  final VirtualWalletService _walletService = VirtualWalletService();
  final SimulatorPortfolioService _simulatorService = SimulatorPortfolioService();
  final TradingService _tradingService = TradingService();

  FirebaseFirestore get _firebaseFirestore {
    _firestore ??= FirebaseFirestore.instance;
    return _firestore!;
  }

  FirebaseAuth get _firebaseAuth {
    _auth ??= FirebaseAuth.instance;
    return _auth!;
  }

  String get _userId => _firebaseAuth.currentUser?.uid ?? '';

  CollectionReference get _transactionsCollection {
    if (_userId.isEmpty) {
      throw Exception('User must be authenticated to trade');
    }
    return _firebaseFirestore
        .collection('users')
        .doc(_userId)
        .collection('transactions');
  }

  CollectionReference get _pendingSettlementsCollection {
    if (_userId.isEmpty) {
      throw Exception('User must be authenticated');
    }
    return _firebaseFirestore
        .collection('users')
        .doc(_userId)
        .collection('pending_settlements');
  }

  /// Execute market order (instant execution at current NAV)
  /// For simulator: executes immediately but settlement is T+1
  Future<transaction_models.TradeResult> executeMarketOrder({
    required String symbol,
    required int shares,
    required transaction_models.TransactionType type,
  }) async {
    try {
      if (shares <= 0) {
        return transaction_models.TradeResult.failure(
          'Number of shares must be greater than 0',
        );
      }

      // Get current market price
      final quote = await _marketData.getQuote(symbol);
      final price = quote.currentPrice;
      final totalValue = price * shares;

      if (type == transaction_models.TransactionType.buy) {
        return await _executeBuy(symbol, shares, price, totalValue, quote.name);
      } else {
        return await _executeSell(symbol, shares, price, totalValue, quote.name);
      }
    } catch (e) {
      debugPrint('Error executing market order: $e');
      return transaction_models.TradeResult.failure(
        'Failed to execute order: ${e.toString()}',
      );
    }
  }

  /// Execute buy order
  Future<transaction_models.TradeResult> _executeBuy(
    String symbol,
    int shares,
    double price,
    double totalValue,
    String name,
  ) async {
    // Check available cash
    final wallet = await _walletService.getOrCreateWallet();
    if (wallet.availableCash < totalValue) {
      return transaction_models.TradeResult.failure(
        'Insufficient funds. Required: ₦${totalValue.toStringAsFixed(2)}, '
        'Available: ₦${wallet.availableCash.toStringAsFixed(2)}',
      );
    }

    // Reserve cash immediately (T+0)
    await _walletService.withdrawCash(totalValue);

    // Create transaction with pending settlement status
    final transaction = transaction_models.Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: _userId,
      type: transaction_models.TransactionType.buy,
      symbol: symbol,
      name: name,
      shares: shares,
      price: price,
      totalValue: totalValue,
      timestamp: DateTime.now(),
      status: transaction_models.TransactionStatus.processing,
    );

    // Save transaction
    await _transactionsCollection.doc(transaction.id).set(transaction.toFirestore());

    // Schedule settlement for T+1 (next business day)
    final settlementDate = _getNextBusinessDay(DateTime.now());
    await _pendingSettlementsCollection.doc(transaction.id).set({
      'transactionId': transaction.id,
      'symbol': symbol,
      'shares': shares,
      'price': price,
      'settlementDate': Timestamp.fromDate(settlementDate),
      'type': 'buy',
    });

    // Process settlement immediately for simulator (or wait for T+1 in production)
    await _settleTrade(transaction.id, symbol, shares, price, transaction_models.TransactionType.buy);

    // Get updated portfolio value
    final portfolioValue = await _simulatorService.getPortfolioValue();
    final newCash = await _simulatorService.getAvailableCash();

    return transaction_models.TradeResult.success(
      transaction: transaction.copyWith(
        status: transaction_models.TransactionStatus.completed,
      ),
      newCashBalance: newCash,
      newPortfolioValue: portfolioValue,
    );
  }

  /// Execute sell order
  Future<transaction_models.TradeResult> _executeSell(
    String symbol,
    int shares,
    double price,
    double totalValue,
    String name,
  ) async {
    // Check if user owns the shares
    final positions = await _simulatorService.getPositions();
    final position = positions.firstWhere(
      (p) => p.symbol == symbol,
      orElse: () => throw Exception('You do not own any shares of $symbol'),
    );

    if (position.shares < shares) {
      return transaction_models.TradeResult.failure(
        'Insufficient shares. You own ${position.shares} shares, '
        'but trying to sell $shares.',
      );
    }

    // Create transaction with pending settlement status
    final transaction = transaction_models.Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: _userId,
      type: transaction_models.TransactionType.sell,
      symbol: symbol,
      name: name,
      shares: shares,
      price: price,
      totalValue: totalValue,
      timestamp: DateTime.now(),
      status: transaction_models.TransactionStatus.processing,
    );

    // Save transaction
    await _transactionsCollection.doc(transaction.id).set(transaction.toFirestore());

    // Schedule settlement for T+1
    final settlementDate = _getNextBusinessDay(DateTime.now());
    await _pendingSettlementsCollection.doc(transaction.id).set({
      'transactionId': transaction.id,
      'symbol': symbol,
      'shares': shares,
      'price': price,
      'settlementDate': Timestamp.fromDate(settlementDate),
      'type': 'sell',
    });

    // Process settlement immediately for simulator
    await _settleTrade(transaction.id, symbol, shares, price, transaction_models.TransactionType.sell);

    // Get updated portfolio value
    final portfolioValue = await _simulatorService.getPortfolioValue();
    final newCash = await _simulatorService.getAvailableCash();

    return transaction_models.TradeResult.success(
      transaction: transaction.copyWith(
        status: transaction_models.TransactionStatus.completed,
      ),
      newCashBalance: newCash,
      newPortfolioValue: portfolioValue,
    );
  }

  /// Settle trade (update positions after T+1)
  Future<void> _settleTrade(
    String transactionId,
    String symbol,
    int shares,
    double price,
    transaction_models.TransactionType type,
  ) async {
    // For simulator, we use the existing TradingService which updates portfolio immediately
    // In production, this would be called on settlement date
    
    if (type == transaction_models.TransactionType.buy) {
      await _tradingService.buyStock(symbol, shares);
    } else {
      await _tradingService.sellStock(symbol, shares);
    }

    // Update transaction status
    await _transactionsCollection.doc(transactionId).update({
      'status': transaction_models.TransactionStatus.completed.toString().split('.').last,
    });

    // Remove from pending settlements
    await _pendingSettlementsCollection.doc(transactionId).delete();

    // Update daily NAVs
    await _simulatorService.updateDailyNAVs();
  }

  /// Get next business day (T+1 settlement)
  DateTime _getNextBusinessDay(DateTime date) {
    DateTime nextDay = date.add(const Duration(days: 1));
    // Skip weekends (simple implementation - in production, account for holidays)
    while (nextDay.weekday == DateTime.saturday || nextDay.weekday == DateTime.sunday) {
      nextDay = nextDay.add(const Duration(days: 1));
    }
    return nextDay;
  }

  /// Get trade history
  Future<List<transaction_models.Transaction>> getTradeHistory({
    int? limit,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return await _tradingService.getTransactionHistory(
      limit: limit,
      startDate: startDate,
      endDate: endDate,
    );
  }

  /// Get pending settlements
  Future<List<Map<String, dynamic>>> getPendingSettlements() async {
    try {
      final snapshot = await _pendingSettlementsCollection.get();
      return snapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data() as Map<String, dynamic>,
      }).toList();
    } catch (e) {
      debugPrint('Error getting pending settlements: $e');
      return [];
    }
  }

  /// Process all pending settlements (called daily or manually)
  Future<void> processPendingSettlements() async {
    try {
      final now = DateTime.now();
      final pending = await _pendingSettlementsCollection
          .where('settlementDate', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .get();

      for (final doc in pending.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final transactionId = data['transactionId'] as String;
        final symbol = data['symbol'] as String;
        final shares = data['shares'] as int;
        final price = (data['price'] as num).toDouble();
        final type = data['type'] == 'buy'
            ? transaction_models.TransactionType.buy
            : transaction_models.TransactionType.sell;

        await _settleTrade(transactionId, symbol, shares, price, type);
      }
    } catch (e) {
      debugPrint('Error processing pending settlements: $e');
      rethrow;
    }
  }
}

