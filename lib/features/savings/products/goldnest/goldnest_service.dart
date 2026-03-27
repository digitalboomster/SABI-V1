import 'package:flutter/foundation.dart';
import '../../services/savings_wallet_service.dart';
import '../../models/savings_product.dart';

/// GoldNest Service - Fractional Gold Savings
/// Buy/sell fractional gold (mock prices for now)
class GoldNestService {
  final SavingsWalletService _walletService;
  
  // Mock gold price in NGN per gram (will be replaced with real API)
  static const double _mockGoldPricePerGram = 85000.0; // ₦85,000 per gram
  static const double _minPurchase = 0.001; // Minimum 0.001g

  GoldNestService(this._walletService);

  /// Get or create GoldNest account
  Future<GoldNestProduct> getOrCreateAccount() async {
    final products = await _walletService.getProductsByType(
      SavingsProductType.goldnest,
    );

    if (products.isNotEmpty) {
      return products.first as GoldNestProduct;
    }

    final account = GoldNestProduct(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '',
      balance: 0.0, // Balance in grams
      createdAt: DateTime.now(),
    );

    await _walletService.createProduct(account);
    return account;
  }

  /// Get current gold price per gram
  double getCurrentGoldPrice() => _mockGoldPricePerGram;

  /// Buy gold (convert NGN to grams)
  Future<void> buyGold(double ngnAmount) async {
    if (ngnAmount < _minPurchase * _mockGoldPricePerGram) {
      throw Exception('Minimum purchase is ${_minPurchase * _mockGoldPricePerGram} NGN');
    }

    final account = await getOrCreateAccount();
    final grams = ngnAmount / _mockGoldPricePerGram;
    
    if (grams < _minPurchase) {
      throw Exception('Minimum purchase is $_minPurchase grams');
    }

    await _walletService.depositToProduct(account.id, grams);
  }

  /// Sell gold (convert grams to NGN)
  Future<double> sellGold(double grams) async {
    if (grams < _minPurchase) {
      throw Exception('Minimum sale is $_minPurchase grams');
    }

    final account = await getOrCreateAccount();
    if (account.balance < grams) {
      throw Exception('Insufficient gold balance');
    }

    final ngnAmount = grams * _mockGoldPricePerGram;
    await _walletService.withdrawFromProduct(account.id, grams);
    return ngnAmount;
  }

  /// Get NGN value of gold holdings
  Future<double> getNGNValue() async {
    final account = await getOrCreateAccount();
    return account.balance * _mockGoldPricePerGram;
  }

  /// Get historical gold prices (mock)
  Future<List<Map<String, dynamic>>> getHistoricalPrices({
    String period = '1M', // 1W, 1M, 1Y, Max
  }) async {
    int days;
    switch (period) {
      case '1W':
        days = 7;
        break;
      case '1M':
        days = 30;
        break;
      case '1Y':
        days = 365;
        break;
      default:
        days = 365;
    }

    // Mock historical data with simulated variation
    return List.generate(days, (index) {
      final date = DateTime.now().subtract(Duration(days: days - index));
      final variation = (index % 20 - 10) * 500; // ±₦5,000 variation
      final price = _mockGoldPricePerGram + variation;
      return {
        'date': date,
        'price': price,
      };
    });
  }
}

