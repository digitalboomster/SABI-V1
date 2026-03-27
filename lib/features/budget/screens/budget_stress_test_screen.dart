import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../services/budget_stress_test_service.dart';
import '../../portfolio/services/virtual_wallet_service.dart';

/// Budget Stress Test Screen - Scenario simulation
class BudgetStressTestScreen extends StatefulWidget {
  const BudgetStressTestScreen({super.key});

  @override
  State<BudgetStressTestScreen> createState() => _BudgetStressTestScreenState();
}

class _BudgetStressTestScreenState extends State<BudgetStressTestScreen> {
  final BudgetStressTestService _stressTestService = BudgetStressTestService();
  final VirtualWalletService _walletService = VirtualWalletService();
  StressTestResult? _selectedResult;
  bool _isLoading = false;
  double _currentIncome = 300000.0; // Mock
  double _currentExpenses = 150000.0; // Mock

  final List<StressTestScenario> _scenarios = [
    StressTestScenario(
      type: StressTestType.jobLoss,
      severity: 1.0,
      name: 'Job Loss',
      description: 'Complete loss of income (0% income)',
    ),
    StressTestScenario(
      type: StressTestType.incomeDrop,
      severity: 0.2,
      name: 'Income Drop (20%)',
      description: 'Income reduced by 20%',
    ),
    StressTestScenario(
      type: StressTestType.incomeDrop,
      severity: 0.5,
      name: 'Income Drop (50%)',
      description: 'Income reduced by 50%',
    ),
    StressTestScenario(
      type: StressTestType.inflation,
      severity: 0.15,
      name: 'Inflation Spike (15%)',
      description: 'Expenses increase by 15%',
    ),
    StressTestScenario(
      type: StressTestType.inflation,
      severity: 0.30,
      name: 'Inflation Spike (30%)',
      description: 'Expenses increase by 30%',
    ),
    StressTestScenario(
      type: StressTestType.newDependent,
      severity: 0.15,
      name: 'New Dependent',
      description: 'Add ₦45k/month in new expenses',
    ),
  ];

  Future<void> _runScenario(StressTestScenario scenario) async {
    setState(() {
      _isLoading = true;
      _selectedResult = null;
    });

    try {
      final result = await _stressTestService.runScenario(
        scenario: scenario,
        currentIncome: _currentIncome,
        currentExpenses: _currentExpenses,
      );
      setState(() {
        _selectedResult = result;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormatter = NumberFormat('#,##0.00');

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Budget Stress Test',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Test Your Budget Resilience',
                style: AppTypography.titleLarge.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Simulate different scenarios to see how your budget would handle financial shocks.',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              ..._scenarios.map((scenario) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: OriginCard(
                  onTap: () => _runScenario(scenario),
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: _getScenarioColor(scenario.type).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          _getScenarioIcon(scenario.type),
                          color: _getScenarioColor(scenario.type),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              scenario.name,
                              style: AppTypography.titleMedium.copyWith(
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              scenario.description,
                              style: AppTypography.bodySmall.copyWith(
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.play_arrow_rounded,
                        color: AppColors.brandPrimary,
                      ),
                    ],
                  ),
                ),
              )),
              if (_isLoading) ...[
                const SizedBox(height: AppSpacing.lg),
                const Center(child: CircularProgressIndicator()),
              ],
              if (_selectedResult != null) ...[
                const SizedBox(height: AppSpacing.lg),
                _buildResultCard(_selectedResult!, currencyFormatter, isDark),
              ],
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultCard(StressTestResult result, NumberFormat formatter, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Test Results: ${result.scenario.name}',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: result.monthsToFailure < 6
                  ? AppColors.error.withOpacity(0.1)
                  : (result.monthsToFailure < 12
                      ? AppColors.warning.withOpacity(0.1)
                      : AppColors.success.withOpacity(0.1)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Time to Failure',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      result.monthsToFailure < 999
                          ? '${result.monthsToFailure} months'
                          : 'No failure',
                      style: AppTypography.titleLarge.copyWith(
                        color: result.monthsToFailure < 6
                            ? AppColors.error
                            : (result.monthsToFailure < 12 ? AppColors.warning : AppColors.success),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Monthly Deficit',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      '₦${formatter.format(result.monthlyDeficit)}',
                      style: AppTypography.titleMedium.copyWith(
                        color: result.monthlyDeficit > 0 ? AppColors.error : AppColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Mitigations',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...result.mitigations.map((mitigation) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline, color: AppColors.brandAmber, size: 18),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    mitigation,
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          )).toList(),
        ],
      ),
    );
  }

  Color _getScenarioColor(StressTestType type) {
    switch (type) {
      case StressTestType.jobLoss:
        return AppColors.error;
      case StressTestType.incomeDrop:
        return AppColors.warning;
      case StressTestType.inflation:
        return AppColors.brandAmber;
      case StressTestType.newDependent:
        return AppColors.brandMint;
    }
  }

  IconData _getScenarioIcon(StressTestType type) {
    switch (type) {
      case StressTestType.jobLoss:
        return Icons.work_off_rounded;
      case StressTestType.incomeDrop:
        return Icons.trending_down_rounded;
      case StressTestType.inflation:
        return Icons.price_change_rounded;
      case StressTestType.newDependent:
        return Icons.person_add_rounded;
    }
  }
}
