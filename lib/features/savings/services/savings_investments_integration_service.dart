import 'package:flutter/foundation.dart';
import '../models/savings_product.dart';
import '../services/savings_wallet_service.dart';
import '../../portfolio/services/portfolio_service.dart';
import '../services/investment_escalator_service.dart';
import '../../../core/di/service_locator.dart';

/// Savings → Investments Integration Service
/// Handles data flow from savings to investment triggers
class SavingsInvestmentsIntegrationService {
  final SavingsWalletService _savingsWallet = ServiceLocator().savingsWalletService;
  final InvestmentEscalatorService _escalatorService = InvestmentEscalatorService(
    savingsWallet: ServiceLocator().savingsWalletService,
  );
  final PortfolioService _portfolioService = PortfolioService();

  /// Check if savings threshold reached and trigger escalation
  Future<void> checkSavingsThresholds() async {
    try {
      final products = await _savingsWallet.getAllProducts();
      final totalSavings = products.fold<double>(
        0.0,
        (sum, p) => sum + p.balance,
      );

      // Check if savings exceed threshold (e.g., ₦500k)
      const threshold = 500000.0;
      if (totalSavings > threshold) {
        // Trigger investment escalation suggestion
        final escalation = await _escalatorService.checkEscalation();
        
        if (escalation != null && escalation.shouldEscalate) {
          debugPrint(
            'SavingsInvestmentsIntegration: Savings threshold exceeded, suggesting investment escalation',
          );
          // In production, would show notification or suggestion
        }
      }
    } catch (e) {
      debugPrint('Error checking savings thresholds: $e');
    }
  }

  /// Trigger investment contribution when SmartSave auto-saves
  Future<void> onSmartSaveTriggered(double savedAmount) async {
    try {
      // When SmartSave auto-saves, suggest contributing to investments
      debugPrint(
        'SavingsInvestmentsIntegration: SmartSave saved ₦${savedAmount.toStringAsFixed(0)}, suggesting investment contribution',
      );
      
      // In production, would create investment contribution suggestion
    } catch (e) {
      debugPrint('Error handling SmartSave trigger: $e');
    }
  }

  /// Update portfolio diversification when FX/Gold routing occurs
  Future<void> onFXGoldRouting(double routedAmount, SavingsProductType productType) async {
    try {
      debugPrint(
        'SavingsInvestmentsIntegration: ₦${routedAmount.toStringAsFixed(0)} routed to ${productType.name}',
      );
      
      // FX/Gold routing affects portfolio diversification
      // In production, would update portfolio allocation recommendations
    } catch (e) {
      debugPrint('Error handling FX/Gold routing: $e');
    }
  }
}
