import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../portfolio/models/portfolio_holding.dart' as holdings;
import '../../portfolio/services/portfolio_service.dart';
import '../../../core/di/service_locator.dart';
import '../../portfolio/repositories/firestore_portfolio_repository.dart';
import '../models/tax_analysis.dart';
import '../services/tax_optimization_service.dart';
import '../services/tax_loss_harvesting_service.dart';
import '../services/tax_efficient_rebalance_service.dart';

/// Tax Optimization Dashboard
/// Comprehensive view of tax implications and optimization opportunities
class TaxOptimizationDashboard extends StatefulWidget {
  const TaxOptimizationDashboard({super.key});

  @override
  State<TaxOptimizationDashboard> createState() =>
      _TaxOptimizationDashboardState();
}

class _TaxOptimizationDashboardState extends State<TaxOptimizationDashboard> {
  final TaxOptimizationService _taxService = TaxOptimizationService();
  final TaxLossHarvestingService _harvestingService =
      TaxLossHarvestingService();
  final TaxEfficientRebalanceService _rebalanceService =
      TaxEfficientRebalanceService();
  final PortfolioService _portfolioService = PortfolioService();

  TaxAnalysis? _taxAnalysis;
  List<TaxLossHarvestingOpportunity>? _harvestingOpportunities;
  bool _isLoading = true;
  double? _annualIncome;
  int? _age;

  @override
  void initState() {
    super.initState();
    _loadTaxAnalysis();
  }

