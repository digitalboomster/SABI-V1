import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/savings_product.dart';
import '../services/savings_wallet_service.dart';
import '../products/flexisave/flexisave_service.dart';
import '../products/savvydollar/savvydollar_service.dart';
import '../products/goldnest/goldnest_service.dart';
import '../products/mudarabah/mudarabah_service.dart';
import '../../../core/di/service_locator.dart';

/// FX/Gold Router Service
/// Intelligently routes idle cash to USD/Gold/Ethical savings for inflation protection
class FXGoldRouterService {
  final SavingsWalletService _savingsWallet;
  final FlexiSaveService _flexiSave;
  final SavvyDollarService _savvyDollar;
  final GoldNestService _goldNest;
  final MudarabahService _mudarabah;

  FXGoldRouterService({
    SavingsWalletService? savingsWallet,
    FlexiSaveService? flexiSave,
    SavvyDollarService? savvyDollar,
    GoldNestService? goldNest,
    MudarabahService? mudarabah,
  })  : _savingsWallet = savingsWallet ?? ServiceLocator().savingsWalletService,
        _flexiSave = flexiSave ?? FlexiSaveService(ServiceLocator().savingsWalletService),
        _savvyDollar = savvyDollar ?? SavvyDollarService(ServiceLocator().savingsWalletService),
        _goldNest = goldNest ?? GoldNestService(ServiceLocator().savingsWalletService),
        _mudarabah = mudarabah ?? MudarabahService(ServiceLocator().savingsWalletService);

  /// Analyze idle cash and generate routing recommendations
  Future<FXGoldRoutingRecommendation> analyzeAndRecommend({
    bool shariahPreference = false,
  }) async {
    try {
      // Get FlexiSave balance (primary liquid savings)
      final flexiAccount = await _flexiSave.getOrCreateAccount();
      final idleCash = flexiAccount.balance;

      // Check if cash has been idle for >30 days (simplified check)
      final isIdle = await _checkIdleCash(flexiAccount.id);

      // Calculate inflation risk exposure
      final ngnExposure = idleCash;
      final inflationRisk = _calculateInflationRisk(ngnExposure);

      // Generate recommendations
      final recommendations = <RoutingOption>[];

      // USD recommendation (currency hedging)
      if (idleCash > 100000 && !shariahPreference) {
        recommendations.add(RoutingOption(
          productType: SavingsProductType.savvydollar,
          productName: 'SavvyDollar',
          recommendedAmount: idleCash * 0.30, // 30% to USD
          rationale: 'Protect against Naira devaluation and inflation',
          expectedBenefit: 'Currency diversification',
          priority: RoutingPriority.medium,
        ));
      }

      // Gold recommendation (inflation hedge)
      if (idleCash > 200000) {
        recommendations.add(RoutingOption(
          productType: SavingsProductType.goldnest,
          productName: 'GoldNest',
          recommendedAmount: idleCash * 0.20, // 20% to Gold
          rationale: 'Gold historically preserves value during inflation',
          expectedBenefit: 'Inflation protection',
          priority: RoutingPriority.high,
        ));
      }

      // Mudarabah recommendation (Shariah-compliant)
      if (shariahPreference && idleCash > 50000) {
        recommendations.add(RoutingOption(
          productType: SavingsProductType.mudarabah,
          productName: 'Mudarabah Save',
          recommendedAmount: idleCash * 0.40, // 40% to Mudarabah
          rationale: 'Shariah-compliant profit-sharing savings',
          expectedBenefit: 'Ethical savings with profit potential',
          priority: RoutingPriority.high,
        ));
      }

      return FXGoldRoutingRecommendation(
        currentNGNExposure: ngnExposure,
        inflationRisk: inflationRisk,
        isIdleCash: isIdle,
        recommendations: recommendations,
        totalRecommended: recommendations.fold<double>(
          0.0,
          (sum, r) => sum + r.recommendedAmount,
        ),
      );
    } catch (e) {
      debugPrint('Error analyzing FX/Gold routing: $e');
      return FXGoldRoutingRecommendation(
        currentNGNExposure: 0.0,
        inflationRisk: 0.0,
        isIdleCash: false,
        recommendations: [],
        totalRecommended: 0.0,
      );
    }
  }

  /// Check if cash has been idle (simplified - would check transaction history in production)
  Future<bool> _checkIdleCash(String flexiSaveId) async {
    try {
      final transactions = await _savingsWallet.getProductTransactions(
        flexiSaveId,
        limit: 10,
      );
      
      if (transactions.isEmpty) return true;
      
      // Check if last transaction was >30 days ago
      final lastTransaction = transactions.first;
      final timestamp = lastTransaction['timestamp'] as Timestamp?;
      if (timestamp == null) return true;
      
      final daysSinceLastTransaction = DateTime.now()
          .difference(timestamp.toDate())
          .inDays;
      
      return daysSinceLastTransaction > 30;
    } catch (e) {
      return false;
    }
  }

  /// Calculate inflation risk exposure
  double _calculateInflationRisk(double ngnExposure) {
    // Simplified: assume 15% annual inflation risk
    // In production, would use real inflation data
    const annualInflationRate = 0.15;
    return ngnExposure * annualInflationRate;
  }

  /// Execute routing to recommended product
  Future<void> executeRouting(RoutingOption option) async {
    try {
      final flexiAccount = await _flexiSave.getOrCreateAccount();
      
      if (flexiAccount.balance < option.recommendedAmount) {
        throw Exception('Insufficient balance in FlexiSave');
      }

      SavingsProduct targetProduct;
      
      switch (option.productType) {
        case SavingsProductType.savvydollar:
          targetProduct = await _savvyDollar.getOrCreateAccount();
          break;
        case SavingsProductType.goldnest:
          targetProduct = await _goldNest.getOrCreateAccount();
          break;
        case SavingsProductType.mudarabah:
          targetProduct = await _mudarabah.getOrCreateAccount();
          break;
        default:
          throw Exception('Unsupported product type for routing');
      }

      // Transfer funds
      await _savingsWallet.transferBetweenProducts(
        flexiAccount.id,
        targetProduct.id,
        option.recommendedAmount,
      );

      debugPrint(
        'Routed ₦${option.recommendedAmount.toStringAsFixed(0)} to ${option.productName}',
      );
    } catch (e) {
      debugPrint('Error executing routing: $e');
      rethrow;
    }
  }
}

/// FX/Gold Routing Recommendation
class FXGoldRoutingRecommendation {
  final double currentNGNExposure;
  final double inflationRisk;
  final bool isIdleCash;
  final List<RoutingOption> recommendations;
  final double totalRecommended;

  FXGoldRoutingRecommendation({
    required this.currentNGNExposure,
    required this.inflationRisk,
    required this.isIdleCash,
    required this.recommendations,
    required this.totalRecommended,
  });
}

/// Routing Option
class RoutingOption {
  final SavingsProductType productType;
  final String productName;
  final double recommendedAmount;
  final String rationale;
  final String expectedBenefit;
  final RoutingPriority priority;

  RoutingOption({
    required this.productType,
    required this.productName,
    required this.recommendedAmount,
    required this.rationale,
    required this.expectedBenefit,
    required this.priority,
  });
}

enum RoutingPriority {
  low,
  medium,
  high,
}
