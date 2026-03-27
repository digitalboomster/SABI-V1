import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../models/stress_scenario.dart';
import '../services/stress_test_service.dart';

/// Stress Testing Screen
/// Shows portfolio resilience under different crisis scenarios
class StressTestScreen extends StatefulWidget {
  final RiskProfile riskProfile;

  const StressTestScreen({
    super.key,
    required this.riskProfile,
  });

  @override
  State<StressTestScreen> createState() => _StressTestScreenState();
}

class _StressTestScreenState extends State<StressTestScreen> {
  final StressTestService _service = StressTestService();
  List<StressScenario> _scenarios = [];
  StressScenario? _selectedScenario;
  StressTestResult? _result;
  bool _isRunning = false;

  @override
  void initState() {
    super.initState();
    _scenarios = _service.getScenarios();
  }

  Future<void> _runStressTest() async {
    if (_selectedScenario == null) return;

    setState(() {
      _isRunning = true;
    });

    Future.delayed(const Duration(milliseconds: 2000), () async {
      final result = await _service.runStressTest(_selectedScenario!, widget.riskProfile);
      if (mounted) {
        setState(() {
          _result = result;
          _isRunning = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Stress Testing',
          style: AppTypography.titleLarge.copyWith(
            color: isDark
                ? AppColors.darkTextPrimary
                : AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.lg),

              // Headline
              Text(
                'What if 2008 happens again?',
                style: AppTypography.displaySmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Test your portfolio\'s resilience under crisis scenarios',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Scenario Selection
              Text(
                'Select Scenario',
                style: AppTypography.titleLarge.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              ..._scenarios.map((scenario) {
                final isSelected = _selectedScenario?.id == scenario.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedScenario = scenario;
                        _result = null;
                      });
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: OriginCard(
                      backgroundColor: isSelected
                          ? (isDark
                              ? AppColors.gold.withOpacity(0.1)
                              : AppColors.charcoal.withOpacity(0.05))
                          : null,
                      child: Row(
                        children: [
                          // Icon
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: (isDark ? AppColors.gold : AppColors.charcoal)
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                scenario.icon,
                                style: const TextStyle(fontSize: 28),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),

                          // Details
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  scenario.name,
                                  style: AppTypography.titleMedium.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  scenario.description,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Market drop: ${scenario.marketDropPercent.toStringAsFixed(0)}% • Duration: ${scenario.durationMonths} months',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextTertiary
                                        : AppColors.textTertiary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Selection indicator
                          if (isSelected)
                            Icon(
                              Icons.check_circle,
                              color: isDark ? AppColors.gold : AppColors.charcoal,
                              size: 24,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),

              const SizedBox(height: AppSpacing.xl),

              // Run Test Button
              OriginButton(
                text: 'Run Stress Test',
                onPressed: _selectedScenario != null && !_isRunning
                    ? _runStressTest
                    : null,
                isLoading: _isRunning,
              ),

              // Results
              if (_result != null) ...[
                const SizedBox(height: AppSpacing.xxl),
                _buildResults(_result!, isDark),
              ],

              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResults(StressTestResult result, bool isDark) {
    final lossColor = result.portfolioLossPercent < 0
        ? AppColors.error
        : AppColors.success;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Resilience Rating
        OriginCard(
          child: Column(
            children: [
              Text(
                'Resilience Rating',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: _getRatingColor(result.resilienceRating, isDark)
                      .withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _getRatingColor(result.resilienceRating, isDark),
                    width: 2,
                  ),
                ),
                child: Text(
                  result.resilienceRating,
                  style: AppTypography.displayMedium.copyWith(
                    color: _getRatingColor(result.resilienceRating, isDark),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        // Portfolio Impact
        OriginCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Portfolio Impact',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Before
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Portfolio Value (Before)',
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '₦${(result.portfolioValueBefore / 1000).toStringAsFixed(0)}K',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // After
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Portfolio Value (After)',
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '₦${(result.portfolioValueAfter / 1000).toStringAsFixed(0)}K',
                    style: AppTypography.titleMedium.copyWith(
                      color: lossColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              const SizedBox(height: AppSpacing.md),

              // Loss/Gain
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Impact',
                    style: AppTypography.titleSmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${result.portfolioLossPercent >= 0 ? "+" : ""}${result.portfolioLossPercent.toStringAsFixed(1)}%',
                    style: AppTypography.displaySmall.copyWith(
                      color: lossColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        // Recovery Timeline
        OriginCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.timeline,
                    size: 24,
                    color: isDark ? AppColors.gold : AppColors.charcoal,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Recovery Timeline',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Estimated recovery time: ${result.portfolioRecoveryMonths.toStringAsFixed(0)} months',
                style: AppTypography.bodyLarge.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        // Analysis
        OriginCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 24,
                    color: isDark ? AppColors.gold : AppColors.charcoal,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'AI Analysis',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                result.analysis,
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        // Action Button
        OriginButton(
          text: 'Back to Portfolio',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Color _getRatingColor(String rating, bool isDark) {
    switch (rating) {
      case 'Excellent':
        return AppColors.success;
      case 'Good':
        return const Color(0xFF10B981);
      case 'Fair':
        return const Color(0xFFF59E0B);
      case 'Poor':
        return AppColors.error;
      default:
        return isDark ? AppColors.gold : AppColors.charcoal;
    }
  }
}

