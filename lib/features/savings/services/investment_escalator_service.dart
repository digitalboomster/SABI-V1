import 'package:flutter/foundation.dart';
import '../models/savings_product.dart';
import '../services/savings_wallet_service.dart';
import '../../../core/di/service_locator.dart';

/// Investment Escalator Service
/// Checks savings thresholds and nudges users to investments
class InvestmentEscalatorService {
  final SavingsWalletService _savingsWallet;
  
  InvestmentEscalatorService({SavingsWalletService? savingsWallet})
      : _savingsWallet = savingsWallet ?? ServiceLocator().savingsWalletService;

  /// Check if user has reached investment threshold
  Future<EscalationCheck> checkEscalation() async {
    try {
      final products = await _savingsWallet.getAllProducts();
      final totalSavings = await _savingsWallet.getTotalSavings();

      // Define thresholds
      final thresholds = [
        EscalationThreshold(amount: 500000, message: 'You\'ve saved ₦500k! Ready to grow it? Explore investments.'),
        EscalationThreshold(amount: 1000000, message: 'Congratulations! You\'ve saved ₦1M. Consider investing for better returns.'),
        EscalationThreshold(amount: 2000000, message: 'Impressive! ₦2M saved. Diversify with investments to maximize growth.'),
      ];

      // Check if any threshold is met
      for (final threshold in thresholds) {
        if (totalSavings >= threshold.amount) {
          // Check if we've already shown this threshold
          final lastShown = await _getLastShownThreshold();
          if (lastShown != threshold.amount) {
            await _saveLastShownThreshold(threshold.amount);
            return EscalationCheck(
              shouldEscalate: true,
              threshold: threshold,
              totalSavings: totalSavings,
            );
          }
        }
      }

      // Check emergency fund adequacy (6 months expenses)
      final monthlyExpenses = 150000.0; // Mock - would come from budget
      final emergencyTarget = monthlyExpenses * 6;
      final emergencyFund = products
          .where((p) => p.type == SavingsProductType.goalPot)
          .where((p) {
            final pot = p as GoalPotProduct;
            return pot.goalName.toLowerCase().contains('emergency');
          })
          .fold<double>(0.0, (sum, p) => sum + p.balance);

      if (emergencyFund >= emergencyTarget && totalSavings >= 500000) {
        return EscalationCheck(
          shouldEscalate: true,
          threshold: EscalationThreshold(
            amount: emergencyTarget,
            message: 'Your emergency fund is adequate! Consider investing excess savings for growth.',
          ),
          totalSavings: totalSavings,
        );
      }

      return EscalationCheck(
        shouldEscalate: false,
        threshold: null,
        totalSavings: totalSavings,
      );
    } catch (e) {
      debugPrint('⚠️ Failed to check escalation: $e');
      return EscalationCheck(
        shouldEscalate: false,
        threshold: null,
        totalSavings: 0.0,
      );
    }
  }

  Future<double?> _getLastShownThreshold() async {
    // Would use SharedPreferences in production
    return null;
  }

  Future<void> _saveLastShownThreshold(double amount) async {
    // Would use SharedPreferences in production
  }
}

/// Escalation Check
class EscalationCheck {
  final bool shouldEscalate;
  final EscalationThreshold? threshold;
  final double totalSavings;

  EscalationCheck({
    required this.shouldEscalate,
    this.threshold,
    required this.totalSavings,
  });
}

/// Escalation Threshold
class EscalationThreshold {
  final double amount;
  final String message;

  EscalationThreshold({
    required this.amount,
    required this.message,
  });
}
