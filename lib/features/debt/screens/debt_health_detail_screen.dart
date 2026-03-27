import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../services/debt_health_score.dart';
import '../services/debt_storage_service.dart';

/// Debt Health Detail Screen - Breakdown of debt health score
class DebtHealthDetailScreen extends StatefulWidget {
  const DebtHealthDetailScreen({super.key});

  @override
  State<DebtHealthDetailScreen> createState() => _DebtHealthDetailScreenState();
}

class _DebtHealthDetailScreenState extends State<DebtHealthDetailScreen> {
  final DebtStorageService _storage = DebtStorageService();
  DebtHealthResult? _healthResult;
  bool _isLoading = true;
  double _monthlyIncome = 300000.0; // Mock - would come from user profile

  @override
  void initState() {
    super.initState();
    _loadHealthScore();
  }

  Future<void> _loadHealthScore() async {
    setState(() => _isLoading = true);
    try {
      final debts = await _storage.getDebts();
      final result = DebtHealthScore.calculateHealthScore(debts, _monthlyIncome);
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
            'Debt Health',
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
            'Debt Health',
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
          'Debt Health',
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

  Widget _buildOverallScore(DebtHealthResult result, bool isDark) {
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

  Widget _buildMetrics(DebtHealthResult result, bool isDark) {
    final currencyFormatter = NumberFormat('#,##0.00');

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
          _buildMetricRow(
            'Debt-to-Income Ratio',
            '${result.debtToIncomeRatio.toStringAsFixed(1)}%',
            result.debtToIncomeRatio <= 30 ? AppColors.success : AppColors.warning,
            isDark,
          ),
          _buildMetricRow(
            'Payment Coverage',
            '${result.paymentCoverage.toStringAsFixed(1)}x',
            result.paymentCoverage >= 1.5 ? AppColors.success : AppColors.warning,
            isDark,
          ),
          _buildMetricRow(
            'Months to Freedom',
            result.monthsToFreedom < 600
                ? '${(result.monthsToFreedom / 12).toStringAsFixed(1)} years'
                : 'N/A',
            result.monthsToFreedom <= 36 ? AppColors.success : AppColors.warning,
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, String value, Color valueColor, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFactors(DebtHealthResult result, bool isDark) {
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
          if (result.factors.isEmpty)
            Text(
              'All metrics are healthy!',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.success,
              ),
            )
          else
            ...result.factors.map((factor) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.warning,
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
