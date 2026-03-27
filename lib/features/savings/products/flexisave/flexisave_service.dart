import 'package:flutter/foundation.dart';
import '../../services/savings_wallet_service.dart';
import '../../models/savings_product.dart';

/// FlexiSave Service - Instant Access Wallet
/// Primary savings wallet with no lock
class FlexiSaveService {
  final SavingsWalletService _walletService;

  FlexiSaveService(this._walletService);

  /// Get or create FlexiSave account
  Future<FlexiSaveProduct> getOrCreateAccount() async {
    final products = await _walletService.getProductsByType(
      SavingsProductType.flexisave,
    );

    if (products.isNotEmpty) {
      return products.first as FlexiSaveProduct;
    }

    // Create new FlexiSave account
    final newAccount = FlexiSaveProduct(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '', // Will be set by service
      balance: 0.0,
      createdAt: DateTime.now(),
    );

    await _walletService.createProduct(newAccount);
    return newAccount;
  }

  /// Deposit to FlexiSave
  Future<void> deposit(double amount, {String? intent, String? emotionalTag}) async {
    final account = await getOrCreateAccount();
    await _walletService.depositToProduct(
      account.id,
      amount,
      intent: intent,
      emotionalTag: emotionalTag,
    );
  }

  /// Withdraw from FlexiSave
  Future<void> withdraw(double amount, {String? intent}) async {
    final account = await getOrCreateAccount();
    await _walletService.withdrawFromProduct(account.id, amount, intent: intent);
  }

  /// Get current balance
  Future<double> getBalance() async {
    final account = await getOrCreateAccount();
    return account.balance;
  }

  /// Transfer to another product
  Future<void> transferTo(String toProductId, double amount) async {
    final account = await getOrCreateAccount();
    await _walletService.transferBetweenProducts(account.id, toProductId, amount);
  }
}

