import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Color Coordination System
/// Ensures consistent color usage throughout the app
class ColorCoordination {
  ColorCoordination._();

  /// Primary Actions (Main CTAs, Primary Buttons)
  /// Use: brandPrimary gradient (mint to blue)
  static const LinearGradient primaryAction = AppColors.primaryGradient;

  /// Secondary Actions (Secondary Buttons, Outlined Actions)
  /// Use: brandAmber/gold
  static const Color secondaryAction = AppColors.brandAmber;

  /// Success States (Positive metrics, confirmations, gains)
  static const Color success = AppColors.success;

  /// Error States (Negative metrics, errors, losses)
  static const Color error = AppColors.error;

  /// Warning States (Warnings, cautions)
  static const Color warning = AppColors.warning;

  /// Info States (Information, neutral info)
  static const Color info = AppColors.info;

  /// Get text color based on theme
  static Color textPrimary(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
  }

  /// Get secondary text color based on theme
  static Color textSecondary(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
  }

  /// Get tertiary text color based on theme
  static Color textTertiary(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.darkTextTertiary : AppColors.textTertiary;
  }

  /// Get surface color for cards
  static Color surfaceColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceHigh;
  }

  /// Get border color
  static Color borderColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.darkBorder : AppColors.borderLight;
  }

  /// Get background color
  static Color backgroundColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.darkBackground : AppColors.offWhite;
  }

  /// Icon colors for different contexts
  static Color iconPrimary(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.brandMint : AppColors.brandPrimary;
  }

  static Color iconSecondary(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.brandAmber : AppColors.brandAmber;
  }

  static Color iconAccent(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.brandLilac : AppColors.brandLilac;
  }

  /// Status-based colors
  static Color statusColor(String status, BuildContext context) {
    switch (status.toLowerCase()) {
      case 'success':
      case 'positive':
      case 'gain':
      case 'up':
        return success;
      case 'error':
      case 'negative':
      case 'loss':
      case 'down':
        return error;
      case 'warning':
      case 'caution':
        return warning;
      case 'info':
      case 'neutral':
      default:
        return info;
    }
  }

  /// Metric colors based on value ranges
  static Color metricColor(double value, {
    double? goodThreshold,
    double? warningThreshold,
    bool higherIsBetter = true,
  }) {
    if (goodThreshold != null && warningThreshold != null) {
      if (higherIsBetter) {
        if (value >= goodThreshold) return success;
        if (value >= warningThreshold) return warning;
        return error;
      } else {
        if (value <= goodThreshold) return success;
        if (value <= warningThreshold) return warning;
        return error;
      }
    }
    return info;
  }
}
