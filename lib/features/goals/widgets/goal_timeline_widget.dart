import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../models/goal.dart';

/// Goal Timeline Widget - Shows milestones and risk zones
class GoalTimelineWidget extends StatelessWidget {
  final Goal goal;
  final double? portfolioProgress; // Additional progress from portfolio

  const GoalTimelineWidget({
    super.key,
    required this.goal,
    this.portfolioProgress,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalProgress = portfolioProgress != null
        ? (goal.currentAmount + portfolioProgress!) / goal.targetAmount
        : goal.progress;

    final milestones = [
      _Milestone(0.25, '25%', goal.createdAt),
      _Milestone(0.50, '50%', _calculateDateForProgress(0.5)),
      _Milestone(0.75, '75%', _calculateDateForProgress(0.75)),
      _Milestone(1.0, '100%', goal.targetDate),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Timeline',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          height: 120,
          child: Stack(
            children: [
              // Timeline line
              Positioned(
                left: 20,
                top: 40,
                right: 20,
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkBorder : AppColors.neutral100,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Progress line
              Positioned(
                left: 20,
                top: 40,
                child: FractionallySizedBox(
                  widthFactor: totalProgress.clamp(0.0, 1.0),
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: totalProgress >= 0.75
                          ? AppColors.success
                          : (totalProgress >= 0.5 ? AppColors.brandPrimary : AppColors.warning),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              // Milestones
              ...milestones.asMap().entries.map((entry) {
                final index = entry.key;
                final milestone = entry.value;
                final isReached = totalProgress >= milestone.progress;
                final isBehind = _isBehindSchedule(milestone.progress, milestone.date);

                return Positioned(
                  left: 20 + (index * (MediaQuery.of(context).size.width - 80) / (milestones.length - 1)) - 20,
                  top: 0,
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isReached
                              ? AppColors.success
                              : (isBehind ? AppColors.error : AppColors.brandPrimary),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark ? AppColors.darkBackground : AppColors.offWhite,
                            width: 3,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          isReached ? Icons.check : Icons.flag,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        milestone.label,
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        DateFormat('MMM yyyy').format(milestone.date),
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // Risk zones
        if (_hasRiskZones(totalProgress))
          _buildRiskZoneWarning(isDark, totalProgress),
      ],
    );
  }

  DateTime _calculateDateForProgress(double targetProgress) {
    final totalDays = goal.targetDate.difference(goal.createdAt).inDays;
    final targetDays = (totalDays * targetProgress).round();
    return goal.createdAt.add(Duration(days: targetDays));
  }

  bool _isBehindSchedule(double targetProgress, DateTime targetDate) {
    final now = DateTime.now();
    if (now.isAfter(targetDate)) {
      final currentProgress = goal.progress;
      return currentProgress < targetProgress;
    }
    return false;
  }

  bool _hasRiskZones(double progress) {
    final now = DateTime.now();
    final elapsed = now.difference(goal.createdAt).inDays;
    final total = goal.targetDate.difference(goal.createdAt).inDays;
    if (total <= 0) return false;
    final expectedProgress = elapsed / total;
    return progress < expectedProgress * 0.9; // 90% of expected
  }

  Widget _buildRiskZoneWarning(bool isDark, double progress) {
    final now = DateTime.now();
    final elapsed = now.difference(goal.createdAt).inDays;
    final total = goal.targetDate.difference(goal.createdAt).inDays;
    final expectedProgress = total > 0 ? elapsed / total : 0.0;
    final shortfall = (expectedProgress * 0.9) - progress;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Behind schedule by ${(shortfall * 100).toStringAsFixed(0)}%. Consider increasing contributions.',
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Milestone {
  final double progress;
  final String label;
  final DateTime date;

  _Milestone(this.progress, this.label, this.date);
}
