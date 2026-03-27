import '../models/debt_item.dart';

/// Debt Health Score Service
/// Calculates debt health metrics
class DebtHealthScore {
  /// Calculate debt health score (0-100)
  static DebtHealthResult calculateHealthScore(
    List<DebtItem> debts,
    double monthlyIncome,
  ) {
    if (debts.isEmpty) {
      return DebtHealthResult(
        score: 100.0,
        status: 'Excellent',
        debtToIncomeRatio: 0.0,
        paymentCoverage: 1.0,
        monthsToFreedom: 0,
        factors: [],
      );
    }

    final totalDebt = debts.fold<double>(
      0.0,
      (sum, d) => sum + d.currentBalance,
    );

    final totalMonthlyPayments = debts.fold<double>(
      0.0,
      (sum, d) => sum + d.minimumPayment,
    );

    final debtToIncomeRatio = monthlyIncome > 0
        ? (totalMonthlyPayments / monthlyIncome) * 100
        : 100.0;

    final paymentCoverage = monthlyIncome > 0
        ? monthlyIncome / totalMonthlyPayments
        : 0.0;

    // Estimate months to freedom (simplified)
    final avgInterestRate = debts.fold<double>(
          0.0,
          (sum, d) => sum + d.interestRate,
        ) /
        debts.length;
    final monthsToFreedom = _estimateMonthsToFreedom(
      totalDebt,
      totalMonthlyPayments,
      avgInterestRate,
    );

    // Calculate score
    double score = 100.0;

    // Penalize high debt-to-income ratio
    if (debtToIncomeRatio > 40) {
      score -= 30;
    } else if (debtToIncomeRatio > 30) {
      score -= 20;
    } else if (debtToIncomeRatio > 20) {
      score -= 10;
    }

    // Penalize low payment coverage
    if (paymentCoverage < 1.2) {
      score -= 25;
    } else if (paymentCoverage < 1.5) {
      score -= 15;
    }

    // Penalize long time to freedom
    if (monthsToFreedom > 60) {
      score -= 20;
    } else if (monthsToFreedom > 36) {
      score -= 10;
    }

    score = score.clamp(0.0, 100.0);

    final factors = <String>[];
    if (debtToIncomeRatio > 30) {
      factors.add('High debt-to-income ratio (${debtToIncomeRatio.toStringAsFixed(0)}%)');
    }
    if (paymentCoverage < 1.5) {
      factors.add('Low payment coverage (${paymentCoverage.toStringAsFixed(1)}x)');
    }
    if (monthsToFreedom > 36) {
      factors.add('Long time to freedom (${(monthsToFreedom / 12).toStringAsFixed(1)} years)');
    }

    String status;
    if (score >= 80) {
      status = 'Excellent';
    } else if (score >= 60) {
      status = 'Good';
    } else if (score >= 40) {
      status = 'Fair';
    } else {
      status = 'Needs Attention';
    }

    return DebtHealthResult(
      score: score,
      status: status,
      debtToIncomeRatio: debtToIncomeRatio,
      paymentCoverage: paymentCoverage,
      monthsToFreedom: monthsToFreedom,
      factors: factors,
    );
  }

  /// Estimate months to freedom (simplified calculation)
  static int _estimateMonthsToFreedom(
    double totalDebt,
    double monthlyPayment,
    double annualInterestRate,
  ) {
    if (monthlyPayment <= 0) return 999;

    double balance = totalDebt;
    int months = 0;
    final monthlyRate = annualInterestRate / 100 / 12;

    while (balance > 0 && months < 600) {
      final interest = balance * monthlyRate;
      final principal = monthlyPayment - interest;
      balance = (balance - principal).clamp(0.0, double.infinity);
      months++;
    }

    return months;
  }
}

/// Debt Health Result
class DebtHealthResult {
  final double score; // 0-100
  final String status; // 'Excellent', 'Good', 'Fair', 'Needs Attention'
  final double debtToIncomeRatio; // Percentage
  final double paymentCoverage; // Income / payments
  final int monthsToFreedom; // Estimated months to pay off all debt
  final List<String> factors; // Factors affecting the score

  DebtHealthResult({
    required this.score,
    required this.status,
    required this.debtToIncomeRatio,
    required this.paymentCoverage,
    required this.monthsToFreedom,
    required this.factors,
  });
}
