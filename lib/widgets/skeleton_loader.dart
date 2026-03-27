import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import 'dart:math' as math;
import 'origin_card.dart';

/// Premium Skeleton Loader
/// Provides elegant loading states that match the app's design system
/// Used for cards, lists, and content areas
class SkeletonLoader extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;
  final Color? baseColor;
  final Color? highlightColor;

  const SkeletonLoader({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius,
    this.baseColor,
    this.highlightColor,
  });

  /// Skeleton for card
  const SkeletonLoader.card({
    super.key,
    this.width = double.infinity,
    this.height = 120,
    this.borderRadius,
    this.baseColor,
    this.highlightColor,
  });

  /// Skeleton for text line
  const SkeletonLoader.textLine({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius,
    this.baseColor,
    this.highlightColor,
  });

  /// Skeleton for avatar
  const SkeletonLoader.avatar({
    super.key,
    this.width = 48,
    this.height = 48,
    this.borderRadius,
    this.baseColor,
    this.highlightColor,
  });

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    _animation = Tween<double>(begin: -2.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = widget.baseColor ??
        (isDark
            ? AppColors.darkSurface.withOpacity(0.3)
            : AppColors.neutral200);
    final highlightColor = widget.highlightColor ??
        (isDark
            ? AppColors.darkSurface.withOpacity(0.5)
            : AppColors.neutral300);
    final borderRadius = widget.borderRadius ??
        BorderRadius.circular(AppSpacing.cardBorderRadius);

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: LinearGradient(
              begin: Alignment(_animation.value - 1, 0),
              end: Alignment(_animation.value, 0),
              colors: [
                baseColor,
                highlightColor,
                baseColor,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }
}

/// Skeleton Card - Matches OriginCard design
class SkeletonCard extends StatelessWidget {
  final double? height;
  final bool showIcon;
  final bool showLines;

  const SkeletonCard({
    super.key,
    this.height,
    this.showIcon = false,
    this.showLines = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.neutral0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon)
            Row(
              children: [
                SkeletonLoader.avatar(),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonLoader.textLine(width: 120, height: 14),
                      const SizedBox(height: AppSpacing.xs),
                      SkeletonLoader.textLine(width: 80, height: 12),
                    ],
                  ),
                ),
              ],
            ),
          if (showIcon && showLines) const SizedBox(height: AppSpacing.md),
          if (showLines) ...[
            SkeletonLoader.textLine(height: 16),
            const SizedBox(height: AppSpacing.sm),
            SkeletonLoader.textLine(width: 200, height: 14),
            const SizedBox(height: AppSpacing.sm),
            SkeletonLoader.textLine(width: 150, height: 14),
          ],
          if (height != null) SizedBox(height: height! - 60),
        ],
      ),
    );
  }
}

/// Skeleton List Item
class SkeletonListItem extends StatelessWidget {
  const SkeletonListItem({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: OriginCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.neutral0,
        child: Row(
          children: [
            SkeletonLoader.avatar(),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonLoader.textLine(width: 150, height: 14),
                  const SizedBox(height: AppSpacing.xs),
                  SkeletonLoader.textLine(width: 100, height: 12),
                ],
              ),
            ),
            SkeletonLoader(width: 80, height: 24, borderRadius: BorderRadius.circular(12)),
          ],
        ),
      ),
    );
  }
}

/// Skeleton Chart
class SkeletonChart extends StatelessWidget {
  final double height;

  const SkeletonChart({
    super.key,
    this.height = 200,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonLoader(
      width: double.infinity,
      height: height,
      borderRadius: BorderRadius.circular(AppSpacing.cardBorderRadius),
    );
  }
}

