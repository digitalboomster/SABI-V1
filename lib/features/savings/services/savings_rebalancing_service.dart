import 'package:flutter/foundation.dart';
import '../../portfolio/services/auto_rebalancing_service.dart';
import '../services/savings_wallet_service.dart';
import '../models/savings_product.dart';
import '../../portfolio/services/virtual_wallet_service.dart';

/// Savings Rebalancing Service
/// AI identifies optimal yield/liquidity balance between savings and investments
class SavingsRebalancingService {
  final SavingsWalletService _savingsWallet;
  final VirtualWalletService _investmentWallet;
  final AutoRebalancingService _rebalancingService;

  SavingsRebalancingService(
    this._savingsWallet,
    this._investmentWallet,
    this._rebalancingService,
  );

  /// Generate rebalancing suggestions
  Future<List<RebalancingSuggestion>> generateSuggestions() async {
    final suggestions = <RebalancingSuggestion>[];

    // Get all savings products
    final savingsProducts = await _savingsWallet.getAllProducts();
    final totalSavings = await _savingsWallet.getTotalSavings();
    
    // Get investment portfolio value
    final investmentWallet = await _investmentWallet.getOrCreateWallet();
    final totalInvestments = investmentWallet.totalValue;

    // Check FlexiSave → Vaults opportunity
    final flexiSave = savingsProducts
        .where((p) => p.type == SavingsProductType.flexisave)
        .firstOrNull;
    
    if (flexiSave != null && flexiSave.balance > 50000) {
      // Suggest moving excess to vaults for higher yield
      final excessAmount = flexiSave.balance - 50000; // Keep ₦50k liquid
      if (excessAmount > 10000) {
        suggestions.add(RebalancingSuggestion(
          type: RebalancingType.savingsToVault,
          fromProduct: flexiSave.id,
          toProduct: null, // New vault
          amount: excessAmount,
          rationale: 'Move excess FlexiSave to Vault for higher yield (8-12% vs 3%)',
          expectedBenefit: excessAmount * 0.05, // 5% additional yield
        ));
      }
    }

    // Check gold/USD selling opportunity during low cash
    final goldNest = savingsProducts
        .where((p) => p.type == SavingsProductType.goldnest)
        .firstOrNull;
    
    final savvydollar = savingsProducts
        .where((p) => p.type == SavingsProductType.savvydollar)
        .firstOrNull;

    if (flexiSave != null && flexiSave.balance < 10000) {
      // Low cash - suggest selling gold/USD
      if (goldNest != null && goldNest.balance > 0) {
        suggestions.add(RebalancingSuggestion(
          type: RebalancingType.goldToCash,
          fromProduct: goldNest.id,
          toProduct: flexiSave.id,
          amount: goldNest.balance * 0.3, // Sell 30% of gold
          rationale: 'Low cash balance - consider selling some gold for liquidity',
          expectedBenefit: 0.0,
        ));
      }

      if (savvydollar != null && savvydollar.balance > 0) {
        suggestions.add(RebalancingSuggestion(
          type: RebalancingType.usdToCash,
          fromProduct: savvydollar.id,
          toProduct: flexiSave.id,
          amount: savvydollar.balance * 0.3, // Sell 30% of USD
          rationale: 'Low cash balance - consider converting USD to NGN for liquidity',
          expectedBenefit: 0.0,
        ));
      }
    }

    // Check savings → investments opportunity
    if (totalSavings > totalInvestments * 2) {
      // Too much in savings relative to investments
      final excessSavings = totalSavings - (totalInvestments * 1.5);
      if (excessSavings > 100000) {
        suggestions.add(RebalancingSuggestion(
          type: RebalancingType.savingsToInvestments,
          fromProduct: flexiSave?.id,
          toProduct: null,
          amount: excessSavings,
          rationale: 'Consider moving excess savings to investments for higher returns',
          expectedBenefit: excessSavings * 0.03, // 3% additional return estimate
        ));
      }
    }

    return suggestions;
  }

  /// Execute rebalancing (requires user approval)
  Future<void> executeRebalancing(RebalancingSuggestion suggestion) async {
    switch (suggestion.type) {
      case RebalancingType.savingsToVault:
        // Create vault and transfer
        // Implementation in vault service
        break;
      case RebalancingType.goldToCash:
      case RebalancingType.usdToCash:
        // Convert and transfer to FlexiSave
        await _savingsWallet.transferBetweenProducts(
          suggestion.fromProduct!,
          suggestion.toProduct!,
          suggestion.amount,
        );
        break;
      case RebalancingType.savingsToInvestments:
        // Transfer to investment wallet
        final flexiAccount = await _savingsWallet.getProduct(suggestion.fromProduct!);
        if (flexiAccount != null) {
          await _savingsWallet.withdrawFromProduct(
            suggestion.fromProduct!,
            suggestion.amount,
            intent: 'Rebalance to investments',
          );
          await _investmentWallet.addCash(suggestion.amount);
        }
        break;
    }
  }
}

class RebalancingSuggestion {
  final RebalancingType type;
  final String? fromProduct;
  final String? toProduct;
  final double amount;
  final String rationale;
  final double expectedBenefit;

  RebalancingSuggestion({
    required this.type,
    this.fromProduct,
    this.toProduct,
    required this.amount,
    required this.rationale,
    required this.expectedBenefit,
  });
}

enum RebalancingType {
  savingsToVault,
  goldToCash,
  usdToCash,
  savingsToInvestments,
}

