import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';

/// Status Badge Widget
/// Visual status indicators with priority levels
class StatusBadge extends StatelessWidget {
  final String label;
  final BadgePriority priority;
  final BadgeSize size;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    this.priority = BadgePriority.medium,
    this.size = BadgeSize.medium,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color backgroundColor;
    Color textColor;
    double fontSize;
    double padding;

    switch (priority) {
      case BadgePriority.high:
        backgroundColor = AppColors.error.withValues(alpha: 0.15);
        textColor = AppColors.error;
        break;
      case BadgePriority.medium:
        backgroundColor = AppColors.warning.withValues(alpha: 0.15);
        textColor = AppColors.warning;
        break;
      case BadgePriority.low:
        backgroundColor = AppColors.info.withValues(alpha: 0.15);
        textColor = AppColors.info;
        break;
      case BadgePriority.success:
        backgroundColor = AppColors.success.withValues(alpha: 0.15);
        textColor = AppColors.success;
        break;
      case BadgePriority.neutral:
        backgroundColor = isDark
            ? AppColors.darkBorder
            : AppColors.borderLight.withValues(alpha: 0.5);
        textColor = isDark
            ? AppColors.darkTextSecondary
            : AppColors.textSecondary;
        break;
    }

    switch (size) {
      case BadgeSize.small:
        fontSize = 10;
        padding = 4;
        break;
      case BadgeSize.medium:
        fontSize = 11;
        padding = 6;
        break;
      case BadgeSize.large:
        fontSize = 12;
        padding = 8;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: padding + 4,
        vertical: padding,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: textColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: fontSize + 2,
              color: textColor,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label.toUpperCase(),
            style: AppTypography.labelSmall.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
              fontSize: fontSize,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

enum BadgePriority {
  high,
  medium,
  low,
  success,
  neutral,
}

enum BadgeSize {
  small,
  medium,
  large,
}
