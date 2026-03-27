import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../services/transaction_analysis_service.dart' show EmotionalTag;

/// Emotional Spending Chart
/// Visualizes spending patterns by emotional context
class EmotionalSpendingChart extends StatelessWidget {
  final Map<EmotionalTag, double> emotionalBreakdown;
  final double totalSpending;
  final EmotionalTag dominantEmotion;

  const EmotionalSpendingChart({
    super.key,
    required this.emotionalBreakdown,
    required this.totalSpending,
    required this.dominantEmotion,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final data = emotionalBreakdown.entries
        .where((e) => e.value > 0)
        .map((e) => _EmotionalData(
              tag: e.key,
              percentage: e.value,
              amount: totalSpending * e.value,
            ))
        .toList();

    if (data.isEmpty) {
      return OriginCard(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Center(
          child: Text(
            'No emotional spending data available',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Emotional Spending',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
                decoration: BoxDecoration(
                  color: _getTagColor(dominantEmotion).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _getTagColor(dominantEmotion).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _getTagIcon(dominantEmotion),
                      size: 12,
                      color: _getTagColor(dominantEmotion),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _getTagLabel(dominantEmotion),
                      style: AppTypography.labelSmall.copyWith(
                        color: _getTagColor(dominantEmotion),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sections: data.map((item) {
                  return PieChartSectionData(
                    value: item.percentage * 100,
                    title: '${(item.percentage * 100).toStringAsFixed(0)}%',
                    color: _getTagColor(item.tag),
                    radius: 60,
                    titleStyle: AppTypography.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                }).toList(),
                sectionsSpace: 2,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          // Legend
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: data.map((item) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: _getTagColor(item.tag),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    _getTagLabel(item.tag),
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Color _getTagColor(EmotionalTag tag) {
    switch (tag) {
      case EmotionalTag.stress:
        return AppColors.error;
      case EmotionalTag.celebration:
        return AppColors.success;
      case EmotionalTag.boredom:
        return AppColors.warning;
      case EmotionalTag.routine:
        return AppColors.brandPrimary;
    }
  }

  IconData _getTagIcon(EmotionalTag tag) {
    switch (tag) {
      case EmotionalTag.stress:
        return Icons.mood_bad;
      case EmotionalTag.celebration:
        return Icons.celebration;
      case EmotionalTag.boredom:
        return Icons.sentiment_neutral;
      case EmotionalTag.routine:
        return Icons.circle;
    }
  }

  String _getTagLabel(EmotionalTag tag) {
    switch (tag) {
      case EmotionalTag.stress:
        return 'Stress';
      case EmotionalTag.celebration:
        return 'Celebration';
      case EmotionalTag.boredom:
        return 'Boredom';
      case EmotionalTag.routine:
        return 'Routine';
    }
  }
}

class _EmotionalData {
  final EmotionalTag tag;
  final double percentage;
  final double amount;

  _EmotionalData({
    required this.tag,
    required this.percentage,
    required this.amount,
  });
}

