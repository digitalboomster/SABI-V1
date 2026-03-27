import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../core/di/service_locator.dart';
import '../models/goal.dart';
import '../repositories/goals_repository.dart';
import '../services/goal_portfolio_linker.dart';
import '../widgets/goal_timeline_widget.dart';
import 'edit_goal_screen.dart';
import 'goal_chat_screen.dart';
import 'goal_stress_test_screen.dart';
import 'goal_investment_routing_screen.dart';
import '../../portfolio/models/portfolio_holding.dart' show PortfolioSummary;
import '../../../core/providers/portfolio_provider.dart';

/// Goal Detail Screen - Full view of an investment goal
class GoalDetailScreen extends StatefulWidget {
  final Goal goal;

  const GoalDetailScreen({
    super.key,
    required this.goal,
  });

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {
  final IGoalsRepository _goalsRepository = ServiceLocator().goalsRepository;
  final GoalPortfolioLinker _goalLinker = ServiceLocator().goalPortfolioLinker;
  Goal? _currentGoal;
  GoalWithPortfolioProgress? _goalProgress;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadGoal();
  }

  Future<void> _loadGoal() async {
    setState(() => _isLoading = true);
    try {
      final goal = await _goalsRepository.getGoal(widget.goal.id);
      if (goal != null) {
        setState(() {
          _currentGoal = goal;
        });
      } else {
        setState(() {
          _currentGoal = widget.goal;
        });
      }

      // Load portfolio progress
      final portfolio = ServiceLocator().portfolioProvider.currentPortfolio;
      final goalsWithProgress = await _goalLinker.getGoalsWithPortfolioProgress(portfolio: portfolio);
      final goalProgress = goalsWithProgress.firstWhere(
        (g) => g.goal.id == _currentGoal!.id,
        orElse: () => GoalWithPortfolioProgress(
          goal: _currentGoal!,
          portfolioValue: 0.0,
          portfolioAllocation: 0.0,
          linkedHoldings: [],
        ),
      );
      setState(() {
        _goalProgress = goalProgress;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _currentGoal = widget.goal;
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteGoal() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Goal'),
        content: Text('Are you sure you want to delete "${_currentGoal?.title ?? widget.goal.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && _currentGoal != null) {
      try {
        await _goalsRepository.deleteGoal(_currentGoal!.id);
        if (mounted) {
          Navigator.of(context).pop(true); // Return true to indicate deletion
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete goal: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final goal = _currentGoal ?? widget.goal;
    final currencyFormatter = NumberFormat('#,##0.00');
    final dateFormatter = DateFormat('MMM d, yyyy');

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Goal Details',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final progress = _goalProgress?.progressPercentage ?? goal.progress;
    final totalProgress = _goalProgress?.totalProgress ?? goal.currentAmount;
    final remaining = goal.targetAmount - totalProgress;
    final daysRemaining = goal.daysRemaining;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          goal.title,
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
            onSelected: (value) {
              if (value == 'edit') {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => EditGoalScreen(goal: goal),
                  ),
                ).then((_) => _loadGoal());
              } else if (value == 'delete') {
                _deleteGoal();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(
                value: 'delete',
                child: Text('Delete', style: TextStyle(color: AppColors.error)),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.brandPrimary,
          onRefresh: _loadGoal,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.lg),
                _buildProgressCard(goal, progress, totalProgress, remaining, daysRemaining, currencyFormatter, isDark),
                const SizedBox(height: AppSpacing.lg),
                _buildProgressChart(goal, progress, isDark),
                const SizedBox(height: AppSpacing.lg),
                OriginCard(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: GoalTimelineWidget(
                    goal: goal,
                    portfolioProgress: _goalProgress?.portfolioValue,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _buildGoalInfoCard(goal, currencyFormatter, dateFormatter, isDark),
                const SizedBox(height: AppSpacing.lg),
                if (goal.futureSelfNarrative != null || goal.storyText != null)
                  _buildStorytellingCard(goal, isDark),
                if (goal.futureSelfNarrative != null || goal.storyText != null)
                  const SizedBox(height: AppSpacing.lg),
                if (_goalProgress != null && _goalProgress!.linkedHoldings.isNotEmpty)
                  _buildPortfolioHoldingsCard(_goalProgress!, currencyFormatter, isDark),
                const SizedBox(height: AppSpacing.lg),
                _buildActionButtons(goal, isDark),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressCard(
    Goal goal,
    double progress,
    double totalProgress,
    double remaining,
    int daysRemaining,
    NumberFormat formatter,
    bool isDark,
  ) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.brandPrimary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  goal.type.icon,
                  style: const TextStyle(fontSize: 32),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: AppTypography.titleLarge.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      goal.type.displayName,
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: AppTypography.displayMedium.copyWith(
                  color: AppColors.brandPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '₦${formatter.format(totalProgress)} / ₦${formatter.format(goal.targetAmount)}',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '₦${formatter.format(remaining)} remaining',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: isDark ? AppColors.darkBorder : AppColors.neutral100,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.brandPrimary),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatItem(
                'Days left',
                daysRemaining > 0 ? '$daysRemaining days' : 'Overdue',
                isDark,
              ),
              _buildStatItem(
                'Monthly needed',
                '₦${formatter.format(goal.monthlyContributionNeeded)}',
                isDark,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTypography.titleSmall.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressChart(Goal goal, double progress, bool isDark) {
    // Simple progress chart showing progress over time
    // In production, this would show historical progress data
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Progress Timeline',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: false),
                titlesData: FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      FlSpot(0, 0),
                      FlSpot(1, progress),
                    ],
                    isCurved: true,
                    color: AppColors.brandPrimary,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.brandPrimary.withOpacity(0.1),
                    ),
                  ),
                ],
                minY: 0,
                maxY: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalInfoCard(Goal goal, NumberFormat formatter, DateFormat dateFormatter, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Goal Details',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildInfoRow('Target Amount', '₦${formatter.format(goal.targetAmount)}', isDark),
          _buildInfoRow('Current Amount', '₦${formatter.format(goal.currentAmount)}', isDark),
          _buildInfoRow('Target Date', dateFormatter.format(goal.targetDate), isDark),
          if (goal.description.isNotEmpty)
            _buildInfoRow('Description', goal.description, isDark),
          if (goal.targetAllocation != null && goal.targetAllocation!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Target Allocation',
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            ...goal.targetAllocation!.entries.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    entry.key,
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${entry.value.toStringAsFixed(1)}%',
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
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

  Widget _buildInfoRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortfolioHoldingsCard(GoalWithPortfolioProgress goalProgress, NumberFormat formatter, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Linked Portfolio Holdings',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '₦${formatter.format(goalProgress.portfolioValue)} allocated from portfolio',
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...goalProgress.linkedHoldings.take(5).map((linked) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    linked.holding.symbol,
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${linked.contributionToGoal.toStringAsFixed(1)}%',
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildActionButtons(Goal goal, bool isDark) {
    return Column(
      children: [
        OriginButton(
          text: 'Edit Goal',
          icon: Icons.edit_outlined,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => EditGoalScreen(goal: goal),
              ),
            ).then((_) => _loadGoal());
          },
          isFullWidth: true,
        ),
        const SizedBox(height: AppSpacing.md),
        OriginButton(
          text: 'Ask NAHL about this goal',
          icon: Icons.chat_bubble_outline,
          isOutlined: true,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => GoalChatScreen(specificGoal: goal),
              ),
            );
          },
          isFullWidth: true,
        ),
        const SizedBox(height: AppSpacing.md),
        OriginButton(
          text: 'Route to Investments',
          icon: Icons.trending_up,
          isOutlined: true,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => GoalInvestmentRoutingScreen(goal: goal),
              ),
            );
          },
          isFullWidth: true,
        ),
        const SizedBox(height: AppSpacing.md),
        OriginButton(
          text: 'Stress Test This Goal',
          icon: Icons.science_outlined,
          isOutlined: true,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => GoalStressTestScreen(specificGoal: goal),
              ),
            );
          },
          isFullWidth: true,
        ),
      ],
    );
  }
}
