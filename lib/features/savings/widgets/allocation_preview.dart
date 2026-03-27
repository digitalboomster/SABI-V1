import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../services/dynamic_allocation_service.dart';

/// Allocation Preview Widget
/// Shows suggested allocation with one-tap approval
class AllocationPreview extends StatelessWidget {
  final AllocationSuggestion suggestion;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final bool isLoading;

  const AllocationPreview({
    super.key,
    required this.suggestion,
    required this.onConfirm,
    required this.onCancel,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🐝', style: TextStyle(fontSize: 24)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Nahl\'s Allocation Suggestion',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'You\'ve received ₦${_formatCurrency(suggestion.totalAmount)}. Here\'s how I suggest allocating it:',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          // Allocation items
          ...suggestion.items.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _buildAllocationItem(item, isDark),
            );
          }),
          const SizedBox(height: AppSpacing.md),
          // Total
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurface
                  : AppColors.neutral100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Allocated',
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '₦${_formatCurrency(suggestion.totalAllocated)}',
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.brandPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          // Action buttons
          Row(
            children: [
              Expanded(
                child: OriginButton(
                  text: 'Cancel',
                  onPressed: isLoading ? null : onCancel,
                  isOutlined: true,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 2,
                child: OriginButton(
                  text: 'Apply Allocation',
                  onPressed: isLoading ? null : onConfirm,
                  backgroundColor: AppColors.success,
                  textColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAllocationItem(AllocationItem item, bool isDark) {
    final percentage = (item.amount / suggestion.totalAmount * 100);
    Color itemColor;
    IconData itemIcon;

    switch (item.type) {
      case AllocationType.goal:
        itemColor = AppColors.success;
        itemIcon = Icons.flag;
        break;
      case AllocationType.product:
        itemColor = AppColors.brandPrimary;
        itemIcon = Icons.account_balance_wallet;
        break;
      case AllocationType.spending:
        itemColor = AppColors.warning;
        itemIcon = Icons.shopping_cart;
        break;
    }

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: itemColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            itemIcon,
            color: itemColor,
            size: 20,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.target,
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.rationale,
                style: AppTypography.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
                maxLines: null,
                overflow: TextOverflow.visible,
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '₦${_formatCurrency(item.amount)}',
              style: AppTypography.titleSmall.copyWith(
                color: itemColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '${percentage.toStringAsFixed(0)}%',
              style: AppTypography.labelSmall.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}

