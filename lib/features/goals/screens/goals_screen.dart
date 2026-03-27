import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/gradient_app_bar.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../savings/models/savings_product.dart';
import '../../savings/screens/goal_pot_detail_screen.dart';
import '../../savings/screens/create_goal_pot_screen.dart';
import '../../savings/screens/group_goal_detail_screen.dart';
import '../../../core/providers/savings_provider.dart';
import '../../../core/di/service_locator.dart';
import 'create_goal_screen.dart';
import 'goal_detail_screen.dart';
import 'goal_conflict_screen.dart';
import 'goal_chat_screen.dart';
import 'goal_translation_screen.dart';
import '../models/goal.dart';
import '../repositories/goals_repository.dart';
import '../services/dynamic_goal_funding_service.dart';
import '../services/goal_conflict_resolver_service.dart';

/// Goals Screen - Goal-based investing with progress tracking
/// From specs: Goal achievement tracking, "Future Self" visualization
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  final IGoalsRepository _goalsRepository = ServiceLocator().goalsRepository;
  final DynamicGoalFundingService _fundingService = DynamicGoalFundingService();
  final GoalConflictResolverService _conflictService = GoalConflictResolverService();
  List<Goal> _investmentGoals = [];
  Map<String, GoalFundingAdjustment> _fundingAdjustments = {};
  bool _hasConflict = false;
  bool _isLoadingGoals = true;
  String _filterType = 'all'; // 'all', 'individual', 'group'

  @override
  void initState() {
    super.initState();
    _loadInvestmentGoals();
    _checkFundingAdjustments();
  }

  Future<void> _loadInvestmentGoals() async {
    setState(() => _isLoadingGoals = true);
    try {
      final goals = await _goalsRepository.getGoals();
      setState(() {
        _investmentGoals = goals.where((g) => !g.isCompleted).toList();
        _isLoadingGoals = false;
      });
      _checkFundingAdjustments();
    } catch (e) {
      setState(() {
        _isLoadingGoals = false;
      });
    }
  }

  Future<void> _checkFundingAdjustments() async {
    if (_investmentGoals.isEmpty) return;
    
    final adjustments = <String, GoalFundingAdjustment>{};
    // Mock income/expenses - in production would come from user profile
    final currentIncome = 300000.0;
    final previousIncome = 280000.0;
    final monthlyExpenses = 150000.0;
    final availableFunds = currentIncome - monthlyExpenses;

    // Check for conflicts
    try {
      final conflictAnalysis = await _conflictService.analyzeConflicts(
        goals: _investmentGoals,
        availableFunds: availableFunds,
      );
      if (mounted) {
        setState(() {
          _hasConflict = conflictAnalysis.hasConflict;
        });
      }
    } catch (e) {
      // Skip if calculation fails
    }

    for (final goal in _investmentGoals) {
      try {
        final adjustment = await _fundingService.calculateFundingAdjustment(
          goal: goal,
          currentIncome: currentIncome,
          previousIncome: previousIncome,
          monthlyExpenses: monthlyExpenses,
          competingGoals: _investmentGoals.where((g) => g.id != goal.id).toList(),
        );
        if (adjustment.shouldAdjust) {
          adjustments[goal.id] = adjustment;
        }
      } catch (e) {
        // Skip if calculation fails
      }
    }

    if (mounted) {
      setState(() {
        _fundingAdjustments = adjustments;
      });
    }
  }

  final List<_GoalTemplate> _goalTemplates = const [
    _GoalTemplate(
      icon: Icons.home_outlined,
      title: 'Buy Property',
      description: 'Stack a down payment, automate legal + fees.',
      exampleAmount: '₦10,000,000',
      type: GoalType.property,
    ),
    _GoalTemplate(
      icon: Icons.school_outlined,
      title: 'Education Fund',
      description: 'School fees, tuition and international study.',
      exampleAmount: '₦5,000,000',
      type: GoalType.education,
    ),
    _GoalTemplate(
      icon: Icons.business_center_outlined,
      title: 'Business Expansion',
      description: 'Inventory, hires or branch expansion.',
      exampleAmount: '₦15,000,000',
      type: GoalType.business,
    ),
    _GoalTemplate(
      icon: Icons.beach_access_outlined,
      title: 'Retirement Lifestyle',
      description: 'Set your future income floor today.',
      exampleAmount: '₦20,000,000',
      type: GoalType.retirement,
    ),
  ];

  final List<_CoachTip> _coachTips = const [
    _CoachTip(
      title: 'Round-up savings is idle',
      body: 'Enable AutoBee so every purchase tops up your goal pocket by ₦200 – ₦1000.',
      cta: 'Turn on AutoBee',
      icon: Icons.savings_outlined,
    ),
    _CoachTip(
      title: 'Goal velocity is slowing',
      body: 'You’ve missed 2 weekly contributions. Move ₦15k from cash buffer to stay on track.',
      cta: 'Move funds now',
      icon: Icons.speed_outlined,
    ),
    _CoachTip(
      title: 'Invite accountability',
      body: 'Create a swarm goal with two friends. Social goals finish 28% faster.',
      cta: 'Start a swarm',
      icon: Icons.groups_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Consumer<SavingsProvider>(
      builder: (context, savingsProvider, _) {
        final allGoalProducts = savingsProvider.currentProducts
            .where((p) => p.type == SavingsProductType.goalPot || p.type == SavingsProductType.groupGoal)
            .toList();
        
        // Filter by type
        final filteredProducts = allGoalProducts.where((p) {
          if (_filterType == 'individual') {
            return p.type == SavingsProductType.goalPot;
          } else if (_filterType == 'group') {
            return p.type == SavingsProductType.groupGoal;
          }
          return true; // 'all'
        }).toList();
        
        final goalProducts = filteredProducts
            .where((p) => p.type == SavingsProductType.goalPot)
            .cast<GoalPotProduct>()
            .toList();
        
        final groupGoals = filteredProducts
            .where((p) => p.type == SavingsProductType.groupGoal)
            .toList();

        return Scaffold(
          backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral50,
          appBar: GradientAppBar(
            title: 'Goal Hive',
            icon: Icons.flag_rounded,
            actions: [
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.brandPrimary, AppColors.brandMint],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.chat_bubble_outline,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const GoalChatScreen(),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const NotificationsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingActionButton(
                backgroundColor: AppColors.brandMint,
                foregroundColor: Colors.white,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const GoalTranslationScreen()),
                  ).then((result) {
                    if (result == true) {
                      _loadInvestmentGoals();
                    }
                  });
                },
                heroTag: 'ai_goal',
                child: const Icon(Icons.auto_awesome_rounded),
              ),
              const SizedBox(height: AppSpacing.sm),
              FloatingActionButton.extended(
                backgroundColor: AppColors.brandPrimary,
                foregroundColor: Colors.white,
                onPressed: () async {
                  final result = await Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const CreateGoalScreen()),
                  );
                  if (result == true || mounted) {
                    _loadInvestmentGoals();
                  }
                },
                heroTag: 'new_goal',
                icon: const Icon(Icons.add),
                label: const Text('New goal'),
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _GoalHero(
                    isDark: isDark,
                    goals: goalProducts,
                    onCoachPressed: () => _showGoalCoach(context, goalProducts),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  // Social Filter
                  _buildSocialFilter(isDark),
                  const SizedBox(height: AppSpacing.xl),
                  if (goalProducts.isEmpty && groupGoals.isEmpty && _investmentGoals.isEmpty)
                    _buildEmptyStateCard(isDark)
                  else ...[
                    if (_hasConflict) ...[
                      _buildConflictBanner(isDark),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    if (_fundingAdjustments.isNotEmpty) ...[
                      _buildFundingAdjustmentsCard(isDark),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    if (goalProducts.isNotEmpty)
                      _ActiveGoalsSection(
                        goals: goalProducts,
                        isDark: isDark,
                      ),
                    if (groupGoals.isNotEmpty) ...[
                      if (goalProducts.isNotEmpty) const SizedBox(height: AppSpacing.xxl),
                      _buildGroupGoalsSection(groupGoals, isDark),
                    ],
                    if (_investmentGoals.isNotEmpty) ...[
                      if (goalProducts.isNotEmpty || groupGoals.isNotEmpty) const SizedBox(height: AppSpacing.xxl),
                      _InvestmentGoalsSection(
                        goals: _investmentGoals,
                        isDark: isDark,
                        onRefresh: _loadInvestmentGoals,
                      ),
                    ],
                  ],
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    'Popular goal recipes',
                    style: AppTypography.titleLarge.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ..._goalTemplates.map(
                    (template) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _GoalTemplateCard(
                        template: template,
                        isDark: isDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    'Coach nudges',
                    style: AppTypography.titleLarge.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ..._coachTips.map(
                    (tip) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _CoachTipCard(tip: tip, isDark: isDark),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showGoalCoach(BuildContext context, List<GoalPotProduct> goals) {
    final totalTarget = goals.fold<double>(0, (sum, goal) => sum + goal.targetAmount);
    final totalBalance = goals.fold<double>(0, (sum, goal) => sum + goal.balance);
    final avgContribution = goals.isEmpty ? 0.0 : totalBalance / goals.length;
    final currencyFormatter = NumberFormat('#,###');
    final firstGoal = goals.isNotEmpty ? goals.first : null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        double desiredMonthly = avgContribution.clamp(50000, 300000).toDouble();
        int months = 12;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            final projected = desiredMonthly * months;
            final shortfall = (totalTarget - (totalBalance + projected)).clamp(0.0, double.infinity);

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
                left: AppSpacing.xl,
                right: AppSpacing.xl,
                top: AppSpacing.xl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Goal Coach',
                    style: AppTypography.titleLarge.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Bee analysed your active goals and drafted a habit stack to stay on track.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OriginCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Monthly deposit',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Slider(
                          min: 20000,
                          max: 500000,
                          divisions: 12,
                          value: desiredMonthly,
                          label: '₦${currencyFormatter.format(desiredMonthly.round())}',
                          onChanged: (value) {
                            setSheetState(() => desiredMonthly = value);
                          },
                        ),
                        Text(
                          '₦${currencyFormatter.format(desiredMonthly.round())}/month',
                          style: AppTypography.titleMedium.copyWith(
                            color: AppColors.brandPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Months to stay on track',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Slider(
                          min: 6,
                          max: 36,
                          divisions: 10,
                          value: months.toDouble(),
                          label: '$months months',
                          onChanged: (value) {
                            setSheetState(() => months = value.round());
                          },
                        ),
                        Text(
                          '$months months • ₦${currencyFormatter.format(projected.round())} added',
                          style: AppTypography.titleMedium.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OriginCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Projected shortfall',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          shortfall <= 0
                              ? 'You’re on track — great job!'
                              : '₦${currencyFormatter.format(shortfall.round())} remaining',
                          style: AppTypography.titleMedium.copyWith(
                            color: shortfall <= 0 ? AppColors.brandMint : AppColors.brandAmber,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          shortfall <= 0
                              ? 'Shift any surplus into Vaults for better yield.'
                              : 'Move ₦${currencyFormatter.format((shortfall / months).clamp(5000, 250000).round())} from FlexiSave each month.',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OriginButton(
                    text: 'Apply plan to new goal',
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const CreateGoalPotScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OriginButton(
                    text: firstGoal == null ? 'Open goal playbook' : 'Share insights with Bee',
                    isOutlined: true,
                    onPressed: () {
                      Navigator.of(context).pop();
                      final route = firstGoal == null
                          ? MaterialPageRoute(builder: (context) => const CreateGoalScreen())
                          : MaterialPageRoute(
                              builder: (context) => GoalPotDetailScreen(product: firstGoal),
                            );
                      Navigator.of(context).push(route);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyStateCard(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.neutral0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No active goals yet',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Kick off with a micro-goal. Even ₦50k/month builds a ₦3.2m cushion in 5 years.',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OriginButton(
            text: 'Create your first goal',
            onPressed: () async {
              final result = await Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const CreateGoalScreen()),
              );
              if (result == true || mounted) {
                _loadInvestmentGoals();
              }
            },
          ),
        ],
      ),
    );
  }
}

class _GoalHero extends StatelessWidget {
  final bool isDark;
  final List<GoalPotProduct> goals;
  final VoidCallback onCoachPressed;

  const _GoalHero({
    required this.isDark,
    required this.goals,
    required this.onCoachPressed,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat('#,###');
    final totalTarget = goals.fold<double>(0, (sum, goal) => sum + goal.targetAmount);
    final totalBalance = goals.fold<double>(0, (sum, goal) => sum + goal.balance);
    final progress = totalTarget == 0 ? 0.0 : (totalBalance / totalTarget).clamp(0.0, 1.0);
    final topGoal = goals.isNotEmpty ? goals.first : null;
    final deficit = totalTarget - totalBalance;
    final positiveDeficit = deficit <= 0 ? 0.0 : deficit;
    final monthlyTopUp = positiveDeficit == 0
        ? 0.0
        : (positiveDeficit / 6).clamp(5000, 200000).toDouble();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandPrimary.withValues(alpha: 0.25),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.auto_graph, color: Colors.white),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Goal Coach',
                        style: AppTypography.bodySmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        goals.isEmpty
                            ? 'Kick-start your first milestone with Bee.'
                            : 'Bee monitors ${goals.length} active goal${goals.length > 1 ? 's' : ''} and nudges you before you slip.',
                        style: AppTypography.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                OriginButton(
                  text: 'Run coach',
                  onPressed: onCoachPressed,
                  isFullWidth: false,
                  width: 140,
                  backgroundColor: Colors.white,
                  textColor: AppColors.brandPrimary,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                SizedBox(
                  width: 90,
                  height: 90,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 90,
                        height: 90,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 10,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      Text(
                        '${(progress * 100).clamp(0, 999).toStringAsFixed(0)}%',
                        style: AppTypography.titleLarge.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Goal velocity',
                        style: AppTypography.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₦${currencyFormatter.format(totalBalance.round())} / '
                        '₦${currencyFormatter.format(totalTarget.round())}',
                        style: AppTypography.titleLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        topGoal == null
                            ? 'Add a micro-goal to get Bee’s playbook.'
                            : positiveDeficit <= 0
                                ? 'Ahead of plan — lock ₦${currencyFormatter.format((totalBalance * 0.1).round())} into vaults.'
                                : 'Add ₦${currencyFormatter.format(monthlyTopUp.round())} monthly to stay on track.',
                        style: AppTypography.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveGoalsSection extends StatelessWidget {
  final List<GoalPotProduct> goals;
  final bool isDark;

  const _ActiveGoalsSection({
    required this.goals,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat('#,###');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Active goals (${goals.length})',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...goals.map((goal) {
          final progress = goal.targetAmount == 0
              ? 0.0
              : (goal.balance / goal.targetAmount).clamp(0.0, 1.0);
          final rawAmountLeft = goal.targetAmount - goal.balance;
          final amountLeft = rawAmountLeft <= 0 ? 0.0 : rawAmountLeft;
          final daysLeft = goal.targetDate?.difference(DateTime.now()).inDays ?? 0;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: OriginCard(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => GoalPotDetailScreen(product: goal),
                  ),
                );
              },
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 70,
                    height: 70,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 70,
                          height: 70,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 8,
                            backgroundColor: (isDark ? AppColors.darkBorder : AppColors.neutral100),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              progress > 0.7 ? AppColors.success : AppColors.brandPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${(progress * 100).toStringAsFixed(0)}%',
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.goalName,
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '₦${currencyFormatter.format(goal.balance)} saved · '
                          '₦${currencyFormatter.format(goal.targetAmount)} target',
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Icon(Icons.flag_rounded,
                                size: 16,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                daysLeft > 0
                                    ? '$daysLeft days left · ₦${currencyFormatter.format(amountLeft)} remaining'
                                    : 'Target reached — keep compounding!',
                                style: AppTypography.bodySmall.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OriginButton(
                            text: 'Manage goal',
                            width: 150,
                            isFullWidth: false,
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => GoalPotDetailScreen(product: goal),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _GoalTemplate {
  final IconData icon;
  final String title;
  final String description;
  final String exampleAmount;
  final GoalType? type;

  const _GoalTemplate({
    required this.icon,
    required this.title,
    required this.description,
    required this.exampleAmount,
    this.type,
  });
}

class _GoalTemplateCard extends StatelessWidget {
  final _GoalTemplate template;
  final bool isDark;

  const _GoalTemplateCard({
    required this.template,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return OriginCard(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => CreateGoalScreen(presetType: template.type),
          ),
        );
      },
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.brandPrimary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(template.icon, color: AppColors.brandPrimary, size: 28),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  template.title,
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  template.description,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Starter example: ${template.exampleAmount}',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.brandPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

class _CoachTip {
  final String title;
  final String body;
  final String cta;
  final IconData icon;

  const _CoachTip({
    required this.title,
    required this.body,
    required this.cta,
    required this.icon,
  });
}

class _CoachTipCard extends StatelessWidget {
  final _CoachTip tip;
  final bool isDark;

  const _CoachTipCard({
    required this.tip,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: AppColors.brandMint.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(tip.icon, color: AppColors.brandMint),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  tip.title,
                  style: AppTypography.titleSmall.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            tip.body,
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextButton(
            onPressed: () {
              // Handle coach tip actions
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(tip.cta),
                  backgroundColor: AppColors.brandPrimary,
                ),
              );
            },
            child: Text(
              tip.cta,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.brandPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Investment Goals Section - Displays Goal items (investment goals)
class _InvestmentGoalsSection extends StatelessWidget {
  final List<Goal> goals;
  final bool isDark;
  final VoidCallback onRefresh;

  const _InvestmentGoalsSection({
    required this.goals,
    required this.isDark,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat('#,##0.00');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Investment Goals (${goals.length})',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...goals.map((goal) {
          final progress = goal.progress;
          final remaining = goal.targetAmount - goal.currentAmount;
          final daysRemaining = goal.daysRemaining;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: OriginCard(
              onTap: () async {
                final result = await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => GoalDetailScreen(goal: goal),
                  ),
                );
                if (result == true) {
                  // Goal was deleted, refresh list
                  onRefresh();
                } else {
                  // Goal was updated, refresh list
                  onRefresh();
                }
              },
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: AppColors.brandPrimary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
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
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '₦${currencyFormatter.format(goal.currentAmount)} saved · '
                          '₦${currencyFormatter.format(goal.targetAmount)} target',
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Icon(Icons.flag_rounded,
                                size: 16,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                daysRemaining > 0
                                    ? '$daysRemaining days left · ₦${currencyFormatter.format(remaining)} remaining'
                                    : 'Target reached!',
                                style: AppTypography.bodySmall.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        LinearProgressIndicator(
                          value: progress,
                          backgroundColor: isDark ? AppColors.darkBorder : AppColors.neutral100,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            progress > 0.7 ? AppColors.success : AppColors.brandPrimary,
                          ),
                          minHeight: 4,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

  Widget _buildSocialFilter(bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _buildFilterChip('All', 'all', isDark),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _buildFilterChip('Individual', 'individual', isDark),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _buildFilterChip('Group', 'group', isDark),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String value, bool isDark) {
    final isSelected = _filterType == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _filterType = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.brandPrimary.withOpacity(0.15)
              : (isDark ? AppColors.darkSurface : AppColors.surfaceHigh),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.brandPrimary
                : (isDark ? AppColors.darkBorder : AppColors.borderLight),
            width: isSelected ? 2 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTypography.bodyMedium.copyWith(
            color: isSelected
                ? AppColors.brandPrimary
                : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildGroupGoalsSection(List<SavingsProduct> groupGoals, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Group Goals',
              style: AppTypography.titleMedium.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const GroupGoalsListScreen(),
                  ),
                );
              },
              child: Text(
                'View All',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.brandPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (groupGoals.isEmpty)
          OriginCard(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const GroupGoalsListScreen(),
                ),
              );
            },
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF9B59B6).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.groups_rounded, color: Color(0xFF9B59B6), size: 24),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Start a Group Goal',
                        style: AppTypography.titleSmall.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Save together with friends and family',
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              ],
            ),
          )
        else
          ...groupGoals.take(3).map((goal) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: OriginCard(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => GroupGoalDetailScreen(
                      product: goal as GroupGoalProduct,
                    ),
                  ),
                );
              },
              child: ListTile(
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF9B59B6).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.groups_rounded, color: Color(0xFF9B59B6), size: 24),
                ),
                title: Text(
                  goal.metadata['goalName'] as String? ?? 'Group Goal',
                  style: AppTypography.titleSmall.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '₦${NumberFormat('#,###').format(goal.balance)}',
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              ),
            ),
          )).toList(),
        if (groupGoals.length > 3)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const GroupGoalsListScreen(),
                  ),
                );
              },
              child: Text(
                'View ${groupGoals.length - 3} more group goals',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.brandPrimary,
                ),
              ),
            ),
          ),
      ],
    );
  }
