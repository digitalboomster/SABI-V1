import 'package:flutter/foundation.dart';
import '../models/debt_item.dart';
import '../services/debt_storage_service.dart';
import '../../savings/services/savings_wallet_service.dart';
import '../../portfolio/services/virtual_wallet_service.dart';
import '../../../core/di/service_locator.dart';

/// Debt vs Save Optimizer Service
/// Determines optimal allocation between debt repayment and savings
class DebtSaveOptimizerService {
  final DebtStorageService _debtStorage = DebtStorageService();
  final SavingsWalletService _savingsWallet;
  final VirtualWalletService _walletService;
  
  DebtSaveOptimizerService({
    SavingsWalletService? savingsWallet,
    VirtualWalletService? walletService,
  })  : _savingsWallet = savingsWallet ?? ServiceLocator().savingsWalletService,
        _walletService = walletService ?? VirtualWalletService();

  /// Calculate optimal allocation strategy
  Future<OptimizationResult> optimize({
    required double availableFunds,
  }) async {
    try {
      final debts = await _debtStorage.getDebts();
      final savings = await _savingsWallet.getTotalSavings();
      final wallet = await _walletService.getOrCreateWallet();

      if (debts.isEmpty) {
        return OptimizationResult(
          strategy: OptimizationStrategy.saveOnly,
          recommendedDebtPayment: 0.0,
          recommendedSavings: availableFunds,
          reasoning: 'No debts to pay. Focus on building savings.',
        );
      }

      // Calculate average debt interest rate
      final avgDebtInterest = debts.fold<double>(0.0, (sum, d) => sum + d.interestRate) / debts.length;
      
      // Estimate savings yield (mock - would come from savings products)
      final savingsYield = 5.0; // 5% annual yield
      final riskPremium = 3.0; // 3% risk premium

      // Decision logic
      OptimizationStrategy strategy;
      double recommendedDebtPayment = 0.0;
      double recommendedSavings = 0.0;
      String reasoning;

      if (avgDebtInterest > savingsYield + riskPremium) {
        // High interest debt - prioritize debt
        strategy = OptimizationStrategy.debtFirst;
        recommendedDebtPayment = availableFunds * 0.7;
        recommendedSavings = availableFunds * 0.3;
        reasoning = 'Your debt interest (${avgDebtInterest.toStringAsFixed(1)}%) exceeds savings yield. Prioritize debt repayment.';
      } else if (wallet.availableCash < 50000) {
        // Low liquidity - build emergency fund first
        strategy = OptimizationStrategy.emergencyFirst;
        recommendedDebtPayment = availableFunds * 0.3;
        recommendedSavings = availableFunds * 0.7;
        reasoning = 'Low liquidity detected. Build emergency fund first, then focus on debt.';
      } else {
        // Balanced approach
        strategy = OptimizationStrategy.balanced;
        recommendedDebtPayment = availableFunds * 0.5;
        recommendedSavings = availableFunds * 0.5;
        reasoning = 'Balanced approach: pay down debt while building savings.';
      }

      return OptimizationResult(
        strategy: strategy,
        recommendedDebtPayment: recommendedDebtPayment,
        recommendedSavings: recommendedSavings,
        reasoning: reasoning,
        debtInterestRate: avgDebtInterest,
        savingsYield: savingsYield,
      );
    } catch (e) {
      debugPrint('⚠️ Failed to optimize: $e');
      return OptimizationResult(
        strategy: OptimizationStrategy.balanced,
        recommendedDebtPayment: availableFunds * 0.5,
        recommendedSavings: availableFunds * 0.5,
        reasoning: 'Unable to calculate optimization',
      );
    }
  }
}

/// Optimization Result
class OptimizationResult {
  final OptimizationStrategy strategy;
  final double recommendedDebtPayment;
  final double recommendedSavings;
  final String reasoning;
  final double? debtInterestRate;
  final double? savingsYield;

  OptimizationResult({
    required this.strategy,
    required this.recommendedDebtPayment,
    required this.recommendedSavings,
    required this.reasoning,
    this.debtInterestRate,
    this.savingsYield,
  });
}

/// Optimization Strategy
enum OptimizationStrategy {
  debtFirst,
  saveOnly,
  emergencyFirst,
  balanced,
}
