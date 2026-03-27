import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/models/load_state.dart';
import '../../../core/providers/savings_provider.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/skeleton_loader.dart';
import '../../../widgets/empty_state.dart' as widgets;
import '../../../widgets/gradient_app_bar.dart';
import '../models/savings_product.dart';
import '../widgets/savings_card.dart';
import '../widgets/progress_ring.dart';
import '../widgets/allocation_pie_chart.dart';
import '../widgets/savings_chart.dart';
import '../widgets/comparison_bar_chart.dart';
import '../widgets/large_icon_button.dart';
import '../widgets/visual_timeline.dart';
import '../widgets/product_icon.dart';
import '../widgets/product_card.dart';
import '../widgets/ai_recommendation_card.dart';
import '../widgets/rebalancing_suggestion_card.dart';
import '../services/ai_savings_recommendation_service.dart';
import '../services/savings_rebalancing_service.dart';
import 'product_detail_screen.dart';
import 'flexisave_detail_screen.dart';
import 'goal_pot_detail_screen.dart';
import 'vault_detail_screen.dart';
import 'smartsave_detail_screen.dart';
import 'savvydollar_detail_screen.dart';
import 'goldnest_detail_screen.dart';
import 'group_goal_detail_screen.dart';
import 'autoround_detail_screen.dart';
import 'challenge_detail_screen.dart';
import 'challenge_save_screen.dart';
import 'mudarabah_detail_screen.dart';
import 'savings_analytics_screen.dart';
import 'create_goal_pot_screen.dart';
import 'rebalancing_suggestions_screen.dart';
import 'create_vault_screen.dart';
import 'transaction_chat_screen.dart';
import 'savings_chat_screen.dart';
import '../../behavioral_intervention/screens/intervention_screen.dart';
import '../../behavioral_intervention/models/intervention.dart';
import '../services/investment_escalator_service.dart';
import '../../budget/screens/budget_hub_screen.dart';
import '../../debt/screens/debt_hub_screen.dart';
import '../../portfolio/screens/portfolio_screen.dart';
import '../../portfolio/screens/portfolio_builder_screen.dart';
import 'fx_gold_routing_screen.dart';

/// Savings Home Screen - Premium Redesign
/// Matches Portfolio screen's premium aesthetic with OriginCard, proper spacing, and animations
class SavingsHomeScreen extends StatefulWidget {
  const SavingsHomeScreen({super.key});

  @override
  State<SavingsHomeScreen> createState() => _SavingsHomeScreenState();
}

