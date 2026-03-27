import 'package:flutter/foundation.dart';
import '../models/budget_envelope.dart';
import '../models/budget_obligation.dart';
import '../services/budget_storage_service.dart';
import '../services/safe_to_spend_service.dart';
import '../../portfolio/services/virtual_wallet_service.dart';

/// Budget Stress Test Service
/// Runs scenario simulations (job loss, income drop, inflation, new dependents)
class BudgetStressTestService {
  final BudgetStorageService _budgetStorage = BudgetStorageService();
  final SafeToSpendService _safeToSpendService = SafeToSpendService();
  final VirtualWalletService _walletService = VirtualWalletService();

  /// Run a stress test scenario
  Future<StressTestResult> runScenario({
    required StressTestScenario scenario,
    required double currentIncome,
    required double currentExpenses,
  }) async {
    try {
      final envelopes = await _budgetStorage.getEnvelopes();
      final obligations = await _budgetStorage.getObligations();
      final wallet = await _walletService.getOrCreateWallet();

      // Apply scenario
      double adjustedIncome = currentIncome;
      double adjustedExpenses = currentExpenses;
      final failures = <String>[];

      switch (scenario.type) {
        case StressTestType.jobLoss:
          adjustedIncome = 0.0;
          break;
        case StressTestType.incomeDrop:
          adjustedIncome = currentIncome * (1 - scenario.severity);
          break;
        case StressTestType.inflation:
          adjustedExpenses = currentExpenses * (1 + scenario.severity);
          break;
        case StressTestType.newDependent:
          adjustedExpenses = currentExpenses + (scenario.severity * currentIncome);
          break;
      }

      // Calculate time to failure
      final monthlyDeficit = adjustedExpenses - adjustedIncome;
      int monthsToFailure = 0;

      if (monthlyDeficit > 0) {
        final availableCash = wallet.availableCash;
        monthsToFailure = (availableCash / monthlyDeficit).floor();
      } else {
        monthsToFailure = 999; // No failure
      }

      // Identify which envelopes fail first
      final envelopeFailures = <String>[];
      for (final envelope in envelopes) {
        final monthlySpend = envelope.allocatedAmount;
        if (monthlySpend > adjustedIncome * 0.3) {
          envelopeFailures.add(envelope.name);
        }
      }

      // Generate mitigations
      final mitigations = _generateMitigations(scenario, monthlyDeficit, envelopeFailures);

      return StressTestResult(
        scenario: scenario,
        monthsToFailure: monthsToFailure,
        adjustedIncome: adjustedIncome,
        adjustedExpenses: adjustedExpenses,
        monthlyDeficit: monthlyDeficit,
        envelopeFailures: envelopeFailures,
        mitigations: mitigations,
      );
    } catch (e) {
      debugPrint('⚠️ Failed to run stress test: $e');
      return StressTestResult(
        scenario: scenario,
        monthsToFailure: 0,
        adjustedIncome: currentIncome,
        adjustedExpenses: currentExpenses,
        monthlyDeficit: 0.0,
        envelopeFailures: [],
        mitigations: ['Unable to complete stress test'],
      );
    }
  }

  /// Generate mitigation strategies
  List<String> _generateMitigations(
    StressTestScenario scenario,
    double monthlyDeficit,
    List<String> envelopeFailures,
  ) {
    final mitigations = <String>[];

    if (monthlyDeficit > 0) {
      mitigations.add('Reduce expenses by ₦${monthlyDeficit.toStringAsFixed(0)}/month to break even');
    }

    if (envelopeFailures.isNotEmpty) {
      mitigations.add('Reduce allocation to: ${envelopeFailures.join(', ')}');
    }

    switch (scenario.type) {
      case StressTestType.jobLoss:
        mitigations.add('Build emergency fund of 6 months expenses');
        mitigations.add('Consider temporary income sources');
        break;
      case StressTestType.incomeDrop:
        mitigations.add('Cut non-essential expenses by ${(scenario.severity * 100).toStringAsFixed(0)}%');
        break;
      case StressTestType.inflation:
        mitigations.add('Increase income or reduce discretionary spending');
        break;
      case StressTestType.newDependent:
        mitigations.add('Adjust other goals to accommodate new expenses');
        break;
    }

    return mitigations;
  }
}

/// Stress Test Scenario
class StressTestScenario {
  final StressTestType type;
  final double severity; // 0.0 to 1.0 (e.g., 0.2 = 20% income drop)
  final String name;
  final String description;

  StressTestScenario({
    required this.type,
    required this.severity,
    required this.name,
    required this.description,
  });
}

/// Stress Test Type
enum StressTestType {
  jobLoss,
  incomeDrop,
  inflation,
  newDependent,
}

/// Stress Test Result
class StressTestResult {
  final StressTestScenario scenario;
  final int monthsToFailure;
  final double adjustedIncome;
  final double adjustedExpenses;
  final double monthlyDeficit;
  final List<String> envelopeFailures;
  final List<String> mitigations;

  StressTestResult({
    required this.scenario,
    required this.monthsToFailure,
    required this.adjustedIncome,
    required this.adjustedExpenses,
    required this.monthlyDeficit,
    required this.envelopeFailures,
    required this.mitigations,
  });
}
