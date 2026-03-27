import 'package:flutter/foundation.dart';
import '../../services/savings_wallet_service.dart';
import '../../models/savings_product.dart';

/// Vault Service - Locked Savings
/// Higher yield for locked periods
class VaultService {
  final SavingsWalletService _walletService;

  VaultService(this._walletService);

  /// Create vault with lock duration
  Future<VaultProduct> createVault({
    required double initialDeposit,
    required int lockDurationDays,
  }) async {
    final vault = VaultProduct(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '', // Will be set by service
      balance: initialDeposit,
      lockDurationDays: lockDurationDays,
      createdAt: DateTime.now(),
      maturityDate: DateTime.now().add(Duration(days: lockDurationDays)),
    );

    await _walletService.createProduct(vault);
    return vault;
  }

  /// Lock existing funds in vault
  Future<VaultProduct> lockFunds({
    required double amount,
    required int lockDurationDays,
  }) async {
    final vault = await createVault(
      initialDeposit: amount,
      lockDurationDays: lockDurationDays,
    );
    return vault;
  }

  /// Unlock vault (with penalty if early)
  Future<double> unlockVault(String vaultId, {bool early = false}) async {
    final vault = await _walletService.getProduct(vaultId);
    if (vault is! VaultProduct) {
      throw Exception('Vault not found');
    }

    if (early && vault.status == SavingsProductStatus.locked) {
      // Apply early break penalty
      final penalty = vault.balance * vault.earlyBreakPenalty;
      final withdrawAmount = vault.balance - penalty;
      await _walletService.withdrawFromProduct(vaultId, withdrawAmount);
      return withdrawAmount;
    }

    // Normal unlock at maturity
    await _walletService.withdrawFromProduct(vaultId, vault.balance);
    return vault.balance;
  }

  /// Get all vaults
  Future<List<VaultProduct>> getAllVaults() async {
    final products = await _walletService.getProductsByType(
      SavingsProductType.vault,
    );
    return products.cast<VaultProduct>().toList();
  }

  /// Calculate projected yield
  double calculateProjectedYield(VaultProduct vault) {
    return vault.calculatedInterestRate * vault.balance;
  }

  /// Check if vault can be unlocked
  bool canUnlock(VaultProduct vault) {
    if (vault.maturityDate == null) return true;
    return DateTime.now().isAfter(vault.maturityDate!);
  }
}

