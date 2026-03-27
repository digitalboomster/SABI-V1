import 'package:flutter/material.dart';
import '../../../widgets/origin_card.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Savings Card Component
/// Extends OriginCard with savings-specific styling
/// Matches Portfolio screen's premium aesthetic
class SavingsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final bool showGradient;
  final Color? gradientStart;
  final Color? gradientEnd;

  const SavingsCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.backgroundColor,
    this.showGradient = false,
    this.gradientStart,
    this.gradientEnd,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color? cardBackground = backgroundColor;
    
    // Apply gradient if requested
    if (showGradient) {
      final start = gradientStart ?? 
          (isDark ? AppColors.brandMint.withValues(alpha: 0.1) : AppColors.brandPrimary.withValues(alpha: 0.05));
      final end = gradientEnd ?? 
          (isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceHigh);
      
      return OriginCard(
        padding: padding,
        margin: margin,
        onTap: onTap,
        backgroundColor: start,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [start, end],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: child,
        ),
      );
    }

    return OriginCard(
      padding: padding,
      margin: margin,
      onTap: onTap,
      backgroundColor: cardBackground,
      child: child,
    );
  }
}

