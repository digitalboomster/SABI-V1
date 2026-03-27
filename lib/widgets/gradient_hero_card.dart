import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';

/// Gradient Hero Card Widget
/// Displays portfolio summary with golden brown gradient (matching reference images)
class GradientHeroCard extends StatelessWidget {
  final String aiPersonaName;
  final String aiPersonaRole;
  final String virtualCapitalLabel;
  final double virtualCapital;
  final double totalValue;
  final double gainLoss;
  final double gainLossPercent;
  final String? performanceLabel; // e.g., "All time", "Today", etc.

  const GradientHeroCard({
    super.key,
    required this.aiPersonaName,
    required this.aiPersonaRole,
    required this.virtualCapitalLabel,
    required this.virtualCapital,
    required this.totalValue,
    required this.gainLoss,
    required this.gainLossPercent,
    this.performanceLabel = 'All time',
  });

  @override
  Widget build(BuildContext context) {
    // Origin Finance gradient: golden-brown to beige (from reference images)
    const goldenBrown = Color(0xFF8B6914);
    const beige = Color(0xFFF5E6D3);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [goldenBrown, beige],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: goldenBrown.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // AI Persona Chip
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(40),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star,
                    color: Colors.white,
                    size: 16,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    '$aiPersonaName · $aiPersonaRole',
                    style: AppTypography.bodySmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Virtual Capital Label
            Text(
              '₦${_formatCompactCurrency(virtualCapital)} $virtualCapitalLabel',
              style: AppTypography.bodyMedium.copyWith(
                color: Colors.white.withOpacity(0.9),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),

            // Total Value (Large, Bold)
            Text(
              '₦${_formatCompactCurrency(totalValue)}',
              style: AppTypography.displayLarge.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),

            // Performance Indicator
            Row(
              children: [
                Icon(
                  gainLoss >= 0 ? Icons.trending_up : Icons.trending_down,
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '${gainLoss >= 0 ? '+' : ''}₦${_formatCompactCurrency(gainLoss)} '
                  '(${gainLossPercent >= 0 ? '+' : ''}${gainLossPercent.toStringAsFixed(2)}%) $performanceLabel',
                  style: AppTypography.bodyMedium.copyWith(
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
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

