import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import 'origin_button.dart';

/// Premium Empty State Widget
/// Displays helpful empty states with illustrations and CTAs
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? illustration;
  final Color? iconColor;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.illustration,
    this.iconColor,
  });

  /// Empty state for no portfolio
  const EmptyState.noPortfolio({
    super.key,
    this.actionLabel,
    this.onAction,
  })  : icon = Icons.account_balance_wallet_outlined,
        title = 'No Portfolio Yet',
        message = 'Start your investment journey by creating your first portfolio. Our AI will help you build a portfolio tailored to your goals and risk profile.',
        illustration = null,
        iconColor = null;

  /// Empty state for no goals
  const EmptyState.noGoals({
    super.key,
    this.actionLabel,
    this.onAction,
  })  : icon = Icons.flag_outlined,
        title = 'No Goals Set',
        message = 'Set your first investment goal and let our AI help you achieve it. Whether it\'s a house, education, or retirement, we\'re here to guide you.',
        illustration = null,
        iconColor = null;

  /// Empty state for no transactions
  const EmptyState.noTransactions({
    super.key,
    this.actionLabel,
    this.onAction,
  })  : icon = Icons.receipt_long_outlined,
        title = 'No Transactions Yet',
        message = 'Your transaction history will appear here once you start investing. Start building your portfolio today!',
        illustration = null,
        iconColor = null;

  /// Empty state for no insights
  const EmptyState.noInsights({
    super.key,
    this.actionLabel,
    this.onAction,
  })  : icon = Icons.insights_outlined,
        title = 'No Insights Yet',
        message = 'AI insights will appear here as your portfolio grows and market conditions change. Keep investing to unlock personalized recommendations!',
        illustration = null,
        iconColor = null;

  /// Empty state for no search results
  const EmptyState.noResults({
    super.key,
    this.actionLabel,
    this.onAction,
    String? customMessage,
  })  : icon = Icons.search_off_outlined,
        title = 'No Results Found',
        message = customMessage ?? 'We couldn\'t find any assets matching your search. Try adjusting your filters or search terms.',
        illustration = null,
        iconColor = null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final effectiveIconColor = iconColor ??
        (isDark ? AppColors.brandMint : AppColors.brandPrimary);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Illustration or Icon
            if (illustration != null)
              illustration!
            else
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: effectiveIconColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 64,
                  color: effectiveIconColor,
                ),
              ),
            const SizedBox(height: AppSpacing.xl),
            
            // Title
            Text(
              title,
              style: AppTypography.titleLarge.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            
            // Message
            Text(
              message,
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
            
            // Action Button
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.xl),
              OriginButton(
                text: actionLabel!,
                onPressed: onAction,
                backgroundColor: effectiveIconColor,
                textColor: AppColors.neutral0,
                isFullWidth: false,
                width: 200,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

