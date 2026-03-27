import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../services/transaction_nudge_service.dart' show TransactionNudge, NudgeType;

/// Transaction Nudge Banner
/// Shows contextual nudges during transactions
class TransactionNudgeBanner extends StatelessWidget {
  final TransactionNudge nudge;
  final VoidCallback? onDismiss;
  final VoidCallback? onAction;

  const TransactionNudgeBanner({
    super.key,
    required this.nudge,
    this.onDismiss,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color backgroundColor;
    Color iconColor;
    IconData icon;

    switch (nudge.type) {
      case NudgeType.warning:
        backgroundColor = AppColors.error.withValues(alpha: 0.1);
        iconColor = AppColors.error;
        icon = Icons.warning_rounded;
        break;
      case NudgeType.opportunity:
        backgroundColor = AppColors.brandPrimary.withValues(alpha: 0.1);
        iconColor = AppColors.brandPrimary;
        icon = Icons.lightbulb_outline;
        break;
      case NudgeType.celebration:
        backgroundColor = AppColors.success.withValues(alpha: 0.1);
        iconColor = AppColors.success;
        icon = Icons.celebration;
        break;
      case NudgeType.reminder:
        backgroundColor = AppColors.warning.withValues(alpha: 0.1);
        iconColor = AppColors.warning;
        icon = Icons.notifications_outlined;
        break;
    }

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      backgroundColor: backgroundColor,
      child: Row(
        children: [
          Icon(
            icon,
            color: iconColor,
            size: 24,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child:               Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nudge.message,
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (nudge.action != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    nudge.action!,
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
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
          if (onAction != null) ...[
            const SizedBox(width: AppSpacing.xs),
            TextButton(
              onPressed: onAction,
              child: Text(
                'Learn More',
                style: AppTypography.labelMedium.copyWith(
                  color: iconColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

