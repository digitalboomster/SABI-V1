import 'package:flutter/foundation.dart';
import '../models/debt_item.dart';

/// Debt Strategy Calculator
/// Calculates repayment strategies (snowball vs avalanche)
class DebtStrategyCalculator {
  /// Calculate snowball strategy (pay smallest balance first)
  DebtStrategyResult calculateSnowballStrategy(
    List<DebtItem> debts,
    double monthlyPayment,
  ) {
    final sortedDebts = List<DebtItem>.from(debts)
      ..sort((a, b) => a.currentBalance.compareTo(b.currentBalance));

    return _calculateStrategy(sortedDebts, monthlyPayment, 'Snowball');
  }

  /// Calculate avalanche strategy (pay highest interest first)
  DebtStrategyResult calculateAvalancheStrategy(
    List<DebtItem> debts,
    double monthlyPayment,
  ) {
    final sortedDebts = List<DebtItem>.from(debts)
      ..sort((a, b) => b.interestRate.compareTo(a.interestRate));

    return _calculateStrategy(sortedDebts, monthlyPayment, 'Avalanche');
  }

  /// Calculate strategy execution
  DebtStrategyResult _calculateStrategy(
    List<DebtItem> debts,
    double monthlyPayment,
    String strategyName,
  ) {
    final payments = <DebtPayment>[];
    double totalInterest = 0.0;
    int monthsToFreedom = 0;
    double remainingPayment = monthlyPayment;

    // Clone debts for simulation
    final simulatedDebts = debts.map((d) => d.copyWith()).toList();

    while (simulatedDebts.any((d) => d.currentBalance > 0) && monthsToFreedom < 600) {
      monthsToFreedom++;
      remainingPayment = monthlyPayment;

      // Pay minimums on all debts first
      for (final debt in simulatedDebts) {
        if (debt.currentBalance <= 0) continue;

        final minPayment = debt.minimumPayment;
        final interest = (debt.currentBalance * debt.interestRate / 100) / 12;
        final principalPayment = (minPayment - interest).clamp(0.0, debt.currentBalance);

        if (remainingPayment >= minPayment) {
          final newBalance = (debt.currentBalance - principalPayment).clamp(0.0, double.infinity);
          final updatedDebt = debt.copyWith(currentBalance: newBalance);
          final index = simulatedDebts.indexOf(debt);
          simulatedDebts[index] = updatedDebt;
          totalInterest += interest;
          remainingPayment -= minPayment;
        }
      }

      // Apply extra payment to target debt (first non-zero balance)
      final targetDebt = simulatedDebts.firstWhere(
        (d) => d.currentBalance > 0,
        orElse: () => simulatedDebts.first,
      );

      if (targetDebt.currentBalance > 0 && remainingPayment > 0) {
        final extraPayment = remainingPayment.clamp(0.0, targetDebt.currentBalance);
        final newBalance = (targetDebt.currentBalance - extraPayment).clamp(0.0, double.infinity);
        final updatedDebt = targetDebt.copyWith(currentBalance: newBalance);
        final index = simulatedDebts.indexOf(targetDebt);
        simulatedDebts[index] = updatedDebt;
        remainingPayment -= extraPayment;
      }

      // Record payment
      if (monthsToFreedom % 12 == 0 || simulatedDebts.every((d) => d.currentBalance <= 0)) {
        payments.add(DebtPayment(
          month: monthsToFreedom,
          totalBalance: simulatedDebts.fold<double>(
            0.0,
            (sum, d) => sum + d.currentBalance,
          ),
          totalInterest: totalInterest,
        ));
      }
    }

    return DebtStrategyResult(
      strategyName: strategyName,
      totalInterest: totalInterest,
      monthsToFreedom: monthsToFreedom,
      payments: payments,
    );
  }

  /// Compare strategies
  StrategyComparison compareStrategies(
    List<DebtItem> debts,
    double monthlyPayment,
  ) {
    final snowball = calculateSnowballStrategy(debts, monthlyPayment);
    final avalanche = calculateAvalancheStrategy(debts, monthlyPayment);

    return StrategyComparison(
      snowball: snowball,
      avalanche: avalanche,
      recommended: avalanche.totalInterest < snowball.totalInterest
          ? 'Avalanche'
          : 'Snowball',
      savings: (snowball.totalInterest - avalanche.totalInterest).abs(),
    );
  }
}

/// Debt Strategy Result
class DebtStrategyResult {
  final String strategyName;
  final double totalInterest;
  final int monthsToFreedom;
  final List<DebtPayment> payments;

  DebtStrategyResult({
    required this.strategyName,
    required this.totalInterest,
    required this.monthsToFreedom,
    required this.payments,
  });
}

/// Debt Payment Record
class DebtPayment {
  final int month;
  final double totalBalance;
  final double totalInterest;

  DebtPayment({
    required this.month,
    required this.totalBalance,
    required this.totalInterest,
  });
}

/// Strategy Comparison
class StrategyComparison {
  final DebtStrategyResult snowball;
  final DebtStrategyResult avalanche;
  final String recommended;
  final double savings;

  StrategyComparison({
    required this.snowball,
    required this.avalanche,
    required this.recommended,
    required this.savings,
  });
}
