import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import 'origin_card.dart';

/// Portfolio Summary Card Widget
/// Displays key portfolio metrics in a card format
class PortfolioSummaryCard extends StatelessWidget {
  final String title;
  final double value;
  final double? change;
  final double? changePercent;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final VoidCallback? onTap;

  const PortfolioSummaryCard({
    super.key,
    required this.title,
    required this.value,
    this.change,
    this.changePercent,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final positiveChange = change != null && change! >= 0;

    return OriginCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              if (icon != null)
                Icon(
                  icon,
                  size: 20,
                  color: iconColor ??
                      (isDark ? AppColors.gold : AppColors.charcoal),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Value
          Text(
            '₦${_formatCompactCurrency(value)}',
            style: AppTypography.titleLarge.copyWith(
              color: isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),

          // Change/Subtitle
          if (change != null && changePercent != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Icon(
                  positiveChange ? Icons.trending_up : Icons.trending_down,
                  size: 14,
                  color: positiveChange ? AppColors.success : AppColors.error,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '${positiveChange ? '+' : ''}₦${_formatCompactCurrency(change!.abs())} '
                  '(${positiveChange ? '+' : ''}${changePercent!.toStringAsFixed(2)}%)',
                  style: AppTypography.bodySmall.copyWith(
                    color: positiveChange ? AppColors.success : AppColors.error,
                  ),
                ),
              ],
            ),
          ] else if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle!,
              style: AppTypography.bodySmall.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatCompactCurrency(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(2)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(2)}K';
    }
    return value.toStringAsFixed(2);
  }
}

