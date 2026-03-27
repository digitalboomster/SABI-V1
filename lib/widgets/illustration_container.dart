import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/color_coordination.dart';

/// Illustration Container Widget
/// Consistent container for icons and illustrations with background styling
/// Uses coordinated colors from ColorCoordination
class IllustrationContainer extends StatelessWidget {
  final Widget? child;
  final IconData? icon;
  final Color? color;
  final double size;
  final Gradient? gradient;
  final bool elevated;
  final bool usePrimaryColor;
  final bool useSecondaryColor;
  final bool useAccentColor;

  const IllustrationContainer({
    super.key,
    this.child,
    this.icon,
    this.color,
    this.size = 40,
    this.gradient,
    this.elevated = false,
    this.usePrimaryColor = false,
    this.useSecondaryColor = false,
    this.useAccentColor = false,
  }) : assert(child != null || icon != null, 'Either child or icon must be provided'),
       assert(color == null || (!usePrimaryColor && !useSecondaryColor && !useAccentColor),
         'Cannot specify both color and usePrimaryColor/useSecondaryColor/useAccentColor');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Determine the actual color to use
    Color actualColor;
    if (color != null) {
      actualColor = color!;
    } else if (usePrimaryColor) {
      actualColor = ColorCoordination.iconPrimary(context);
    } else if (useSecondaryColor) {
      actualColor = ColorCoordination.iconSecondary(context);
    } else if (useAccentColor) {
      actualColor = ColorCoordination.iconAccent(context);
    } else {
      // Default: use primary color
      actualColor = ColorCoordination.iconPrimary(context);
    }

    final backgroundColor = gradient == null
        ? actualColor.withValues(alpha: 0.12)
        : null;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        gradient: gradient ?? (usePrimaryColor ? AppColors.primaryGradient : null),
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: actualColor.withValues(alpha: 0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Center(
        child: child ??
            Icon(
              icon,
              size: size * 0.5,
              color: gradient != null || (usePrimaryColor && gradient == null && AppColors.primaryGradient != null)
                  ? Colors.white
                  : actualColor,
            ),
      ),
    );
  }
}
