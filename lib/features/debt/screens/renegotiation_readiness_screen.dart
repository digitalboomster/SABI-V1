import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/debt_item.dart';
import '../services/debt_storage_service.dart';
import '../services/debt_renegotiation_service.dart';
import '../services/debt_health_score.dart';

/// Renegotiation Readiness Screen
/// Shows readiness score, opportunities, and actionable recommendations
class RenegotiationReadinessScreen extends StatefulWidget {
  const RenegotiationReadinessScreen({super.key});

  @override
  State<RenegotiationReadinessScreen> createState() =>
      _RenegotiationReadinessScreenState();
}

class _RenegotiationReadinessScreenState
    extends State<RenegotiationReadinessScreen> {
  final DebtStorageService _storage = DebtStorageService();
  final DebtRenegotiationService _renegotiationService =
      DebtRenegotiationService();
  RenegotiationReadiness? _readiness;
  bool _isLoading = true;
  double _monthlyIncome = 100000.0; // Default, would come from user profile
  int _creditScore = 650; // Default, would come from credit service

  @override
  void initState() {
    super.initState();
    _loadReadiness();
  }

  Future<void> _loadReadiness() async {
    setState(() => _isLoading = true);
    try {
      final debts = await _storage.getDebts();
      final readiness = await _renegotiationService.analyzeReadiness(
        debts: debts,
        monthlyIncome: _monthlyIncome,
        creditScore: _creditScore,
      );
      setState(() {
        _readiness = readiness;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _exportSummary() async {
    if (_readiness == null) return;
    final summary = await _renegotiationService.generateSummaryDocument(
      _readiness!,
    );
    await Clipboard.setData(ClipboardData(text: summary));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Summary copied to clipboard'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormatter = NumberFormat.currency(symbol: '₦', decimalDigits: 0);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Renegotiation Readiness',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (_readiness != null)
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: _exportSummary,
              tooltip: 'Export Summary',
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _readiness == null
                ? Center(
                    child: Text(
                      'Unable to analyze readiness',
                      style: AppTypography.bodyMedium,
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadReadiness,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.screenPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Readiness Score Card
                          _buildScoreCard(_readiness!, isDark),
                          const SizedBox(height: AppSpacing.lg),

                          // Metrics
                          _buildMetricsCard(_readiness!, isDark),
                          const SizedBox(height: AppSpacing.lg),

                          // Opportunities
                          if (_readiness!.opportunities.isNotEmpty) ...[
                            _buildOpportunitiesSection(
                              _readiness!.opportunities,
                              isDark,
                              currencyFormatter,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                          ],

                          // Partner Products
                          if (_readiness!.partnerProducts.isNotEmpty) ...[
                            _buildPartnerProductsSection(
                              _readiness!.partnerProducts,
                              isDark,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                          ],

                          // Recommendations
                          _buildRecommendationsSection(
                            _readiness!.recommendations,
                            isDark,
                          ),
                          const SizedBox(height: AppSpacing.xl),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  Widget _buildScoreCard(RenegotiationReadiness readiness, bool isDark) {
    Color scoreColor;
    if (readiness.score >= 80) {
      scoreColor = AppColors.success;
    } else if (readiness.score >= 60) {
      scoreColor = AppColors.gold;
    } else if (readiness.score >= 40) {
      scoreColor = Colors.orange;
    } else {
      scoreColor = AppColors.error;
    }

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        children: [
          Text(
            'Readiness Score',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            readiness.score.toStringAsFixed(0),
            style: AppTypography.displayLarge.copyWith(
              color: scoreColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            readiness.status,
            style: AppTypography.titleMedium.copyWith(
              color: scoreColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsCard(RenegotiationReadiness readiness, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Financial Metrics',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildMetricRow(
            'Debt-to-Income Ratio',
            '${readiness.debtToIncomeRatio.toStringAsFixed(1)}%',
            isDark,
          ),
          const Divider(),
          _buildMetricRow(
            'Credit Score',
            readiness.creditScore.toString(),
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpportunitiesSection(
    List<RenegotiationOpportunity> opportunities,
    bool isDark,
    NumberFormat currencyFormatter,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Renegotiation Opportunities',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...opportunities.map((opp) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          opp.type == RenegotiationType.consolidation
                              ? Icons.merge_type
                              : Icons.trending_down,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            opp.debtName,
                            style: AppTypography.titleSmall.copyWith(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      opp.description,
                      style: AppTypography.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Current Rate',
                              style: AppTypography.bodySmall.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              '${opp.currentRate.toStringAsFixed(1)}%',
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Potential Rate',
                              style: AppTypography.bodySmall.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              '${opp.potentialRate.toStringAsFixed(1)}%',
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Monthly Savings',
                              style: AppTypography.bodySmall.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              currencyFormatter.format(opp.potentialSavings),
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildPartnerProductsSection(
    List<PartnerProduct> products,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recommended Products',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...products.map((product) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: AppTypography.titleSmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      product.description,
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Interest Rate: ${product.interestRate.toStringAsFixed(1)}%',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '₦${NumberFormat('#,###').format(product.minAmount)} - ₦${NumberFormat('#,###').format(product.maxAmount)}',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildRecommendationsSection(
    List<String> recommendations,
    bool isDark,
  ) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recommendations',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...recommendations.map((rec) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 20,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        rec,
                        style: AppTypography.bodyMedium,
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
