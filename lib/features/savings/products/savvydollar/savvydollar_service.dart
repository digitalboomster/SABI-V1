import 'package:flutter/foundation.dart';
import '../../services/savings_wallet_service.dart';
import '../../models/savings_product.dart';

/// SavvyDollar Service - USD-Denominated Savings
/// FX-hedged USD savings with live rates (mock for now)
class SavvyDollarService {
  final SavingsWalletService _walletService;
  
  // Mock FX rate (will be replaced with real API)
  static const double _mockFXRate = 1500.0; // NGN per USD
  static const double _fxSpread = 0.01; // 1% spread

  SavvyDollarService(this._walletService);

  /// Get or create SavvyDollar account
  Future<SavvyDollarProduct> getOrCreateAccount() async {
    final products = await _walletService.getProductsByType(
      SavingsProductType.savvydollar,
    );

    if (products.isNotEmpty) {
      return products.first as SavvyDollarProduct;
    }

    final account = SavvyDollarProduct(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '',
      balance: 0.0,
      createdAt: DateTime.now(),
    );

    await _walletService.createProduct(account);
    return account;
  }

  /// Convert NGN to USD
  Future<double> convertNGNToUSD(double ngnAmount) async {
    // Apply spread (buy rate is higher)
    final buyRate = _mockFXRate * (1 + _fxSpread);
    return ngnAmount / buyRate;
  }

  /// Convert USD to NGN
  Future<double> convertUSDToNGN(double usdAmount) async {
    // Apply spread (sell rate is lower)
    final sellRate = _mockFXRate * (1 - _fxSpread);
    return usdAmount * sellRate;
  }

  /// Get current FX rate
  double getCurrentFXRate() => _mockFXRate;

  /// Get NGN equivalent of USD balance
  Future<double> getNGNEquivalent() async {
    final account = await getOrCreateAccount();
    return await convertUSDToNGN(account.balance);
  }

  /// Buy USD (deposit NGN, convert to USD)
  Future<void> buyUSD(double ngnAmount) async {
    final account = await getOrCreateAccount();
    final usdAmount = await convertNGNToUSD(ngnAmount);
    await _walletService.depositToProduct(account.id, usdAmount);
  }

  /// Sell USD (convert to NGN, withdraw)
  Future<double> sellUSD(double usdAmount) async {
    final account = await getOrCreateAccount();
    final ngnAmount = await convertUSDToNGN(usdAmount);
    await _walletService.withdrawFromProduct(account.id, usdAmount);
    return ngnAmount;
  }

  /// Get historical FX rates (mock)
  Future<List<Map<String, dynamic>>> getHistoricalRates({int days = 30}) async {
    // Mock historical data
    return List.generate(days, (index) {
      final date = DateTime.now().subtract(Duration(days: days - index));
      final rate = _mockFXRate + (index % 10 - 5) * 10; // Simulated variation
      return {
        'date': date,
        'rate': rate,
      };
    });
  }
}

