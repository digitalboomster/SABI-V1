import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../services/emotional_spend_detector.dart';
import '../services/budget_storage_service.dart';
import '../../savings/services/emotional_transaction_service.dart';
import '../../../core/di/service_locator.dart';

/// Emotional Spend Reflection Screen
/// Non-judgmental analysis of emotional spending patterns
class EmotionalSpendReflectionScreen extends StatefulWidget {
  const EmotionalSpendReflectionScreen({super.key});

  @override
  State<EmotionalSpendReflectionScreen> createState() => _EmotionalSpendReflectionScreenState();
}

class _EmotionalSpendReflectionScreenState extends State<EmotionalSpendReflectionScreen> {
  final EmotionalSpendDetector _detector = EmotionalSpendDetector();
  final BudgetStorageService _budgetStorage = BudgetStorageService();
  final EmotionalTransactionService _emotionalService = ServiceLocator().emotionalTransactionService;
  
  Map<String, EmotionalSpendingPattern>? _patterns;
  dynamic _emotionalData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final patterns = await _detector.detectEnvelopePatterns();
      final emotionalData = await _emotionalService.getEmotionalSpendingData();
      
      setState(() {
        _patterns = patterns;
        _emotionalData = emotionalData;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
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
          'Spending Reflection',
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
                onRefresh: _loadData,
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
                            'Understanding Your Patterns',
                            style: AppTypography.headlineSmall.copyWith(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'This is a safe space to reflect on your spending. No judgment, just insights to help you make better decisions.',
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
                    // Emotional Breakdown
                    if (_emotionalData != null) ...[
                      Text(
                        'Emotional Patterns',
                        style: AppTypography.titleMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      OriginCard(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your spending is driven by:',
                              style: AppTypography.bodyMedium.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            // Would display emotional breakdown chart here
                            Text(
                              'Dominant emotion: ${_emotionalData.dominantEmotion?.toString() ?? "Neutral"}',
                              style: AppTypography.bodyLarge.copyWith(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                    // Envelope Patterns
                    if (_patterns != null && _patterns!.isNotEmpty) ...[
                      Text(
                        'Envelope Insights',
                        style: AppTypography.titleMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ..._patterns!.values.map((pattern) => Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.md),
                            child: _buildPatternCard(pattern, isDark),
                          )),
                    ],
                    // Reflection Prompts
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Reflection Questions',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OriginCard(
                      padding: const EdgeInsets.all(AppSpacing.cardPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildReflectionQuestion(
                            'What was happening when you spent more than usual?',
                            isDark,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _buildReflectionQuestion(
                            'How did you feel before making those purchases?',
                            isDark,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _buildReflectionQuestion(
                            'What could you do differently next time?',
                            isDark,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildPatternCard(EmotionalSpendingPattern pattern, bool isDark) {
    final riskColor = pattern.riskLevel == EmotionalSpendRiskLevel.high
        ? AppColors.error
        : pattern.riskLevel == EmotionalSpendRiskLevel.medium
            ? AppColors.warning
            : AppColors.success;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  pattern.envelopeName,
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: riskColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  pattern.riskLevel.name.toUpperCase(),
                  style: AppTypography.labelSmall.copyWith(
                    color: riskColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (pattern.isAccelerating)
            Row(
              children: [
                Icon(
                  Icons.trending_up,
                  size: 16,
                  color: AppColors.warning,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Spending ${(pattern.spendingVelocity * 100).toStringAsFixed(0)}% faster than usual',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
          if (pattern.hasImpulsePattern) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Icon(
                  Icons.flash_on,
                  size: 16,
                  color: AppColors.error,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Impulse spending pattern detected',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.error,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReflectionQuestion(String question, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.help_outline,
          size: 20,
          color: isDark
              ? AppColors.darkTextSecondary
              : AppColors.textSecondary,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            question,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
