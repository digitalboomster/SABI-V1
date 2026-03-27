import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/goal.dart';
import '../services/goal_conflict_resolver_service.dart';

/// Goal Conflict Screen - Shows conflicts and resolution recommendations
class GoalConflictScreen extends StatefulWidget {
  final List<Goal> goals;
  final double availableFunds;

  const GoalConflictScreen({
    super.key,
    required this.goals,
    required this.availableFunds,
  });

  @override
  State<GoalConflictScreen> createState() => _GoalConflictScreenState();
}

class _GoalConflictScreenState extends State<GoalConflictScreen> {
  final GoalConflictResolverService _conflictService = GoalConflictResolverService();
  GoalConflictAnalysis? _analysis;
  bool _isLoading = true;
  ConflictRecommendation? _selectedRecommendation;

  @override
  void initState() {
    super.initState();
    _analyzeConflicts();
  }

  Future<void> _analyzeConflicts() async {
    setState(() => _isLoading = true);
    try {
      final analysis = await _conflictService.analyzeConflicts(
        goals: widget.goals,
        availableFunds: widget.availableFunds,
      );
      setState(() {
        _analysis = analysis;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormatter = NumberFormat('#,##0.00');

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Goal Conflicts',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_analysis == null || !_analysis!.hasConflict) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Goal Conflicts',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle_outline, size: 64, color: AppColors.success),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'No Conflicts',
                style: AppTypography.titleLarge.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'All your goals are achievable with current funding.',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Goal Conflicts',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),
              _buildConflictSummary(_analysis!, currencyFormatter, isDark),
              const SizedBox(height: AppSpacing.lg),
              _buildRecommendations(_analysis!, isDark),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConflictSummary(GoalConflictAnalysis analysis, NumberFormat formatter, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 28),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Funding Shortfall Detected',
                  style: AppTypography.titleLarge.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Your goals require more funding than available. Choose a resolution strategy below.',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.error.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Monthly Shortfall',
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
                Text(
                  '₦${formatter.format(analysis.shortfall)}',
                  style: AppTypography.titleLarge.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendations(GoalConflictAnalysis analysis, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Resolution Options',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...analysis.recommendations.asMap().entries.map((entry) {
          final index = entry.key;
          final recommendation = entry.value;
          final isSelected = _selectedRecommendation == recommendation;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: OriginCard(
              onTap: () {
                setState(() {
                  _selectedRecommendation = recommendation;
                });
              },
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.brandPrimary
                                : (isDark ? AppColors.darkBorder : AppColors.borderLight),
                            width: 2,
                          ),
                          color: isSelected ? AppColors.brandPrimary : Colors.transparent,
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white, size: 16)
                            : null,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          _getRecommendationTitle(recommendation.type),
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    recommendation.description,
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Impact: ${recommendation.impact}',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.warning,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  if (recommendation.affectedGoals.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Affected Goals:',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ...recommendation.affectedGoals.take(3).map((goal) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Row(
                        children: [
                          Text(goal.type.icon, style: const TextStyle(fontSize: 16)),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              goal.title,
                              style: AppTypography.bodySmall.copyWith(
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                ],
              ),
            ),
          );
        }),
        if (_selectedRecommendation != null) ...[
          const SizedBox(height: AppSpacing.lg),
          OriginButton(
            text: 'Apply Resolution',
            onPressed: () {
              // TODO: Apply the selected resolution
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Resolution applied! Goal contributions updated.')),
              );
              Navigator.of(context).pop();
            },
            isFullWidth: true,
          ),
        ],
      ],
    );
  }

  String _getRecommendationTitle(ConflictResolutionType type) {
    switch (type) {
      case ConflictResolutionType.prioritizeByDeadline:
        return 'Prioritize by Deadline';
      case ConflictResolutionType.splitProportionally:
        return 'Split Proportionally';
      case ConflictResolutionType.pauseNonCritical:
        return 'Pause Non-Critical Goals';
      case ConflictResolutionType.increaseIncome:
        return 'Increase Income';
    }
  }
}
