import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../widgets/savings_chart.dart';
import '../widgets/allocation_pie_chart.dart';

/// Savings Analytics Screen
/// Shows comprehensive savings insights, trends, and patterns
class SavingsAnalyticsScreen extends StatefulWidget {
  const SavingsAnalyticsScreen({super.key});

  @override
  State<SavingsAnalyticsScreen> createState() => _SavingsAnalyticsScreenState();
}

class _SavingsAnalyticsScreenState extends State<SavingsAnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedTimeIndex = 5; // All

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Mock data for charts
  List<double> get _savingsTrendData {
    return List.generate(30, (i) => 100000.0 + (i * 5000) + (i % 5 - 2) * 2000);
  }

  List<double> get _spendingData {
    return List.generate(30, (i) => 50000.0 + (i % 7 - 3) * 5000);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
        ),
        title: Text(
          'Savings Analytics',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Tabs
            _buildTabs(isDark),
            
            // Content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildOverviewTab(isDark),
                  _buildTrendsTab(isDark),
                  _buildInsightsTab(isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.borderLight,
            width: 1,
          ),
        ),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppColors.brandAmber,
          borderRadius: BorderRadius.circular(8),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: AppColors.charcoal,
        unselectedLabelColor: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
        labelStyle: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: AppTypography.bodyMedium,
        tabs: const [
          Tab(text: 'Overview'),
          Tab(text: 'Trends'),
          Tab(text: 'Insights'),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.lg),
          
          // Summary Cards
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  'Total Saved',
                  '₦${_formatCurrency(1500000.0)}',
                  '+12%',
                  AppColors.success,
                  isDark,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _buildSummaryCard(
                  'This Month',
                  '₦${_formatCurrency(150000.0)}',
                  '+5%',
                  AppColors.brandPrimary,
                  isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Savings vs Spending
          _buildComparisonCard(isDark),
          const SizedBox(height: AppSpacing.lg),

          // Top Products
          _buildTopProductsCard(isDark),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildTrendsTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.lg),
          
          // Savings Trend
          OriginCard(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: SavingsChart(
              data: _savingsTrendData,
              title: 'Savings Trend',
              valueLabel: '₦${_formatCurrency(_savingsTrendData.last)}',
              lineColor: AppColors.success,
              selectedTimeIndex: _selectedTimeIndex,
              onTimeSelected: (index) {
                setState(() => _selectedTimeIndex = index);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Spending vs Savings
          OriginCard(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: SavingsChart(
              data: _spendingData,
              title: 'Spending Pattern',
              valueLabel: '₦${_formatCurrency(_spendingData.last)}',
              lineColor: AppColors.brandPrimary,
              selectedTimeIndex: _selectedTimeIndex,
              onTimeSelected: (index) {
                setState(() => _selectedTimeIndex = index);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Allocation Pie Chart
          OriginCard(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: AllocationPieChart(
              allocations: {
                'FlexiSave': 450000.0,
                'Goal Pot': 2500000.0,
                'Vault': 1500000.0,
                'GoldNest': 800000.0,
              },
              totalAmount: 5250000.0,
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildInsightsTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.lg),
          
          _buildInsightCard(
            'Best Saving Day',
            'You save most on Fridays',
            Icons.calendar_today_rounded,
            isDark,
          ),
          const SizedBox(height: AppSpacing.md),
          _buildInsightCard(
            'Top Product',
            'FlexiSave is your most active product',
            Icons.trending_up_rounded,
            isDark,
          ),
          const SizedBox(height: AppSpacing.md),
          _buildInsightCard(
            'Savings Rate',
            'You\'re saving 25% of your income',
            Icons.percent_rounded,
            isDark,
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, String change, Color color, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.titleLarge.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.trending_up_rounded,
                size: 14,
                color: AppColors.success,
              ),
              const SizedBox(width: 4),
              Text(
                change,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonCard(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Savings vs Spending',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _buildComparisonItem('Savings', 150000.0, AppColors.success, isDark),
              ),
              Expanded(
                child: _buildComparisonItem('Spending', 50000.0, AppColors.brandPrimary, isDark),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonItem(String label, double amount, Color color, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '₦${_formatCurrency(amount)}',
          style: AppTypography.titleLarge.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
      ],
    );
  }

  Widget _buildTopProductsCard(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Top Products',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildProductRank('FlexiSave', 450000.0, 1, isDark),
          const SizedBox(height: AppSpacing.md),
          _buildProductRank('Goal Pot', 2500000.0, 2, isDark),
          const SizedBox(height: AppSpacing.md),
          _buildProductRank('Vault', 1500000.0, 3, isDark),
        ],
      ),
    );
  }

  Widget _buildProductRank(String name, double amount, int rank, bool isDark) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.brandAmber.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '$rank',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.brandAmber,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            name,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          '₦${_formatCurrency(amount)}',
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildInsightCard(String title, String description, IconData icon, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.brandPrimary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: AppColors.brandPrimary,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.titleSmall.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}

