import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/health_score.dart';
import '../widgets/bee_hive_visualization.dart';
import 'portfolio_explain_screen.dart';

class PortfolioHealthDetailsScreen extends StatelessWidget {
  final PortfolioHealthScore score;

  const PortfolioHealthDetailsScreen({
    super.key,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Portfolio health',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          children: [
            const SizedBox(height: AppSpacing.md),
            OriginCard(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                children: [
                  BeeHiveVisualization(healthScore: score, size: 210),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'What this means',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _summaryFor(score),
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _metricsCard(isDark),
            const SizedBox(height: AppSpacing.lg),
            _factorsCard(isDark),
            if (score.warnings.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              _warningsCard(isDark),
            ],
            const SizedBox(height: AppSpacing.xxl),
            OriginButton(
              text: 'Explain this score',
              icon: Icons.auto_awesome_outlined,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PortfolioExplainScreen(score: score),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            OriginButton(
              text: 'Done',
              isOutlined: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  String _summaryFor(PortfolioHealthScore score) {
    switch (score.status) {
      case 'Excellent':
        return 'Strong structure and good resilience. Keep your drift low and your liquidity steady.';
      case 'Good':
        return 'Healthy overall. There’s room to improve diversification or liquidity efficiency.';
      case 'Fair':
        return 'You’re investable, but some risk is unmanaged. Fix the weakest factor first.';
      case 'Needs Attention':
        return 'High fragility detected. Prioritize liquidity, diversification, and rebalancing discipline.';
      default:
        return 'Calibrating your portfolio health.';
    }
  }

  Widget _metricsCard(bool isDark) {
    final m = score.metrics;
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Drivers',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _bar(isDark, 'Diversification', m.diversificationScore),
          _bar(isDark, 'Risk alignment', m.riskAlignmentScore),
          _bar(isDark, 'Performance', m.performanceScore),
          _bar(isDark, 'Rebalancing', m.rebalancingScore),
          _bar(isDark, 'Volatility', m.volatilityScore),
          _bar(isDark, 'Liquidity', m.liquidityScore),
          _bar(isDark, 'Goal progress', m.goalProgressScore),
        ],
      ),
    );
  }

  Widget _factorsCard(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Why',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...score.factors.map((f) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _factorColor(f.status),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          f.name,
                          style: AppTypography.bodyMedium.copyWith(
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${f.score.toStringAsFixed(0)}%',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    f.description,
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Next: ${f.recommendation}',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _warningsCard(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Warnings',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...score.warnings.map((w) {
            final c = _warningColor(w.severity);
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: c),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          w.message,
                          style: AppTypography.bodyMedium.copyWith(
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          w.action,
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _bar(bool isDark, String label, double value) {
    final v = value.clamp(0.0, 100.0);
    final c = v >= 85 ? AppColors.success : (v >= 70 ? AppColors.gold : (v >= 55 ? AppColors.warning : AppColors.error));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                '${v.toStringAsFixed(0)}',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: v / 100,
              minHeight: 8,
              backgroundColor: (isDark ? AppColors.darkBorder : AppColors.neutral200).withValues(alpha: 0.8),
              valueColor: AlwaysStoppedAnimation<Color>(c),
            ),
          ),
        ],
      ),
    );
  }

  Color _factorColor(HealthFactorStatus status) {
    switch (status) {
      case HealthFactorStatus.excellent:
        return AppColors.success;
      case HealthFactorStatus.good:
        return AppColors.gold;
      case HealthFactorStatus.fair:
        return AppColors.warning;
      case HealthFactorStatus.needsAttention:
        return AppColors.error;
    }
  }

  Color _warningColor(PredictiveWarningSeverity severity) {
    switch (severity) {
      case PredictiveWarningSeverity.low:
        return AppColors.gold;
      case PredictiveWarningSeverity.medium:
        return AppColors.warning;
      case PredictiveWarningSeverity.high:
        return AppColors.error;
    }
  }
}

