import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../core/utils/haptic_feedback.dart';

/// Origin Finance-style pill-shaped button
class OriginButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isOutlined;
  final bool isFullWidth;
  final Color? backgroundColor;
  final Color? textColor;
  final IconData? icon;
  final double? width;

  const OriginButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.isOutlined = false,
    this.isFullWidth = true,
    this.backgroundColor,
    this.textColor,
    this.icon,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bool disabled = isLoading || onPressed == null;

    if (isOutlined) {
      return SizedBox(
        width: isFullWidth ? double.infinity : width,
        height: AppSpacing.buttonHeight,
        child: OutlinedButton(
          onPressed: disabled ? null : () {
            // Haptic feedback for button press
            if (!disabled && !isLoading) {
              HapticFeedbackService.light();
            }
            onPressed?.call();
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: textColor ?? (isDark ? AppColors.brandMint : AppColors.brandPrimary),
            side: BorderSide(
              color: textColor ?? (isDark ? AppColors.brandMint : AppColors.brandPrimary),
              width: 1.4,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: _buildContent(
            isLoading: isLoading,
            textColor: textColor ?? (isDark ? AppColors.brandMint : AppColors.brandPrimary),
            icon: icon,
            text: text,
          ),
        ),
      );
    }

    // Determine button colors - ALWAYS visible
    // If explicit colors provided, use them always (don't override with disabled colors)
    final effectiveBgColor = disabled && backgroundColor == null
        ? AppColors.neutral400.withValues(alpha: 0.8) // Visible disabled state
        : (backgroundColor ?? (isDark ? AppColors.brandPrimary : AppColors.brandPrimary));
    final effectiveTextColor = disabled && textColor == null
        ? AppColors.neutral0
        : (textColor ?? AppColors.neutral0);

    // Use Container instead of Ink to ensure background is always visible
    return Container(
      width: isFullWidth ? double.infinity : width,
      height: AppSpacing.buttonHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: backgroundColor == null && !disabled
            ? AppColors.primaryGradient
            : null,
        color: effectiveBgColor, // CRITICAL: Always visible background
        boxShadow: disabled
            ? [
                BoxShadow(
                  color: effectiveBgColor.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ]
            : [
                BoxShadow(
                  color: AppColors.brandPrimary.withValues(alpha: 0.25),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
      ),
        child: Material(
        color: Colors.transparent, // Transparent so Container decoration shows
        child: InkWell(
          onTap: disabled ? null : () {
            // Haptic feedback for button press
            if (!disabled && !isLoading) {
              HapticFeedbackService.light();
            }
            onPressed?.call();
          },
          borderRadius: BorderRadius.circular(18),
          child: Center(
            child: _buildContent(
              isLoading: isLoading,
              textColor: effectiveTextColor,
              icon: icon,
              text: text,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent({
    required bool isLoading,
    required Color textColor,
    IconData? icon,
    required String text,
  }) {
    if (isLoading) {
      return SizedBox(
        height: 20,
        width: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(textColor),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: textColor),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            text,
            style: AppTypography.labelLarge.copyWith(color: textColor),
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

