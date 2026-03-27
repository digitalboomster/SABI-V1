import 'package:flutter/foundation.dart';
import '../../services/savings_wallet_service.dart';
import '../../models/savings_product.dart';

/// Mudarabah Save Service - Ethical, Profit-Sharing Savings
/// Shariah-compliant profit-sharing savings
class MudarabahService {
  final SavingsWalletService _walletService;

  MudarabahService(this._walletService);

  /// Get or create Mudarabah account
  Future<MudarabahProduct> getOrCreateAccount() async {
    final products = await _walletService.getProductsByType(
      SavingsProductType.mudarabah,
    );

    if (products.isNotEmpty) {
      return products.first as MudarabahProduct;
    }

    final account = MudarabahProduct(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '',
      balance: 0.0,
      createdAt: DateTime.now(),
    );

    await _walletService.createProduct(account);
    return account;
  }

  /// Calculate monthly profit (Shariah-compliant)
  /// Mock calculation - in production, this would use actual Shariah-compliant investment returns
  Future<double> calculateMonthlyProfit(MudarabahProduct account) async {
    // Mock: 8% annual return, distributed monthly
    final annualRate = 0.08;
    return account.balance * (annualRate / 12);
  }

  /// Distribute profit pro-rata
  Future<void> distributeProfit() async {
    final account = await getOrCreateAccount();
    final profit = await calculateMonthlyProfit(account);
    
    // Add profit to balance
    await _walletService.depositToProduct(
      account.id,
      profit,
      intent: 'Monthly profit distribution',
    );
  }

  /// Get expected vs actual profit
  Future<Map<String, double>> getProfitComparison() async {
    final account = await getOrCreateAccount();
    final expected = await calculateMonthlyProfit(account);
    
    // Get actual profit from transactions
    final transactions = await _walletService.getProductTransactions(account.id);
    final actual = transactions
        .where((t) => t['type'] == 'interest' || 
                     ((t['intent'] as String?)?.contains('profit') ?? false))
        .fold<double>(0.0, (sum, t) => sum + (t['amount'] as num).toDouble());

    return {
      'expected': expected,
      'actual': actual,
      'variance': actual - expected,
    };
  }
}

