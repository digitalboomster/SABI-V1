import 'package:flutter/foundation.dart';
import '../models/budget_obligation.dart';
import '../models/budget_archetype.dart';
import '../services/budget_storage_service.dart';
import '../services/budget_archetype_service.dart';
import '../../portfolio/services/virtual_wallet_service.dart';
import '../../savings/products/goal_pots/goal_pot_service.dart';
import '../../debt/services/debt_storage_service.dart';
import '../../../core/di/service_locator.dart';

/// Safe to Spend Service
/// Calculates how much money is safe to spend after accounting for obligations, goals, and emergency buffer
class SafeToSpendService {
  final BudgetStorageService _budgetStorage = BudgetStorageService();
  final VirtualWalletService _walletService = VirtualWalletService();
  final GoalPotService _goalPotService = GoalPotService(ServiceLocator().savingsWalletService);
  final DebtStorageService _debtStorage = DebtStorageService();
  final BudgetArchetypeService _archetypeService = BudgetArchetypeService();

  /// Calculate safe to spend amount
  /// Formula: available cash - upcoming obligations - goal contributions - emergency buffer
  Future<SafeToSpendResult> calculateSafeToSpend() async {
    try {
      // Get available cash
      final wallet = await _walletService.getOrCreateWallet();
      final availableCash = wallet.availableCash;

      // Get upcoming obligations (next 30 days)
      final obligations = await _budgetStorage.getObligations();
      final upcomingObligations = _calculateUpcomingObligations(obligations, days: 30);

      // Get debt payments (monthly minimums)
      final debts = await _debtStorage.getDebts();
      final monthlyDebtPayments = debts.fold<double>(
        0.0,
        (sum, debt) => sum + debt.minimumPayment,
      );

      // Get active goal contributions (monthly)
      final goalPots = await _goalPotService.getAllGoalPots();
      final monthlyGoalContributions = _calculateMonthlyGoalContributions(goalPots);

      // Calculate emergency buffer based on archetype
      final archetype = await _archetypeService.getSavedArchetype();
      final archetypeConfig = archetype != null
          ? BudgetArchetypeConfig.getConfig(archetype)
          : BudgetArchetypeConfig.getConfig(BudgetArchetype.hybrid);
      final emergencyBuffer = _calculateEmergencyBuffer(
        wallet.totalValue,
        bufferPercentage: archetypeConfig.bufferPercentage,
      );

      // Calculate safe to spend
      final totalReserved = upcomingObligations +
          monthlyDebtPayments +
          monthlyGoalContributions +
          emergencyBuffer;
      final safeToSpend = (availableCash - totalReserved).clamp(0.0, double.infinity);

      return SafeToSpendResult(
        safeToSpend: safeToSpend,
        availableCash: availableCash,
        upcomingObligations: upcomingObligations,
        debtPayments: monthlyDebtPayments,
        goalContributions: monthlyGoalContributions,
        emergencyBuffer: emergencyBuffer,
        totalReserved: totalReserved,
      );
    } catch (e) {
      debugPrint('⚠️ Failed to calculate safe to spend: $e');
      // Return conservative estimate
      final wallet = await _walletService.getOrCreateWallet();
      return SafeToSpendResult(
        safeToSpend: wallet.availableCash * 0.5, // Assume 50% is safe
        availableCash: wallet.availableCash,
        upcomingObligations: 0.0,
        debtPayments: 0.0,
        goalContributions: 0.0,
        emergencyBuffer: 0.0,
        totalReserved: wallet.availableCash * 0.5,
      );
    }
  }

  /// Calculate upcoming obligations for the next N days
  double _calculateUpcomingObligations(
    List<BudgetObligation> obligations, {
    int days = 30,
  }) {
    double total = 0.0;
    final now = DateTime.now();
    final endDate = now.add(Duration(days: days));

    for (final obligation in obligations) {
      if (obligation.isPaid) continue;

      // Calculate how many times this obligation will be due in the period
      int occurrences = 0;
      var dueDate = obligation.nextDueDate;

      while (dueDate.isBefore(endDate) || dueDate.isAtSameMomentAs(endDate)) {
        if (dueDate.isAfter(now) || dueDate.isAtSameMomentAs(now)) {
          occurrences++;
        }
        dueDate = _getNextDueDate(dueDate, obligation.frequency);
      }

      total += obligation.amount * occurrences;
    }

    return total;
  }

  /// Get next due date based on frequency
  DateTime _getNextDueDate(DateTime current, ObligationFrequency frequency) {
    switch (frequency) {
      case ObligationFrequency.weekly:
        return current.add(const Duration(days: 7));
      case ObligationFrequency.biWeekly:
        return current.add(const Duration(days: 14));
      case ObligationFrequency.monthly:
        return DateTime(current.year, current.month + 1, current.day);
      case ObligationFrequency.quarterly:
        return DateTime(current.year, current.month + 3, current.day);
      case ObligationFrequency.yearly:
        return DateTime(current.year + 1, current.month, current.day);
    }
  }

  /// Calculate monthly goal contributions
  double _calculateMonthlyGoalContributions(List<dynamic> goalPots) {
    double total = 0.0;

    for (final pot in goalPots) {
      // Extract monthly contribution if available
      // For MVP, estimate based on target and remaining time
      try {
        final targetAmount = (pot.targetAmount ?? 0.0) as double;
        final currentAmount = (pot.balance ?? 0.0) as double;
        final targetDate = pot.targetDate as DateTime?;

        if (targetDate != null && targetDate.isAfter(DateTime.now())) {
          final monthsRemaining = (targetDate.difference(DateTime.now()).inDays / 30).ceil();
          if (monthsRemaining > 0) {
            final remaining = targetAmount - currentAmount;
            final monthly = remaining / monthsRemaining;
            total += monthly.clamp(0.0, double.infinity);
          }
        }
      } catch (e) {
        // Skip if pot doesn't have expected structure
        continue;
      }
    }

    return total;
  }

  /// Calculate emergency buffer
  double _calculateEmergencyBuffer(
    double totalValue, {
    double bufferPercentage = 0.05,
  }) {
    const minBuffer = 10000.0; // Minimum ₦10,000
    final calculatedBuffer = totalValue * bufferPercentage;
    return calculatedBuffer > minBuffer ? calculatedBuffer : minBuffer;
  }
}

/// Safe to Spend Result
class SafeToSpendResult {
  final double safeToSpend;
  final double availableCash;
  final double upcomingObligations;
  final double debtPayments;
  final double goalContributions;
  final double emergencyBuffer;
  final double totalReserved;

  SafeToSpendResult({
    required this.safeToSpend,
    required this.availableCash,
    required this.upcomingObligations,
    required this.debtPayments,
    required this.goalContributions,
    required this.emergencyBuffer,
    required this.totalReserved,
  });
}
