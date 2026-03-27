import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/goal.dart';
import '../repositories/goals_repository.dart';
import '../../../core/di/service_locator.dart';

/// Goal Stress Test Screen - What-if scenarios for goals
class GoalStressTestScreen extends StatefulWidget {
  final Goal? specificGoal; // If provided, test this goal; otherwise, test all goals

  const GoalStressTestScreen({super.key, this.specificGoal});

  @override
  State<GoalStressTestScreen> createState() => _GoalStressTestScreenState();
}

class _GoalStressTestScreenState extends State<GoalStressTestScreen> {
  final IGoalsRepository _goalsRepository = ServiceLocator().goalsRepository;
  List<Goal> _goals = [];
  GoalStressTestResult? _selectedResult;
  bool _isLoading = false;

  final List<GoalStressScenario> _scenarios = [
    GoalStressScenario(
      type: GoalStressType.incomeLoss,
      severity: 1.0,
      name: 'Complete Income Loss',
      description: 'Lose all income (0% income)',
    ),
    GoalStressScenario(
      type: GoalStressType.incomeDrop,
      severity: 0.2,
      name: 'Income Drop (20%)',
      description: 'Income reduced by 20%',
    ),
    GoalStressScenario(
      type: GoalStressType.inflation,
      severity: 0.15,
      name: 'Inflation Spike (15%)',
      description: 'Goal target increases by 15%',
    ),
    GoalStressScenario(
      type: GoalStressType.newDependent,
      severity: 0.15,
      name: 'New Dependent',
      description: 'Monthly expenses increase by 15%',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    try {
      final goals = await _goalsRepository.getGoals();
      setState(() {
        _goals = widget.specificGoal != null
            ? [widget.specificGoal!]
            : goals.where((g) => !g.isCompleted).toList();
      });
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _runScenario(GoalStressScenario scenario) async {
    setState(() {
      _isLoading = true;
      _selectedResult = null;
    });

    try {
      final result = _calculateStressTest(scenario, _goals);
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

  GoalStressTestResult _calculateStressTest(GoalStressScenario scenario, List<Goal> goals) {
    final survivingGoals = <Goal>[];
    final affectedGoals = <GoalImpact>[];
    final monthlyIncome = 300000.0; // Mock
    final monthlyExpenses = 150000.0; // Mock

    double adjustedIncome = monthlyIncome;
    double adjustedExpenses = monthlyExpenses;

    switch (scenario.type) {
      case GoalStressType.incomeLoss:
        adjustedIncome = 0.0;
        break;
      case GoalStressType.incomeDrop:
        adjustedIncome = monthlyIncome * (1 - scenario.severity);
        break;
      case GoalStressType.inflation:
        adjustedExpenses = monthlyExpenses * (1 + scenario.severity);
        break;
      case GoalStressType.newDependent:
        adjustedExpenses = monthlyExpenses * (1 + scenario.severity);
        break;
    }

    final availableForGoals = (adjustedIncome - adjustedExpenses).clamp(0.0, double.infinity);
    final totalRequired = goals.fold<double>(0.0, (sum, g) => sum + g.monthlyContributionNeeded);

    for (final goal in goals) {
      final requiredContribution = goal.monthlyContributionNeeded;
      final canAfford = availableForGoals >= requiredContribution;

      if (canAfford) {
        survivingGoals.add(goal);
      } else {
        // Calculate new timeline if contribution is reduced
        final reducedContribution = availableForGoals / goals.length; // Split available funds
        final newTimelineMonths = reducedContribution > 0
            ? ((goal.targetAmount - goal.currentAmount) / reducedContribution).ceil()
            : 999;

        affectedGoals.add(GoalImpact(
          goal: goal,
          originalTimeline: goal.daysRemaining ~/ 30,
          newTimeline: newTimelineMonths,
          fundingChange: reducedContribution - requiredContribution,
        ));
      }
    }

    return GoalStressTestResult(
      scenario: scenario,
      survivingGoals: survivingGoals,
      affectedGoals: affectedGoals,
      availableForGoals: availableForGoals,
      totalRequired: totalRequired,
    );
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
          widget.specificGoal != null ? 'Test: ${widget.specificGoal!.title}' : 'Goal Stress Test',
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
                'Test Goal Resilience',
                style: AppTypography.titleLarge.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'See how your goals would fare under different financial scenarios.',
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

  Widget _buildResultCard(GoalStressTestResult result, NumberFormat formatter, bool isDark) {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Surviving Goals',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${result.survivingGoals.length}',
                    style: AppTypography.titleLarge.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Affected Goals',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${result.affectedGoals.length}',
                    style: AppTypography.titleLarge.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (result.affectedGoals.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Goal Adjustments Needed',
              style: AppTypography.titleSmall.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...result.affectedGoals.map((impact) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Text(impact.goal.type.icon, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      impact.goal.title,
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '${impact.newTimeline} months',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }

  Color _getScenarioColor(GoalStressType type) {
    switch (type) {
      case GoalStressType.incomeLoss:
        return AppColors.error;
      case GoalStressType.incomeDrop:
        return AppColors.warning;
      case GoalStressType.inflation:
        return AppColors.brandAmber;
      case GoalStressType.newDependent:
        return AppColors.brandMint;
    }
  }

  IconData _getScenarioIcon(GoalStressType type) {
    switch (type) {
      case GoalStressType.incomeLoss:
        return Icons.work_off_rounded;
      case GoalStressType.incomeDrop:
        return Icons.trending_down_rounded;
      case GoalStressType.inflation:
        return Icons.price_change_rounded;
      case GoalStressType.newDependent:
        return Icons.person_add_rounded;
    }
  }
}

/// Goal Stress Scenario
class GoalStressScenario {
  final GoalStressType type;
  final double severity;
  final String name;
  final String description;

  GoalStressScenario({
    required this.type,
    required this.severity,
    required this.name,
    required this.description,
  });
}

/// Goal Stress Type
enum GoalStressType {
  incomeLoss,
  incomeDrop,
  inflation,
  newDependent,
}

/// Goal Stress Test Result
class GoalStressTestResult {
  final GoalStressScenario scenario;
  final List<Goal> survivingGoals;
  final List<GoalImpact> affectedGoals;
  final double availableForGoals;
  final double totalRequired;

  GoalStressTestResult({
    required this.scenario,
    required this.survivingGoals,
    required this.affectedGoals,
    required this.availableForGoals,
    required this.totalRequired,
  });
}

/// Goal Impact
class GoalImpact {
  final Goal goal;
  final int originalTimeline;
  final int newTimeline;
  final double fundingChange;

  GoalImpact({
    required this.goal,
    required this.originalTimeline,
    required this.newTimeline,
    required this.fundingChange,
  });
}