  Future<void> _loadTaxAnalysis() async {
    setState(() => _isLoading = true);

    try {
      // Get current portfolio from repository
      final portfolioRepo = ServiceLocator().portfolioRepository;
      holdings.PortfolioSummary? portfolio;
      
      if (portfolioRepo is FirestorePortfolioRepository) {
        portfolio = await portfolioRepo.getCurrentPortfolioAsync();
      } else {
        portfolio = portfolioRepo.getCurrentPortfolio();
      }
      
      if (portfolio == null) {
        setState(() => _isLoading = false);
        return;
      }

      // Get user profile (would come from user service in production)
      // For now, using defaults
      _annualIncome = 5000000.0; // ₦5M default
      _age = 35; // Default age

      // Analyze tax implications
      final analysis = await _taxService.analyzeTaxImplications(
        portfolio: portfolio,
        annualIncome: _annualIncome,
        age: _age,
      );

      // Get harvesting opportunities
      final realizedGains = portfolio.totalGainLoss > 0
          ? portfolio.totalGainLoss * 0.3
          : 0.0; // Estimate
      final opportunities = await _harvestingService.identifyOpportunities(
        portfolio: portfolio,
        realizedGains: realizedGains,
      );

      setState(() {
        _taxAnalysis = analysis;
        _harvestingOpportunities = opportunities;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading tax analysis: $e')),
        );
      }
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
          'Tax Optimization',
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
                onRefresh: _loadTaxAnalysis,
                child: _taxAnalysis == null
                    ? Center(
                        child: Text(
                          'No portfolio found',
                          style: AppTypography.bodyLarge,
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Tax Summary Card
                            _buildTaxSummaryCard(
                              isDark: isDark,
                              currencyFormatter: currencyFormatter,
                            ),

                            const SizedBox(height: AppSpacing.md),

                            // Tax Savings Card
                            _buildTaxSavingsCard(
                              isDark: isDark,
                              currencyFormatter: currencyFormatter,
                            ),

                            const SizedBox(height: AppSpacing.md),

                            // Tax-Loss Harvesting Section
                            if (_harvestingOpportunities != null &&
                                _harvestingOpportunities!.isNotEmpty)
                              _buildHarvestingSection(
                                isDark: isDark,
                                currencyFormatter: currencyFormatter,
                              ),

                            const SizedBox(height: AppSpacing.md),

                            // Recommendations Section
                            _buildRecommendationsSection(
                              isDark: isDark,
                              currencyFormatter: currencyFormatter,
                            ),

                            const SizedBox(height: AppSpacing.md),

                            // Opportunities Section
                            _buildOpportunitiesSection(
                              isDark: isDark,
                              currencyFormatter: currencyFormatter,
                            ),
                          ],
                        ),
                      ),
              ),
      ),
    );
  }

  Widget _buildTaxSummaryCard({
    required bool isDark,
    required NumberFormat currencyFormatter,
  }) {
    if (_taxAnalysis == null) return const SizedBox.shrink();

    return OriginCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tax Summary',
            style: AppTypography.titleMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Tax Liability',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    currencyFormatter.format(_taxAnalysis!.currentTaxLiability),
                    style: AppTypography.headlineSmall.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'After-Tax Returns',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    currencyFormatter.format(_taxAnalysis!.afterTaxReturns),
                    style: AppTypography.headlineSmall.copyWith(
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
    );
  }

  Widget _buildTaxSavingsCard({
    required bool isDark,
    required NumberFormat currencyFormatter,
  }) {
    if (_taxAnalysis == null) return const SizedBox.shrink();

    return OriginCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Potential Tax Savings',
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '₦${(_taxAnalysis!.potentialSavings / 1000).toStringAsFixed(0)}K/year',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'By implementing tax optimization strategies, you could save up to '
            '${currencyFormatter.format(_taxAnalysis!.potentialSavings)} annually.',
            style: AppTypography.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildHarvestingSection({
    required bool isDark,
    required NumberFormat currencyFormatter,
  }) {
    if (_harvestingOpportunities == null ||
        _harvestingOpportunities!.isEmpty) {
      return const SizedBox.shrink();
    }

    final totalSavings = _harvestingOpportunities!.fold<double>(
      0.0,
      (sum, opp) => sum + opp.potentialTaxSavings,
    );

    return OriginCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tax-Loss Harvesting',
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${_harvestingOpportunities!.length} opportunities',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Potential savings: ${currencyFormatter.format(totalSavings)}',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.success,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ..._harvestingOpportunities!.take(3).map((opp) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            opp.holding.symbol,
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Loss: ${currencyFormatter.format(opp.unrealizedLoss)}',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      currencyFormatter.format(opp.potentialTaxSavings),
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )),
          if (_harvestingOpportunities!.length > 3)
            TextButton(
              onPressed: () {
                // Navigate to detailed harvesting screen
              },
              child: Text('View all ${_harvestingOpportunities!.length} opportunities'),
            ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsSection({
    required bool isDark,
    required NumberFormat currencyFormatter,
  }) {
    if (_taxAnalysis == null || _taxAnalysis!.recommendations.isEmpty) {
      return const SizedBox.shrink();
    }

    return OriginCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recommendations',
            style: AppTypography.titleMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ..._taxAnalysis!.recommendations.map((rec) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            rec.title,
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: rec.priority == TaxRecommendationPriority.high
                                ? AppColors.error.withOpacity(0.1)
                                : rec.priority == TaxRecommendationPriority.medium
                                    ? AppColors.warning.withOpacity(0.1)
                                    : AppColors.info.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            rec.priority.toString().split('.').last.toUpperCase(),
                            style: AppTypography.bodySmall.copyWith(
                              color: rec.priority == TaxRecommendationPriority.high
                                  ? AppColors.error
                                  : rec.priority == TaxRecommendationPriority.medium
                                      ? AppColors.warning
                                      : AppColors.info,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      rec.description,
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Estimated savings: ${currencyFormatter.format(rec.estimatedSavings)}',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (rec.deadline != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Deadline: ${DateFormat('MMM dd, yyyy').format(rec.deadline!)}',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildOpportunitiesSection({
    required bool isDark,
    required NumberFormat currencyFormatter,
  }) {
    if (_taxAnalysis == null || _taxAnalysis!.opportunities.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Optimization Opportunities',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            childAspectRatio: 0.85,
          ),
          itemCount: _taxAnalysis!.opportunities.length,
          itemBuilder: (context, index) {
            final opp = _taxAnalysis!.opportunities[index];
            return _buildVisualOpportunityCard(opp, isDark, currencyFormatter);
          },
        ),
      ],
    );
  }

  Widget _buildVisualOpportunityCard(
    TaxOpportunity opp,
    bool isDark,
    NumberFormat currencyFormatter,
  ) {
    // Get icon based on opportunity type
    IconData icon;
    Color iconColor;
    
    if (opp.description.toLowerCase().contains('loss')) {
      icon = Icons.trending_down;
      iconColor = AppColors.error;
    } else if (opp.description.toLowerCase().contains('sukuk') || 
               opp.description.toLowerCase().contains('shariah')) {
      icon = Icons.mosque;
      iconColor = AppColors.brandPrimary;
    } else if (opp.description.toLowerCase().contains('pension')) {
      icon = Icons.account_balance_wallet;
      iconColor = AppColors.brandMint;
    } else if (opp.description.toLowerCase().contains('rebalance')) {
      icon = Icons.swap_horiz;
      iconColor = AppColors.brandAmber;
    } else {
      icon = Icons.savings;
      iconColor = AppColors.success;
    }

    // Extract short title (first 3-4 words)
    final words = opp.description.split(' ');
    final shortTitle = words.length > 4 
        ? '${words.take(4).join(' ')}...'
        : opp.description;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Icon
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const Spacer(),
          // Savings amount (BIG)
          Text(
            currencyFormatter.format(opp.potentialSavings),
            style: AppTypography.headlineMedium.copyWith(
              color: AppColors.success,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          // Short title
          Text(
            shortTitle,
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          // Action hint (minimal)
          Text(
            opp.action.split(' ').take(3).join(' '),
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.brandPrimary,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