class _SavingsHomeScreenState extends State<SavingsHomeScreen> {
  final InvestmentEscalatorService _escalatorService = InvestmentEscalatorService();
  bool _smartSaveEnabled = true;
  int _smartSavePaceIndex = 1;
  double _selectedVaultDuration = 90;
  double _vaultAmountInput = 200000;
  double _fxAmountInput = 500;
  dynamic _escalationCheck;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }

  Future<void> _initializeData() async {
    final provider = context.read<SavingsProvider>();
    // Load products (will auto-seed demo data if empty)
    await provider.loadProducts();
    await provider.loadTotalSavings();
    await provider.loadTransactions(limit: 10);
  }

  Future<void> _refreshData() async {
    final provider = context.read<SavingsProvider>();
    HapticFeedbackService.medium();
    await provider.loadProducts(forceRefresh: true);
    await provider.loadTotalSavings();
    await provider.loadTransactions(limit: 10);
    _checkEscalation();
  }

  Future<void> _checkEscalation() async {
    try {
      final check = await _escalatorService.checkEscalation();
      if (mounted) {
        setState(() {
          _escalationCheck = check;
        });
      }
    } catch (e) {
      // Skip if check fails
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<SavingsProvider>();

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: _buildAppBar(isDark),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.brandPrimary,
          onRefresh: _refreshData,
          child: _buildBody(provider, isDark),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDark) {
    return GradientAppBar(
      title: 'Savings',
      icon: Icons.savings_rounded,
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
                builder: (context) => const SavingsChatScreen(),
              ),
            );
          },
        ),
      ],
      // Money Flow removed per user request
    );
  }

  Widget _buildBody(SavingsProvider provider, bool isDark) {
    final productsState = provider.productsState;

    if (productsState is LoadingState) {
      return _buildLoadingState(isDark);
    }

    if (productsState is ErrorState<List<SavingsProduct>>) {
      return _buildErrorState(productsState, isDark);
    }

    if (productsState is EmptyState) {
      return _buildEmptyState(isDark);
    }

    final products = provider.currentProducts;
    final totalSavings =
        products.fold<double>(0, (sum, product) => sum + product.balance);

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.lg),

          // Total Savings Card - Premium Design
          _buildTotalSavingsCard(products, isDark),
          
          // Investment Escalation CTA
          if (_escalationCheck != null && 
              _escalationCheck.shouldEscalate &&
              _escalationCheck.threshold != null) ...[
            const SizedBox(height: AppSpacing.lg),
            _buildEscalationCTA(_escalationCheck, isDark),
          ],
          const SizedBox(height: AppSpacing.lg),

          // Savings Trend Chart
          _buildSavingsTrendChart(products, isDark),
          const SizedBox(height: AppSpacing.lg),

          // Allocation Overview
          _buildAllocationOverview(products, totalSavings, isDark),
          const SizedBox(height: AppSpacing.lg),

          // AI + Product Playbook + Real modules
          _buildAICommandCenter(provider, products, isDark),
          const SizedBox(height: AppSpacing.lg),
          _buildSmartSaveModule(products, isDark),
          const SizedBox(height: AppSpacing.lg),
          _buildVaultModule(products, isDark),
          const SizedBox(height: AppSpacing.lg),
          _buildSavvyDollarModule(products, isDark),
          const SizedBox(height: AppSpacing.lg),
          _buildBudgetModule(isDark),
          const SizedBox(height: AppSpacing.lg),

          // Products Section (actual balances)
          _buildProductsSection(products, isDark),
          const SizedBox(height: AppSpacing.lg),

          // Behavioral Finance Layer (with visuals)
          _buildBehavioralLayer(provider, isDark),
          const SizedBox(height: AppSpacing.lg),

          // FX/Gold Routing Quick Action
          _buildFXGoldRoutingCard(isDark),
          const SizedBox(height: AppSpacing.lg),

          // Active Goals Section
          _buildActiveGoalsSection(products, isDark),
          const SizedBox(height: AppSpacing.lg),

          // Recent Activity Section
          _buildRecentActivitySection(provider, isDark),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildLoadingState(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.lg),
          const SkeletonLoader.card(height: 120),
          const SizedBox(height: AppSpacing.lg),
          const SkeletonLoader.textLine(width: 100, height: 24),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 5,
              itemBuilder: (context, index) => const Padding(
                padding: EdgeInsets.only(right: AppSpacing.md),
                child: SkeletonLoader(width: 96, height: 96),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(ErrorState<List<SavingsProduct>> errorState, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: widgets.EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Unable to Load Savings',
          message: errorState.message,
          actionLabel: 'Try Again',
          onAction: () => context.read<SavingsProvider>().loadProducts(forceRefresh: true),
          iconColor: AppColors.error,
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: widgets.EmptyState(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Start Your Savings Journey',
          message: 'Create your first savings product to begin building your financial future. Choose from instant access, goal-based, or locked savings options.',
          actionLabel: 'Create Savings Product',
          onAction: () {
            // Navigate to product creation screen
            // This will be implemented when product creation UI is added
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Product creation coming soon'),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTotalSavingsCard(List<SavingsProduct> products, bool isDark) {
    final totalSavings =
        products.fold<double>(0, (sum, product) => sum + product.balance);
    final productCount = products.length;
    final productLabel =
        productCount == 1 ? '1 product' : '$productCount products';

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Savings',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceHigh)
                      .withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.borderLight,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.account_balance_wallet,
                      size: 12,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      productLabel,
                      style: AppTypography.labelSmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '₦${_formatCurrency(totalSavings)}',
            style: AppTypography.displayLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavingsTrendChart(List<SavingsProduct> products, bool isDark) {
    final totalSavings = products.fold<double>(0, (sum, p) => sum + p.balance);
    if (totalSavings <= 0) {
      final zeroTrend = List<double>.filled(30, 0);
      return OriginCard(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: SavingsChart(
          data: zeroTrend,
          title: 'Total Savings Trend',
          valueLabel: '₦0',
          lineColor: AppColors.success,
        ),
      );
    }

    final startValue = totalSavings * 0.55;
    final steps = 30;
    final increment = steps <= 1 ? 0 : (totalSavings - startValue) / (steps - 1);
    final trendData = List<double>.generate(steps, (index) {
      final noise = math.sin(index / 2) * (totalSavings * 0.02);
      final value = startValue + (increment * index) + noise;
      return value.clamp(0, totalSavings * 1.05);
    });
    trendData[steps - 1] = totalSavings;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: SavingsChart(
        data: trendData,
        title: 'Total Savings Trend',
        valueLabel: '₦${_formatCurrency(totalSavings)}',
        lineColor: AppColors.success,
        selectedTimeIndex: 5,
        onTimeSelected: (index) {
          // TODO: Filter data based on time selection
        },
      ),
    );
  }

  Widget _buildAllocationOverview(List<SavingsProduct> products, double totalSavings, bool isDark) {
    if (products.isEmpty || totalSavings == 0) {
      return const SizedBox.shrink();
    }

    // Group by product type and sum balances
    final allocationMap = <String, double>{};
    for (final product in products) {
      final name = product.getSummary().productName;
      allocationMap[name] = (allocationMap[name] ?? 0) + product.balance;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Savings Allocation',
              style: AppTypography.titleMedium.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const SavingsAnalyticsScreen(),
                  ),
                );
              },
              child: Text(
                'See All',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.brandPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        OriginCard(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: AllocationPieChart(
            allocations: allocationMap,
            totalAmount: totalSavings,
          ),
        ),
      ],
    );
  }

  Widget _buildAICommandCenter(
    SavingsProvider provider,
    List<SavingsProduct> products,
    bool isDark,
  ) {
    final totalSavings =
        products.fold<double>(0, (sum, product) => sum + product.balance);
    final flexiBalance = products
        .where((p) => p.type == SavingsProductType.flexisave)
        .fold<double>(0, (sum, p) => sum + p.balance);
    final recommendationAmount =
        (flexiBalance * 0.12).clamp(10000, 250000).toDouble();

    final recommendation = SavingsRecommendation(
      productType: flexiBalance > 200000
          ? SavingsProductType.vault
          : SavingsProductType.goalPot,
      suggestedAmount: recommendationAmount,
      rationale:
          'You have ₦${_formatCurrency(flexiBalance)} sitting in FlexiSave. Redirect ₦${_formatCurrency(recommendationAmount)} into a target pot to keep momentum without killing liquidity.',
      confidence: 0.82,
    );

    final GoalPotProduct? atRiskGoal = _findGoalAtRisk(products);
    final bool hasRisk = atRiskGoal != null;

    final double lockedBalance = products
        .where((p) => p.type == SavingsProductType.vault)
        .fold<double>(0, (sum, p) => sum + p.balance);
    final double targetVaultMove =
        (flexiBalance * 0.25).clamp(50000, flexiBalance);

    return Column(
      children: [
        AIRecommendationCard(
          recommendation: recommendation,
          onApply: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const CreateGoalPotScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),
        OriginCard(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.brandAmber.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.brandAmber,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: hasRisk
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Goal Shortfall Predictor',
                            style: AppTypography.titleMedium.copyWith(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${atRiskGoal!.goalName} will miss target by ₦${_formatCurrency((atRiskGoal.targetAmount - atRiskGoal.balance).clamp(0, double.infinity))} in ${atRiskGoal.targetDate.difference(DateTime.now()).inDays} days. Increase auto-save by ₦${_formatCurrency(((atRiskGoal.targetAmount - atRiskGoal.balance) / 4).clamp(5000, 500000))} weekly to stay on track.',
                            style: AppTypography.bodyMedium.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              Chip(
                                backgroundColor:
                                    AppColors.brandAmber.withOpacity(0.12),
                                label: Text(
                                  'Forecast ${atRiskGoal.targetDate.difference(DateTime.now()).inDays} days ahead',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.brandAmber,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Chip(
                                backgroundColor:
                                    AppColors.brandPrimary.withOpacity(0.12),
                                label: Text(
                                  'Signals from cash flow + history',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.brandPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OriginButton(
                              text: 'Boost Plan',
                              width: 150,
                              isFullWidth: false,
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const CreateGoalPotScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      )
                    : Text(
                        'All goals are on pace. Bee will notify you proactively if progress drifts.',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        RebalancingSuggestionCard(
          suggestion: RebalancingSuggestion(
            type: RebalancingType.savingsToVault,
            fromProduct: SavingsProductType.flexisave.name,
            toProduct: SavingsProductType.vault.name,
            amount: targetVaultMove,
            rationale:
                'Lock ₦${_formatCurrency(targetVaultMove)} for 90 days to add +2.4% APY while keeping ₦${_formatCurrency(flexiBalance - targetVaultMove)} liquid.',
            expectedBenefit: 0.024,
          ),
          onApply: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) =>
                    const RebalancingSuggestionsScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),
        OriginCard(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.brandPrimary.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.autorenew_rounded,
                      color: AppColors.brandPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Auto-Rebalancing Suggestions',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Vaults currently hold ₦${_formatCurrency(lockedBalance)}. Bee keeps yield vs liquidity balanced by only nudging transfers when buffers stay above ₦${_formatCurrency(flexiBalance * 0.5)}.',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  Chip(
                    label: const Text('Manual approval required'),
                    backgroundColor:
                        AppColors.brandPrimary.withOpacity(0.12),
                    labelStyle: AppTypography.bodySmall.copyWith(
                      color: AppColors.brandPrimary,
                    ),
                  ),
                  Chip(
                    label: const Text('Watches income volatility'),
                    backgroundColor:
                        AppColors.brandMint.withOpacity(0.12),
                    labelStyle: AppTypography.bodySmall.copyWith(
                      color: AppColors.brandMint,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSmartSaveModule(List<SavingsProduct> products, bool isDark) {
    final SmartSaveProduct? smartSave =
        _findProductOfType<SmartSaveProduct>(products, SavingsProductType.smartsave);
    final SmartSaveProduct displaySmartSave =
        smartSave ?? _createPlaceholderProduct(SavingsProductType.smartsave) as SmartSaveProduct;
    final double currentBalance = displaySmartSave.balance;
    final List<String> paceLabels = ['Low', 'Med', 'High'];
    final List<double> weeklyTargets = [5000, 15000, 30000];
    final double target = weeklyTargets[_smartSavePaceIndex];
    final DateTime nextSaveDate =
        DateTime.now().add(Duration(days: 2 + _smartSavePaceIndex));

    final trendData = List<double>.generate(
      6,
      (index) => (target * (0.6 + index * 0.08)) +
          (_smartSaveEnabled ? index * 500 : index * 200),
    );

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProductIcon(
                type: SavingsProductType.smartsave,
                size: 44,
                color: const Color(0xFF9B59B6),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SmartSave Automation',
                      style: AppTypography.titleMedium.copyWith(
                        color:
                            isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      _smartSaveEnabled
                          ? 'Bee is auto-saving every time it sees safe cash windows.'
                          : 'Automation paused — tap to re-enable.',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _smartSaveEnabled,
                onChanged: (value) {
                  setState(() => _smartSaveEnabled = value);
                },
                activeColor: AppColors.brandPrimary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: List.generate(paceLabels.length, (index) {
              final selected = _smartSavePaceIndex == index;
              return ChoiceChip(
                label: Text(paceLabels[index]),
                selected: selected,
                onSelected: (value) {
                  if (value) {
                    setState(() => _smartSavePaceIndex = index);
                  }
                },
              );
            }),
          ),
          SavingsChart(
            data: trendData,
            title: 'Weekly auto-saves',
            valueLabel: '₦${_formatCurrency(trendData.last)} this week',
            lineColor: AppColors.brandPrimary,
            selectedTimeIndex: 2,
            onTimeSelected: (_) {},
            height: 220,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.start,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              SizedBox(
                width: 140,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Balance',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      '₦${_formatCurrency(currentBalance)}',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 160,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Next auto-save',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      DateFormat('EEE, MMM d').format(nextSaveDate),
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              OriginButton(
                text: 'Edit Rules',
                width: 130,
                isFullWidth: false,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => SmartSaveDetailScreen(
                        product: displaySmartSave,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVaultModule(List<SavingsProduct> products, bool isDark) {
    final vaults = products
        .where((p) => p.type == SavingsProductType.vault)
        .cast<VaultProduct>()
        .toList();
    final double locked =
        vaults.where((v) => v.status == SavingsProductStatus.locked).fold<double>(
              0,
              (sum, v) => sum + v.balance,
            );
    final double matured = vaults
        .where((v) => v.status != SavingsProductStatus.locked)
        .fold<double>(0, (sum, v) => sum + v.balance);
    final double flexiBalance = products
        .where((p) => p.type == SavingsProductType.flexisave)
        .fold<double>(0, (sum, p) => sum + p.balance);
    final double maxLockable = math.max(flexiBalance, 300000);
    final double projectedRate =
        _vaultRateForDuration(_selectedVaultDuration.toInt());
    final double maxAmount =
        maxLockable == 0 ? 500000 : maxLockable;
    final double normalizedAmount =
        _vaultAmountInput.clamp(50000, maxAmount);
    final double projectedReturn =
        normalizedAmount * (projectedRate / 365) * _selectedVaultDuration;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProductIcon(
                type: SavingsProductType.vault,
                size: 44,
                color: const Color(0xFFFFB347),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Vault Ladder',
                    style: AppTypography.titleMedium.copyWith(
                      color:
                          isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Locked ₦${_formatCurrency(locked)} • Matured ₦${_formatCurrency(matured)}',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Select lock duration',
            style: AppTypography.bodySmall.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
          Slider(
            value: _selectedVaultDuration,
            min: 30,
            max: 360,
            divisions: 4,
            label: '${_selectedVaultDuration.toInt()} days',
            onChanged: (value) {
              setState(() => _selectedVaultDuration = value);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Lock amount: ₦${_formatCurrency(normalizedAmount)}',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.textPrimary,
            ),
          ),
          Slider(
            value: normalizedAmount,
            min: 50000,
            max: maxAmount,
            divisions: 10,
            label: '₦${_formatCurrency(normalizedAmount)}',
            onChanged: (value) {
              setState(() => _vaultAmountInput = value);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Projected APY',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${(projectedRate * 100).toStringAsFixed(1)}%',
                    style: AppTypography.titleMedium.copyWith(
                      color: AppColors.brandPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Projected return',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '₦${_formatCurrency(projectedReturn)}',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          OriginButton(
            text: 'Lock Funds',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => CreateVaultScreen(
                    initialAmount: normalizedAmount,
                    initialDuration: _selectedVaultDuration.toInt(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSavvyDollarModule(List<SavingsProduct> products, bool isDark) {
    final SavvyDollarProduct? savvy =
        _findProductOfType<SavvyDollarProduct>(products, SavingsProductType.savvydollar);
    final SavvyDollarProduct displaySavvy =
        savvy ?? _createPlaceholderProduct(SavingsProductType.savvydollar) as SavvyDollarProduct;
    final double fxRate =
        (displaySavvy.metadata['fxRate'] as num?)?.toDouble() ?? 1300;
    final double usdBalance = displaySavvy.balance;
    final double ngnValue = usdBalance * fxRate;
    final List<double> fxTrend = List<double>.generate(
      10,
      (index) => fxRate + math.sin(index / 2) * 25 + index * 2,
    );
    final double normalizedFxAmount = _fxAmountInput.clamp(100, 2000);

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProductIcon(
                type: SavingsProductType.savvydollar,
                size: 44,
                color: const Color(0xFF2ECC71),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SavvyDollar FX Hedge',
                    style: AppTypography.titleMedium.copyWith(
                      color:
                          isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '₦${_formatCurrency(ngnValue)} · \$${usdBalance.toStringAsFixed(2)}',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SavingsChart(
            height: 150,
            data: fxTrend,
            title: 'USD/NGN trend',
            valueLabel: '₦${fxRate.toStringAsFixed(0)} • mid-market',
            lineColor: AppColors.brandMint,
            selectedTimeIndex: 2,
            onTimeSelected: (_) {},
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Convert NGN to USD',
            style: AppTypography.bodySmall.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
          Slider(
            value: normalizedFxAmount,
            min: 100,
            max: 2000,
            divisions: 19,
            label: '\$${normalizedFxAmount.toStringAsFixed(0)}',
            onChanged: (value) {
              setState(() => _fxAmountInput = value);
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'You pay',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '₦${_formatCurrency(normalizedFxAmount * fxRate)}',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'You get',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '\$${normalizedFxAmount.toStringAsFixed(0)}',
                    style: AppTypography.titleMedium.copyWith(
                      color: AppColors.brandMint,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              OriginButton(
                text: 'Convert Now',
                width: 150,
                isFullWidth: false,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => SavvyDollarDetailScreen(
                        product: displaySavvy,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetModule(bool isDark) {
    return OriginCard(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const BudgetHubScreen()),
        );
      },
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Budget',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Manage envelopes and obligations',
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildDebtModule(bool isDark) {
    return OriginCard(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const DebtHubScreen()),
        );
      },
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.brandMint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.account_balance_rounded,
              color: AppColors.brandMint,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Debt',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Manage and track debts',
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildProductsSection(List<SavingsProduct> products, bool isDark) {
    // Show all products that exist, sorted by balance (highest first)
    final sortedProducts = List<SavingsProduct>.from(products)
      ..sort((a, b) => b.balance.compareTo(a.balance));

    if (sortedProducts.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'All Products',
              style: AppTypography.titleMedium.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${sortedProducts.length} products',
              style: AppTypography.bodySmall.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        // Grid of product cards - 2 columns
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.3,
            crossAxisSpacing: AppSpacing.md,
            mainAxisSpacing: AppSpacing.md,
          ),
          itemCount: sortedProducts.length,
          itemBuilder: (context, index) {
            final product = sortedProducts[index];
            return ProductCard(
              product: product,
              onTap: () => _navigateToProduct(product),
            );
          },
        ),
      ],
    );
  }

  Widget _buildActiveGoalsSection(List<SavingsProduct> products, bool isDark) {
    final goalPots = products
        .where((p) => p.type == SavingsProductType.goalPot)
        .cast<GoalPotProduct>()
        .toList();

    if (goalPots.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Active Goals',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 220,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: goalPots.length,
            itemBuilder: (context, index) {
              final goal = goalPots[index];
              final summary = goal.getSummary();

              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.lg),
                child: GestureDetector(
                  onTap: () => _navigateToProduct(goal),
                  child: SizedBox(
                    width: 200,
                    child: Column(
                      children: [
                        ProgressRing(
                          progress: goal.progress,
                          size: 200,
                          progressColor: summary.color,
                          centerChild: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ProductIcon(
                                type: summary.type,
                                size: 48,
                                showBackground: false,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '${(goal.progress * 100).toStringAsFixed(0)}%',
                                style: AppTypography.titleMedium.copyWith(
                                  color: summary.color,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          goal.goalName,
                          style: AppTypography.bodyMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: null,
                          overflow: TextOverflow.visible,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRecentActivitySection(SavingsProvider provider, bool isDark) {
    final transactions = provider.currentTransactions.take(5).toList();

    if (transactions.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Activity',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OriginCard(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Center(
              child: Text(
                'No recent activity',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      );
    }

    final activities = transactions.map((t) {
      final amount = (t['amount'] as num?)?.toDouble() ?? 0.0;
      final type = t['type'] as String? ?? 'deposit';
      final productId = t['productId'] as String? ?? '';
      final product = provider.currentProducts.firstWhere(
        (p) => p.id == productId,
        orElse: () => _createPlaceholderProduct(SavingsProductType.flexisave),
      );
      final summary = product.getSummary();

      return TimelineItem(
        productType: summary.type,
        amount: type == 'deposit' ? '+₦${_formatCurrency(amount)}' : '-₦${_formatCurrency(amount)}',
        label: summary.productName,
        color: type == 'deposit' ? AppColors.success : AppColors.error,
        trailingIcon: type == 'deposit' ? Icons.arrow_upward : Icons.arrow_downward,
      );
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Activity',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OriginCard(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: VisualTimeline(items: activities),
        ),
      ],
    );
  }

  GoalPotProduct? _findGoalAtRisk(List<SavingsProduct> products) {
    GoalPotProduct? atRisk;
    double lowestBuffer = 1;

    for (final product in products) {
      if (product is GoalPotProduct) {
        final daysLeft = product.targetDate.difference(DateTime.now()).inDays;
        if (daysLeft <= 0) continue;
        final buffer = product.progress;
        if (buffer < 0.9 && buffer < lowestBuffer) {
          lowestBuffer = buffer;
          atRisk = product;
        }
      }
    }
    return atRisk;
  }

  T? _findProductOfType<T extends SavingsProduct>(
    List<SavingsProduct> products,
    SavingsProductType type,
  ) {
    for (final product in products) {
      if (product.type == type) {
        return product as T;
      }
    }
    return null;
  }

  double _vaultRateForDuration(int days) {
    if (days >= 360) return 0.12;
    if (days >= 180) return 0.10;
    if (days >= 120) return 0.09;
    if (days >= 60) return 0.07;
    return 0.05;
  }

  Color _getProductColor(SavingsProductType type) {
    switch (type) {
      case SavingsProductType.flexisave:
        return const Color(0xFF4A90E2);
      case SavingsProductType.goalPot:
        return const Color(0xFF50C878);
      case SavingsProductType.vault:
        return const Color(0xFFFFB347);
      case SavingsProductType.smartsave:
        return const Color(0xFF9B59B6);
      case SavingsProductType.savvydollar:
        return const Color(0xFF2ECC71);
      case SavingsProductType.goldnest:
        return const Color(0xFFFFD700);
      case SavingsProductType.groupGoal:
        return const Color(0xFF7F8CFF);
      case SavingsProductType.autoround:
        return const Color(0xFF16A085);
      case SavingsProductType.challenge:
        return const Color(0xFFE74C3C);
      case SavingsProductType.mudarabah:
        return const Color(0xFF0FBF9F);
    }
  }

  SavingsProduct _createPlaceholderProduct(SavingsProductType type) {
    switch (type) {
      case SavingsProductType.flexisave:
        return FlexiSaveProduct(
          id: 'placeholder-flexisave',
          userId: '',
          balance: 0.0,
          createdAt: DateTime.now(),
        );
      case SavingsProductType.goalPot:
        return GoalPotProduct(
          id: 'placeholder-goalpot',
          userId: '',
          balance: 0.0,
          goalName: 'New Goal',
          targetAmount: 100000.0,
          targetDate: DateTime.now().add(const Duration(days: 365)),
          createdAt: DateTime.now(),
        );
      case SavingsProductType.vault:
        return VaultProduct(
          id: 'placeholder-vault',
          userId: '',
          balance: 0.0,
          lockDurationDays: 30,
          earlyBreakPenalty: 0.02,
          interestRate: 0.10,
          createdAt: DateTime.now(),
          maturityDate: DateTime.now().add(const Duration(days: 30)),
        );
      case SavingsProductType.smartsave:
        return SmartSaveProduct(
          id: 'placeholder-smartsave',
          userId: '',
          balance: 0.0,
          createdAt: DateTime.now(),
        );
      case SavingsProductType.savvydollar:
        return SavvyDollarProduct(
          id: 'placeholder-savvydollar',
          userId: '',
          balance: 0.0,
          createdAt: DateTime.now(),
        );
      case SavingsProductType.goldnest:
        return GoldNestProduct(
          id: 'placeholder-goldnest',
          userId: '',
          balance: 0.0,
          createdAt: DateTime.now(),
        );
      case SavingsProductType.groupGoal:
        return GroupGoalProduct(
          id: 'placeholder-groupgoal',
          userId: '',
          balance: 0.0,
          createdAt: DateTime.now(),
        );
      case SavingsProductType.autoround:
        return AutoRoundProduct(
          id: 'placeholder-autoround',
          userId: '',
          balance: 0.0,
          createdAt: DateTime.now(),
        );
      case SavingsProductType.challenge:
        return ChallengeSaveProduct(
          id: 'placeholder-challenge',
          userId: '',
          balance: 0.0,
          createdAt: DateTime.now(),
        );
      case SavingsProductType.mudarabah:
        return MudarabahProduct(
          id: 'placeholder-mudarabah',
          userId: '',
          balance: 0.0,
          createdAt: DateTime.now(),
        );
    }
  }

  Widget _buildBehavioralLayer(SavingsProvider provider, bool isDark) {
    final transactions = provider.currentTransactions;
    final emotionBuckets = _buildEmotionBuckets(transactions);
    final sampleReceipt = transactions.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Behavioral Finance Layer',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Nahl combines emotion, story and automation to keep you disciplined.',
          style: AppTypography.bodyMedium.copyWith(
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            SizedBox(
              width: 320,
              child: OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Emotional Spending Map',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ...emotionBuckets.entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  entry.key,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${entry.value.toStringAsFixed(0)}%',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.brandAmber,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              value: entry.value / 100,
                              backgroundColor: isDark
                                  ? AppColors.darkBorder
                                  : AppColors.borderLight,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.brandAmber,
                              ),
                              minHeight: 6,
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: AppSpacing.sm),
                    OriginButton(
                      text: 'Review nudges',
                      width: 160,
                      isFullWidth: false,
                      onPressed: () {
                        // Navigate to behavioral interventions or nudges screen
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => InterventionScreen(
                              intervention: Intervention(
                                id: 'savings_nudges_${DateTime.now().millisecondsSinceEpoch}',
                                trigger: InterventionTrigger.budgetViolation,
                                type: InterventionType.educationalContent,
                                title: 'Savings Nudges & Interventions',
                                message: 'Review your savings behavior interventions and nudges to help you stay on track with your financial goals.',
                                recommendation: 'Take time to review the personalized nudges designed to help you save more effectively.',
                                createdAt: DateTime.now(),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 320,
              child: OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Conversational Transactions',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurface
                            : AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: AppColors.brandPrimary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'You · “Bee, send ₦10k to Bolu for rent.”',
                              style: AppTypography.bodySmall.copyWith(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurfaceElevated
                                  : AppColors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Bee · “This keeps your rent goal 85% funded. Confirm?”',
                              style: AppTypography.bodySmall.copyWith(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OriginButton(
                      text: 'Talk to Bee',
                      width: 150,
                      isFullWidth: false,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                const TransactionChatScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 320,
              child: OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'QuickSplit & Receipts',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Bee detects shared rides/meals and drafts split requests instantly.',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (sampleReceipt.isNotEmpty)
                      ...sampleReceipt.map(
                        (receipt) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.brandPrimary.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.receipt_long,
                              color: AppColors.brandPrimary,
                            ),
                          ),
                          title: Text(
                            receipt['merchant'] as String? ?? 'Merchant',
                            style: AppTypography.bodyMedium.copyWith(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                    '${receipt['category'] ?? 'General'} • ₦${_formatCurrency((((receipt['amount'] as num?) ?? 0).abs()).toDouble())}',
                            style: AppTypography.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                          trailing: Icon(
                            Icons.arrow_forward_ios,
                            size: 14,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      )
                    else
                      Text(
                        'Your next receipt will appear here with emotion + location tags.',
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Map<String, double> _buildEmotionBuckets(List<Map<String, dynamic>> transactions) {
    if (transactions.isEmpty) {
      return {
        'Calm & planned': 60,
        'Treat yourself': 25,
        'Stress buys': 15,
      };
    }

    final buckets = <String, double>{};
    double total = 0;

    for (final tx in transactions) {
      final amount = (tx['amount'] as num?)?.toDouble().abs() ?? 0.0;
      final emotion = (tx['emotion'] as String?) ??
          ((tx['category'] as String?)?.contains('food') == true
              ? 'Comfort'
              : (tx['type'] == 'withdraw' ? 'Impulse' : 'Calm'));
      buckets[emotion] = (buckets[emotion] ?? 0) + amount;
      total += amount;
    }

    if (total == 0) total = 1;
    return buckets.map((key, value) => MapEntry(key, (value / total) * 100));
  }

  void _navigateToProduct(SavingsProduct product) {
    // Navigate to product-specific detail screen
    switch (product.type) {
      case SavingsProductType.flexisave:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => FlexiSaveDetailScreen(
              product: product as FlexiSaveProduct,
            ),
          ),
        );
        break;
      case SavingsProductType.goalPot:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => GoalPotDetailScreen(
              product: product as GoalPotProduct,
            ),
          ),
        );
        break;
      case SavingsProductType.vault:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => VaultDetailScreen(
              product: product as VaultProduct,
            ),
          ),
        );
        break;
      case SavingsProductType.smartsave:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => SmartSaveDetailScreen(
              product: product as SmartSaveProduct,
            ),
          ),
        );
        break;
      case SavingsProductType.savvydollar:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => SavvyDollarDetailScreen(
              product: product as SavvyDollarProduct,
            ),
          ),
        );
        break;
      case SavingsProductType.goldnest:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => GoldNestDetailScreen(
              product: product as GoldNestProduct,
            ),
          ),
        );
        break;
      case SavingsProductType.groupGoal:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => GroupGoalDetailScreen(
              product: product as GroupGoalProduct,
            ),
          ),
        );
        break;
      case SavingsProductType.autoround:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => AutoRoundDetailScreen(
              product: product as AutoRoundProduct,
            ),
          ),
        );
        break;
      case SavingsProductType.challenge:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const ChallengeSaveScreen(),
          ),
        );
        break;
      case SavingsProductType.mudarabah:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => MudarabahDetailScreen(
              product: product as MudarabahProduct,
            ),
          ),
        );
        break;
    }
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }

  Widget _buildFXGoldRoutingCard(bool isDark) {
    return OriginCard(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const FXGoldRoutingScreen(),
          ),
        );
      },
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.brandAmber.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.currency_exchange,
              color: AppColors.brandAmber,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FX & Gold Routing',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Protect against inflation with USD/Gold',
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios_rounded,
            size: 16,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildEscalationCTA(dynamic escalationCheck, bool isDark) {
    if (escalationCheck == null || !escalationCheck.shouldEscalate) {
      return const SizedBox.shrink();
    }

    final threshold = escalationCheck.threshold;
    if (threshold == null) return const SizedBox.shrink();

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.gold.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.trending_up_rounded,
                  color: AppColors.gold,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ready to Invest?',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      threshold.message,
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          OriginButton(
            text: 'Explore Investments',
            icon: Icons.arrow_forward_rounded,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const PortfolioBuilderScreen(
                    fromSavingsMilestone: true,
                  ),
                ),
              );
            },
            isFullWidth: true,
            backgroundColor: AppColors.gold,
            textColor: AppColors.charcoal,
          ),
        ],
      ),
    );
  }
}
