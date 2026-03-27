import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/budget_ritual.dart';
import '../services/budget_ritual_service.dart';
import '../widgets/ritual_check_in_card.dart';

/// Budget Ritual Screen
/// Displays rituals, completion streaks, and allows check-ins
class BudgetRitualScreen extends StatefulWidget {
  const BudgetRitualScreen({super.key});

  @override
  State<BudgetRitualScreen> createState() => _BudgetRitualScreenState();
}

class _BudgetRitualScreenState extends State<BudgetRitualScreen> {
  final BudgetRitualService _ritualService = BudgetRitualService();
  List<BudgetRitual> _rituals = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRituals();
  }

  Future<void> _loadRituals() async {
    setState(() => _isLoading = true);
    try {
      final rituals = await _ritualService.getRituals();
      if (rituals.isEmpty) {
        // Create default weekly ritual
        final defaultRitual = await _ritualService.createRitual(
          type: BudgetRitualType.weekly,
          scheduledDay: DateTime.now().weekday, // Today's day of week
        );
        rituals.add(defaultRitual);
      }
      setState(() {
        _rituals = rituals;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _completeCheckIn(BudgetRitual ritual) async {
    try {
      final result = await _ritualService.completeCheckIn(ritual);
      
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: Theme.of(context).brightness == Brightness.dark
                ? AppColors.darkSurface
                : AppColors.neutral0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              'Check-In Complete! 🔥',
              style: AppTypography.titleLarge,
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.summary,
                    style: AppTypography.bodyMedium,
                  ),
                  if (result.insights.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Insights:',
                      style: AppTypography.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ...result.insights.map((insight) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.lightbulb_outline, size: 16),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  insight,
                                  style: AppTypography.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                  if (result.suggestions.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Suggestions:',
                      style: AppTypography.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ...result.suggestions.map((suggestion) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.arrow_forward, size: 16),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  suggestion,
                                  style: AppTypography.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                ],
              ),
            ),
            actions: [
              OriginButton(
                text: 'Great!',
                onPressed: () {
                  Navigator.of(context).pop();
                  _loadRituals();
                },
                isFullWidth: true,
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error completing check-in: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Budget Rituals',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadRituals,
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenPadding,
                  ),
                  children: [
                    const SizedBox(height: AppSpacing.lg),
                    // Header
                    OriginCard(
                      padding: const EdgeInsets.all(AppSpacing.cardPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Stay on Track',
                            style: AppTypography.headlineSmall.copyWith(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Regular check-ins help you stay aware of your spending and make better financial decisions.',
                            style: AppTypography.bodyMedium.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    // Rituals List
                    if (_rituals.isEmpty)
                      Center(
                        child: Text(
                          'No rituals yet. Create one to get started!',
                          style: AppTypography.bodyMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      )
                    else
                      ..._rituals.map((ritual) {
                        final isDue = ritual.isDue;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: RitualCheckInCard(
                            ritual: ritual,
                            isDue: isDue,
                            onCheckIn: () => _completeCheckIn(ritual),
                          ),
                        );
                      }),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
      ),
    );
  }
}
