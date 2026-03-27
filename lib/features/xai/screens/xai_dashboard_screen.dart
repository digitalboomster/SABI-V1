import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../portfolio/models/portfolio_allocation.dart';
import '../../portfolio/services/portfolio_service.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../services/ai_explanation_service.dart';

/// XAI (Explainable AI) Dashboard
/// Explains portfolio recommendations transparently - "wow moment" for demos
/// Now uses AI for dynamic, personalized explanations
class XAIDashboardScreen extends StatefulWidget {
  final RiskProfile riskProfile;
  final PortfolioRecommendation portfolio;

  const XAIDashboardScreen({
    super.key,
    required this.riskProfile,
    required this.portfolio,
  });

  @override
  State<XAIDashboardScreen> createState() => _XAIDashboardScreenState();
}

class _XAIDashboardScreenState extends State<XAIDashboardScreen> {
  final AIExplanationService _aiService = AIExplanationService();
  
  String? _portfolioExplanation;
  String? _riskReturnExplanation;
  String? _nigerianMarketExplanation;
  String? _taxExplanation;
  String? _diversificationExplanation;
  Map<String, String> _assetRationales = {};
  
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAIExplanations();
  }

  Future<void> _loadAIExplanations() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load all explanations in parallel
      final results = await Future.wait([
        _aiService.generatePortfolioExplanation(
          riskProfile: widget.riskProfile,
          portfolio: widget.portfolio,
        ),
        _aiService.generateRiskReturnExplanation(
          riskProfile: widget.riskProfile,
          portfolio: widget.portfolio,
        ),
        _aiService.generateNigerianMarketExplanation(
          portfolio: widget.portfolio,
        ),
        _aiService.generateTaxExplanation(
          portfolio: widget.portfolio,
        ),
        _aiService.generateDiversificationExplanation(
          portfolio: widget.portfolio,
        ),
      ]);

      // Load asset-by-asset rationales
      final assetRationales = <String, String>{};
      for (final allocation in widget.portfolio.allocations) {
        final rationale = await _aiService.generateAssetRationale(
          allocation: allocation,
          riskProfile: widget.riskProfile,
        );
        assetRationales[allocation.assetClass] = rationale;
      }

      if (mounted) {
        setState(() {
          _portfolioExplanation = results[0];
          _riskReturnExplanation = results[1];
          _nigerianMarketExplanation = results[2];
          _taxExplanation = results[3];
          _diversificationExplanation = results[4];
          _assetRationales = assetRationales;
          _isLoading = false;
        });
      }
    } catch (e) {
      // Errors are handled by fallback in AI service
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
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
          'Explain This Portfolio',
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
                'Why This Portfolio?',
                style: AppTypography.displaySmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'AI-powered explanations that are transparent and personalized',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Risk Profile Summary
              OriginCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 24,
                          color: isDark ? AppColors.gold : AppColors.charcoal,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          'Your Risk Profile',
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
                      '${widget.riskProfile.riskCategory} • Risk Score: ${(widget.riskProfile.overallRiskScore * 100).toStringAsFixed(0)}%',
                      style: AppTypography.bodyLarge.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                    if (widget.riskProfile.detectedBiases.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: widget.riskProfile.detectedBiases.map((bias) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: (isDark ? AppColors.gold : AppColors.charcoal)
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              bias,
                              style: AppTypography.bodySmall.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),

              // Overall Portfolio Explanation (AI-generated)
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else ...[
                if (_portfolioExplanation != null) ...[
                  // Visual breakdown instead of wordy text
                  _buildVisualPortfolioBreakdown(isDark),
                  const SizedBox(height: AppSpacing.lg),
                ],

                // Asset breakdown is now in visual grid above

                const SizedBox(height: AppSpacing.lg),

                // Risk-Return Visual Summary
                if (_riskReturnExplanation != null) ...[
                  _buildRiskReturnVisual(isDark),
                  const SizedBox(height: AppSpacing.lg),
                ],

                // All other explanations removed - visual breakdown is enough
              ],

              const SizedBox(height: AppSpacing.xxl),

              // Action Button
              OriginButton(
                text: 'Back to Portfolio',
                onPressed: () => Navigator.of(context).pop(),
              ),

              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAssetExplanation(PortfolioAllocation allocation, bool isDark) {
    return OriginCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.gold : AppColors.charcoal)
                      .withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    allocation.icon,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      allocation.assetClass,
                      style: AppTypography.titleSmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${allocation.percentage.toStringAsFixed(0)}% Allocation',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            _assetRationales[allocation.assetClass] ??
                _getAssetExplanation(allocation.assetClass, allocation.percentage),
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  String _getAssetExplanation(String assetClass, double percentage) {
    if (assetClass.contains('Bonds') || assetClass.contains('Fixed Income')) {
      if (percentage >= 50) {
        return 'This high allocation to bonds prioritizes capital preservation and provides stable, predictable returns. It\'s ideal for your conservative risk profile, offering downside protection during market volatility while generating steady income.';
      } else {
        return 'This balanced allocation provides stability and acts as a counterbalance to equity volatility. Bonds offer predictable returns and help protect your portfolio during market downturns.';
      }
    } else if (assetClass.contains('Equities')) {
      if (percentage >= 60) {
        return 'This aggressive equity allocation maximizes growth potential. Equities offer higher returns over the long term, though with increased volatility. Your risk profile indicates you can handle these fluctuations in pursuit of superior returns.';
      } else {
        return 'Equities provide growth potential while remaining balanced with more stable assets. This allocation offers exposure to long-term market gains while maintaining portfolio stability.';
      }
    } else {
      return 'Alternative investments provide diversification beyond traditional stocks and bonds. They offer unique risk-return profiles and can help hedge against inflation and market volatility, enhancing overall portfolio resilience.';
    }
  }

  Widget _buildVisualPortfolioBreakdown(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.brandPrimary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.auto_awesome,
                  color: AppColors.brandPrimary,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Portfolio Breakdown',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          // Visual grid of allocations
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: 1.3,
            ),
            itemCount: widget.portfolio.allocations.length,
            itemBuilder: (context, index) {
              final alloc = widget.portfolio.allocations[index];
              return _buildAllocationCard(alloc, isDark);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAllocationCard(PortfolioAllocation allocation, bool isDark) {
    final color = _getAllocationColor(allocation.assetClass);
    
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Percentage (BIG)
          Text(
            '${allocation.percentage.toStringAsFixed(0)}%',
            style: AppTypography.headlineMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          // Asset class name
          Text(
            allocation.assetClass,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          // Purpose hint (minimal)
          Text(
            _getAllocationPurpose(allocation.assetClass),
            style: AppTypography.labelSmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Color _getAllocationColor(String assetClass) {
    if (assetClass.toLowerCase().contains('equit') || 
        assetClass.toLowerCase().contains('stock')) {
      return AppColors.brandPrimary;
    } else if (assetClass.toLowerCase().contains('bond') || 
               assetClass.toLowerCase().contains('fixed')) {
      return AppColors.brandMint;
    } else if (assetClass.toLowerCase().contains('cash') || 
               assetClass.toLowerCase().contains('money market')) {
      return AppColors.brandAmber;
    } else {
      return AppColors.brandCoral;
    }
  }

  String _getAllocationPurpose(String assetClass) {
    if (assetClass.toLowerCase().contains('equit') || 
        assetClass.toLowerCase().contains('stock')) {
      return 'Growth';
    } else if (assetClass.toLowerCase().contains('bond') || 
               assetClass.toLowerCase().contains('fixed')) {
      return 'Stability';
    } else if (assetClass.toLowerCase().contains('cash') || 
               assetClass.toLowerCase().contains('money market')) {
      return 'Liquidity';
    } else {
      return 'Diversification';
    }
  }

  Widget _buildRiskReturnVisual(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.shield_outlined,
                  color: AppColors.warning,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Risk vs Return',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          // Visual metrics grid
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  'Expected Return',
                  '${widget.portfolio.expectedReturn.toStringAsFixed(1)}%',
                  AppColors.success,
                  isDark,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _buildMetricTile(
                  'Volatility',
                  '${widget.portfolio.expectedVolatility.toStringAsFixed(1)}%',
                  AppColors.warning,
                  isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  'Risk Level',
                  widget.portfolio.riskCategory,
                  AppColors.brandPrimary,
                  isDark,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _buildMetricTile(
                  'Assets',
                  '${widget.portfolio.allocations.length}',
                  AppColors.brandMint,
                  isDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile(String label, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.titleLarge.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

}

