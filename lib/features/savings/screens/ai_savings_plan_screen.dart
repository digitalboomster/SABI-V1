import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/savings_product.dart';
import '../widgets/product_icon.dart';
import '../widgets/allocation_pie_chart.dart';
import '../widgets/comparison_bar_chart.dart';

/// AI Savings Plan Screen
/// Shows financial snapshot and recommended allocation across products
class AISavingsPlanScreen extends StatefulWidget {
  const AISavingsPlanScreen({super.key});

  @override
  State<AISavingsPlanScreen> createState() => _AISavingsPlanScreenState();
}

class _AISavingsPlanScreenState extends State<AISavingsPlanScreen> {
  final Map<SavingsProductType, double> _allocations = {
    SavingsProductType.flexisave: 75.0,
    SavingsProductType.goldnest: 50.0,
    SavingsProductType.savvydollar: 25.0,
  };

  final double _totalToSave = 150.0;
  final double _savingsPotential = 450.0;
  final double _cashFlowSurplus = 820.0;
  final bool _emergencyFundFunded = true;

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
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
        ),
        title: Text(
          'Your Weekly AI Savings Plan',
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

              // Financial Snapshot
              _buildFinancialSnapshot(isDark),
              const SizedBox(height: AppSpacing.xl),

              // Recommended Allocation
              _buildRecommendedAllocation(isDark),
              const SizedBox(height: AppSpacing.lg),

              // Allocation Pie Chart
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: AllocationPieChart(
                  allocations: {
                    'FlexiSave': _allocations[SavingsProductType.flexisave]!,
                    'GoldNest': _allocations[SavingsProductType.goldnest]!,
                    'SavvyDollar': _allocations[SavingsProductType.savvydollar]!,
                  },
                  totalAmount: _totalToSave,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Savings vs Spending Comparison
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: ComparisonBarChart(
                  data: {
                    'Savings': _savingsPotential,
                    'Spending': _cashFlowSurplus - _savingsPotential,
                  },
                  title: 'Savings vs Spending',
                  barColor: AppColors.success,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Action Buttons
              OriginButton(
                text: 'Start Saving ₦${_formatCurrency(_totalToSave)}',
                onPressed: () async {
                  HapticFeedbackService.success();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Savings plan saved successfully')),
                  );
                  Navigator.pop(context);
                },
                backgroundColor: AppColors.brandAmber,
                textColor: AppColors.charcoal,
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: TextButton(
                  onPressed: () {
                    _showAdjustmentDialog(context);
                  },
                  child: Text(
                    'Adjust Amounts',
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinancialSnapshot(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your Financial Snapshot',
          style: AppTypography.displaySmall.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: _buildSnapshotCard(
                'Savings Potential',
                '₦${_formatCurrency(_savingsPotential)}/mo',
                '+5%',
                AppColors.success,
                isDark,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _buildSnapshotCard(
                'Cash Flow Surplus',
                '+₦${_formatCurrency(_cashFlowSurplus)}',
                null,
                AppColors.brandPrimary,
                isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _buildSnapshotCard(
          'Emergency Fund',
          _emergencyFundFunded ? 'Funded' : 'Not Funded',
          _emergencyFundFunded ? '+12%' : null,
          _emergencyFundFunded ? AppColors.success : AppColors.error,
          isDark,
          isFullWidth: true,
        ),
      ],
    );
  }

  Widget _buildSnapshotCard(
    String title,
    String value,
    String? change,
    Color accentColor,
    bool isDark, {
    bool isFullWidth = false,
  }) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: AppTypography.titleLarge.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (change != null) ...[
            const SizedBox(height: 4),
            Text(
              change,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRecommendedAllocation(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recommended Savings Allocation',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Total to Save: ₦${_formatCurrency(_totalToSave)}',
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ..._allocations.entries.map((entry) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: _buildAllocationCard(entry.key, entry.value, isDark),
        )),
      ],
    );
  }

  Widget _buildAllocationCard(SavingsProductType type, double amount, bool isDark) {
    final productName = _getProductName(type);
    final description = _getProductDescription(type);
    final iconColor = _getProductColor(type);

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: ProductIcon(
              type: type,
              size: 28,
              showBackground: false,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productName,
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
                  maxLines: null,
                  overflow: TextOverflow.visible,
                ),
              ],
            ),
          ),
          Text(
            '₦${_formatCurrency(amount)}',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _getProductName(SavingsProductType type) {
    switch (type) {
      case SavingsProductType.flexisave:
        return 'FlexiSave';
      case SavingsProductType.goldnest:
        return 'GoldNest';
      case SavingsProductType.savvydollar:
        return 'SavvyDollar';
      default:
        return 'Product';
    }
  }

  String _getProductDescription(SavingsProductType type) {
    switch (type) {
      case SavingsProductType.flexisave:
        return 'To build your short-term emergency buffer. Based on your recent spending patterns';
      case SavingsProductType.goldnest:
        return 'For long-term growth and inflation protection. Based on your risk profile & market trends';
      case SavingsProductType.savvydollar:
        return 'To earn higher yield on your cash';
      default:
        return '';
    }
  }

  Color _getProductColor(SavingsProductType type) {
    switch (type) {
      case SavingsProductType.flexisave:
        return const Color(0xFF4A90E2);
      case SavingsProductType.goldnest:
        return const Color(0xFFFFD700);
      case SavingsProductType.savvydollar:
        return const Color(0xFF2ECC71);
      default:
        return AppColors.brandPrimary;
    }
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }

  void _showAdjustmentDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Adjust Amounts'),
        content: const Text('Adjust your savings allocation amounts.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

