import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../core/services/mock_data_service.dart';

/// Compare mock personas side-by-side (demo only)
class CompareMockPortfoliosScreen extends StatelessWidget {
  final String leftPersonaId;
  final String rightPersonaId;

  const CompareMockPortfoliosScreen({
    super.key,
    required this.leftPersonaId,
    required this.rightPersonaId,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mockData = MockDataService();
    final left = mockData.getPersonaProfile(leftPersonaId);
    final right = mockData.getPersonaProfile(rightPersonaId);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Compare Mock Portfolios',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Done',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.gold),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),
              Text(
                '${left.name} vs ${right.name}',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'See how personas change mix, returns, and risk.',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              Row(
                children: [
                  Expanded(child: _personaCard(left, isDark)),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: _personaCard(right, isDark)),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              Text(
                'Performance',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  children: [
                    _perfRow('1Y Return', left.perf1Y3Y5Y[0], right.perf1Y3Y5Y[0], isDark),
                    const Divider(),
                    _perfRow('3Y Return', left.perf1Y3Y5Y[1], right.perf1Y3Y5Y[1], isDark),
                    const Divider(),
                    _perfRow('5Y Return', left.perf1Y3Y5Y[2], right.perf1Y3Y5Y[2], isDark),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              Text(
                'Risk & Mix',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  children: [
                    _riskRow('Expected Return', left.expectedReturn, right.expectedReturn, isDark),
                    const SizedBox(height: AppSpacing.sm),
                    _riskRow('Volatility', left.expectedVol, right.expectedVol, isDark),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(child: _allocationList('Allocations', left, isDark)),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: _allocationList('Allocations', right, isDark)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              Text(
                'Summary',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _summaryRow(
                      'Similarities',
                      'Both include stocks and bonds for balance.',
                      isDark,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _summaryRow(
                      'Differences',
                      '${left.name} leans ${left.riskCategory}, while ${right.name} leans ${right.riskCategory}, changing equity vs fixed income share.',
                      isDark,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              OriginButton(
                text: 'Try Another Combo',
                onPressed: () => Navigator.of(context).pop(),
                backgroundColor: AppColors.brandPrimary,
                textColor: Colors.white,
                isFullWidth: true,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }

  Widget _personaCard(PersonaProfile persona, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            persona.name,
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            persona.tagline,
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _pill(persona.riskCategory, isDark),
              const SizedBox(width: AppSpacing.sm),
              _pill('Exp. Return ${(persona.expectedReturn * 100).toStringAsFixed(0)}%', isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pill(String text, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.neutral100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: AppTypography.labelSmall.copyWith(
          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _perfRow(String label, double left, double right, bool isDark) {
    String fmt(double v) => '${(v * 100).toStringAsFixed(1)}%';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          fmt(left),
          style: AppTypography.bodyMedium.copyWith(
            color: left >= 0 ? AppColors.success : AppColors.error,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Text(
          fmt(right),
          style: AppTypography.bodyMedium.copyWith(
            color: right >= 0 ? AppColors.success : AppColors.error,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _riskRow(String label, double left, double right, bool isDark) {
    String fmt(double v) => '${(v * 100).toStringAsFixed(0)}%';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          fmt(left),
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.gold,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Text(
          fmt(right),
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.success,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _allocationList(String title, PersonaProfile persona, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${persona.name} $title',
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...persona.recommendation.allocations.take(3).map(
          (a) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${a.assetClass}: ${a.percentage.toStringAsFixed(0)}%',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(String title, String body, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          body,
          style: AppTypography.bodySmall.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

