import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';

class OnboardingStepFrame extends StatelessWidget {
  const OnboardingStepFrame({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.title,
    required this.subtitle,
    required this.child,
    this.personaMessage =
        'Bee is tailoring your experience in the background. Stay with us for a minute.',
    this.heroIcon = Icons.auto_awesome,
  });

  final int currentStep;
  final int totalSteps;
  final String title;
  final String subtitle;
  final String personaMessage;
  final IconData heroIcon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildProgressHeader(isDark),
        const SizedBox(height: AppSpacing.lg),
        OriginCard(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHero(isDark),
              const SizedBox(height: AppSpacing.xl),
              _buildPersonaBubble(isDark),
              const SizedBox(height: AppSpacing.xl),
              child,
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressHeader(bool isDark) {
    final progress = (currentStep / totalSteps).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Step $currentStep of $totalSteps',
              style: AppTypography.bodyMedium.copyWith(
                color:
                    isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
            Text(
              '${(progress * 100).round()}%',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.md),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: isDark
                ? AppColors.darkSurfaceElevated
                : AppColors.surfaceMuted,
            valueColor: AlwaysStoppedAnimation<Color>(
              isDark ? AppColors.brandMint : AppColors.brandPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHero(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: (isDark ? AppColors.brandMint : AppColors.brandPrimary)
                .withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            heroIcon,
            size: 42,
            color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTypography.displaySmall.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: AppTypography.bodyLarge.copyWith(
            color:
                isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildPersonaBubble(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSpacing.cardBorderRadius),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.borderLight,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark
                  ? AppColors.brandMint.withOpacity(0.15)
                  : AppColors.brandPrimary.withOpacity(0.15),
            ),
            child: Icon(
              Icons.bolt_rounded,
              color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              personaMessage,
              style: AppTypography.bodyMedium.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

