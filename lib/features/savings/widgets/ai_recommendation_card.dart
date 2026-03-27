import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../services/ai_savings_recommendation_service.dart';
import '../models/savings_product.dart';
import '../widgets/product_icon.dart';

/// AI Recommendation Card
/// Shows AI-generated savings recommendations with one-tap apply
class AIRecommendationCard extends StatelessWidget {
  final SavingsRecommendation recommendation;
  final VoidCallback onApply;
  final VoidCallback? onDismiss;

  const AIRecommendationCard({
    super.key,
    required this.recommendation,
    required this.onApply,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final summary = _getProductSummary(recommendation.productType);

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🤖', style: TextStyle(fontSize: 24)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Recommendation',
                      style: AppTypography.titleSmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${(recommendation.confidence * 100).toStringAsFixed(0)}% confidence',
                      style: AppTypography.labelSmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onDismiss != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onDismiss,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: summary.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: ProductIcon(
                    type: summary.type,
                    size: 24,
                    showBackground: false,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.productName,
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₦${_formatCurrency(recommendation.suggestedAmount)}',
                      style: AppTypography.titleMedium.copyWith(
                        color: summary.color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurface
                  : AppColors.neutral100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lightbulb_outline,
                  size: 20,
                  color: AppColors.gold,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    recommendation.rationale,
                    style: AppTypography.bodySmall.copyWith(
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
          OriginButton(
            text: 'Apply Recommendation',
            onPressed: onApply,
            backgroundColor: AppColors.brandPrimary,
            textColor: Colors.white,
            isFullWidth: true,
          ),
        ],
      ),
    );
  }

  SavingsProductSummary _getProductSummary(SavingsProductType type) {
    // This would typically come from the product itself
    // For now, return a basic summary
    switch (type) {
      case SavingsProductType.flexisave:
        return SavingsProductSummary(
          productName: 'FlexiSave',
          type: SavingsProductType.flexisave,
          color: AppColors.brandPrimary,
          balance: 0.0,
        );
      case SavingsProductType.goalPot:
        return SavingsProductSummary(
          productName: 'Goal Pot',
          type: SavingsProductType.goalPot,
          color: AppColors.success,
          balance: 0.0,
        );
      case SavingsProductType.vault:
        return SavingsProductSummary(
          productName: 'Vault',
          type: SavingsProductType.vault,
          color: AppColors.gold,
          balance: 0.0,
        );
      default:
        return SavingsProductSummary(
          productName: 'Savings',
          type: SavingsProductType.flexisave,
          color: AppColors.brandPrimary,
          balance: 0.0,
        );
    }
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}

