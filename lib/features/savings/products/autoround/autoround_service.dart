import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../services/savings_wallet_service.dart';
import '../../models/savings_product.dart';
import '../flexisave/flexisave_service.dart';

/// AutoRound Service - Transaction Rounding
/// Rounds up purchases and saves the difference
class AutoRoundService {
  final SavingsWalletService _walletService;
  final FlexiSaveService _flexiSave;

  AutoRoundService(this._walletService, this._flexiSave);

  /// Get or create AutoRound account
  Future<AutoRoundProduct> getOrCreateAccount() async {
    final products = await _walletService.getProductsByType(
      SavingsProductType.autoround,
    );

    if (products.isNotEmpty) {
      return products.first as AutoRoundProduct;
    }

    final account = AutoRoundProduct(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '',
      balance: 0.0,
      createdAt: DateTime.now(),
    );

    await _walletService.createProduct(account);
    return account;
  }

  /// Calculate round-up amount
  double calculateRoundUp(double transactionAmount, AutoRoundType roundType) {
    switch (roundType) {
      case AutoRoundType.fifty:
        return (50 - (transactionAmount % 50)) % 50;
      case AutoRoundType.hundred:
        return (100 - (transactionAmount % 100)) % 100;
      case AutoRoundType.custom:
        // Will use custom amount from settings
        return 0.0;
    }
  }

  /// Process round-up for transaction
  Future<void> processRoundUp({
    required double transactionAmount,
    required AutoRoundType roundType,
    String? targetProductId, // If null, goes to FlexiSave
  }) async {
    final roundUpAmount = calculateRoundUp(transactionAmount, roundType);
    
    if (roundUpAmount <= 0) return;

    final account = await getOrCreateAccount();
    
    if (targetProductId != null) {
      // Transfer to specific product
      final flexiAccount = await _flexiSave.getOrCreateAccount();
      await _walletService.transferBetweenProducts(
        flexiAccount.id,
        targetProductId,
        roundUpAmount,
      );
    } else {
      // Add to AutoRound balance
      await _walletService.depositToProduct(
        account.id,
        roundUpAmount,
        intent: 'Round-up from transaction',
      );
    }
  }

  /// Get round-up history
  Future<List<Map<String, dynamic>>> getRoundUpHistory({int limit = 30}) async {
    final account = await getOrCreateAccount();
    return await _walletService.getProductTransactions(account.id, limit: limit);
  }

  /// Get weekly/monthly round-up summary
  Future<Map<String, dynamic>> getRoundUpSummary({bool monthly = false}) async {
    final history = await getRoundUpHistory(limit: monthly ? 100 : 30);
    final days = monthly ? 30 : 7;
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    
    final recentTransactions = history.where((t) {
      final timestamp = t['timestamp'] as Timestamp;
      return timestamp.toDate().isAfter(cutoffDate);
    }).toList();

    final total = recentTransactions
        .where((t) => t['type'] == 'deposit')
        .fold<double>(0.0, (sum, t) => sum + (t['amount'] as num).toDouble());

    return {
      'total': total,
      'count': recentTransactions.length,
      'average': total / days,
    };
  }
}

enum AutoRoundType {
  fifty,    // Round to nearest ₦50
  hundred,  // Round to nearest ₦100
  custom,   // Custom amount
}

