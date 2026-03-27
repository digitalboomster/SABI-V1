import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../services/savings_health_score_service.dart';
import '../services/savings_wallet_service.dart';
import '../../portfolio/services/virtual_wallet_service.dart';
import '../../budget/services/safe_to_spend_service.dart';

/// Savings Health Detail Screen - Breakdown of savings health score
class SavingsHealthDetailScreen extends StatefulWidget {
  const SavingsHealthDetailScreen({super.key});

  @override
  State<SavingsHealthDetailScreen> createState() => _SavingsHealthDetailScreenState();
}

class _SavingsHealthDetailScreenState extends State<SavingsHealthDetailScreen> {
  final SavingsHealthScoreService _healthScoreService = SavingsHealthScoreService(
    SavingsWalletService(),
  );
  SavingsHealthResult? _healthResult;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHealthScore();
  }

  Future<void> _loadHealthScore() async {
    setState(() => _isLoading = true);
    try {
      final result = await _healthScoreService.calculateHealthScore();
      setState(() {
        _healthResult = result;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Savings Health',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_healthResult == null) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Savings Health',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
        ),
        body: const Center(child: Text('Unable to load health score')),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Savings Health',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.brandPrimary,
          onRefresh: _loadHealthScore,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.lg),
                _buildOverallScore(_healthResult!, isDark),
                const SizedBox(height: AppSpacing.lg),
                _buildMetrics(_healthResult!, isDark),
                const SizedBox(height: AppSpacing.lg),
                _buildFactors(_healthResult!, isDark),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverallScore(SavingsHealthResult result, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                result.score.toStringAsFixed(0),
                style: AppTypography.displayLarge.copyWith(
                  color: AppColors.brandPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '/100',
                style: AppTypography.titleLarge.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            result.status,
            style: AppTypography.titleMedium.copyWith(
              color: _getStatusColor(result.status),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetrics(SavingsHealthResult result, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Metrics',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildMetricRow('Liquidity', result.liquidityScore, isDark),
          _buildMetricRow('Resilience', result.resilienceScore, isDark),
          _buildMetricRow('Diversification', result.diversificationScore, isDark),
          _buildMetricRow('Consistency', result.consistencyScore, isDark),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, double score, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              Text(
                '${score.toStringAsFixed(0)}/100',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          LinearProgressIndicator(
            value: score / 100,
            backgroundColor: isDark ? AppColors.darkBorder : AppColors.neutral100,
            valueColor: AlwaysStoppedAnimation<Color>(
              score >= 60 ? AppColors.success : (score >= 40 ? AppColors.warning : AppColors.error),
            ),
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
        ],
      ),
    );
  }

  Widget _buildFactors(SavingsHealthResult result, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Factors',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...result.factors.map((factor) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  factor.toLowerCase().contains('healthy') || factor.toLowerCase().contains('good')
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                  color: factor.toLowerCase().contains('healthy') || factor.toLowerCase().contains('good')
                      ? AppColors.success
                      : AppColors.warning,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    factor,
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          )).toList(),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Excellent':
        return AppColors.success;
      case 'Good':
        return AppColors.brandMint;
      case 'Fair':
        return AppColors.warning;
      default:
        return AppColors.error;
    }
  }
}
