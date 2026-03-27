import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../services/fx_gold_router_service.dart';
import '../../portfolio/screens/portfolio_screen.dart';

/// FX/Gold Routing Screen
/// Shows NGN exposure and allows routing to USD/Gold/Ethical savings
class FXGoldRoutingScreen extends StatefulWidget {
  const FXGoldRoutingScreen({super.key});

  @override
  State<FXGoldRoutingScreen> createState() => _FXGoldRoutingScreenState();
}

class _FXGoldRoutingScreenState extends State<FXGoldRoutingScreen> {
  final FXGoldRouterService _routerService = FXGoldRouterService();
  FXGoldRoutingRecommendation? _recommendation;
  bool _isLoading = true;
  bool _isExecuting = false;
  bool _shariahPreference = false;

  @override
  void initState() {
    super.initState();
    _loadRecommendation();
  }

  Future<void> _loadRecommendation() async {
    setState(() => _isLoading = true);
    try {
      final recommendation = await _routerService.analyzeAndRecommend(
        shariahPreference: _shariahPreference,
      );
      setState(() {
        _recommendation = recommendation;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _executeRouting(RoutingOption option) async {
    setState(() => _isExecuting = true);

    try {
      await _routerService.executeRouting(option);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Successfully routed ₦${NumberFormat('#,##0').format(option.recommendedAmount)} to ${option.productName}',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        
        // Refresh recommendation
        _loadRecommendation();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error routing funds: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExecuting = false);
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
          'FX & Gold Routing',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _recommendation == null
                ? Center(
                    child: Text(
                      'Unable to generate routing recommendations',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: AppSpacing.lg),
                        // Current Exposure
                        OriginCard(
                          padding: const EdgeInsets.all(AppSpacing.cardPadding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Current NGN Exposure',
                                style: AppTypography.titleMedium.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                currencyFormatter.format(_recommendation!.currentNGNExposure),
                                style: AppTypography.headlineMedium.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Estimated inflation risk: ₦${currencyFormatter.format(_recommendation!.inflationRisk)}/year',
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColors.warning,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        // Recommendations
                        if (_recommendation!.recommendations.isNotEmpty) ...[
                          Text(
                            'Recommended Routing',
                            style: AppTypography.titleMedium.copyWith(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ..._recommendation!.recommendations.map((option) => Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                                child: _buildRoutingOption(option, isDark, currencyFormatter),
                              )),
                        ] else
                          OriginCard(
                            padding: const EdgeInsets.all(AppSpacing.cardPadding),
                            child: Text(
                              'No routing recommendations at this time. Keep building your savings!',
                              style: AppTypography.bodyMedium.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        const SizedBox(height: AppSpacing.xl),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildRoutingOption(
    RoutingOption option,
    bool isDark,
    NumberFormat formatter,
  ) {
    final priorityColor = option.priority == RoutingPriority.high
        ? AppColors.error
        : option.priority == RoutingPriority.medium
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.productName,
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      formatter.format(option.recommendedAmount),
                      style: AppTypography.headlineSmall.copyWith(
                        color: priorityColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: priorityColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  option.priority.name.toUpperCase(),
                  style: AppTypography.labelSmall.copyWith(
                    color: priorityColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            option.rationale,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(
                Icons.trending_up,
                size: 16,
                color: AppColors.success,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Expected benefit: ${option.expectedBenefit}',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          OriginButton(
            text: 'Route to ${option.productName}',
            onPressed: _isExecuting ? null : () => _executeRouting(option),
            isFullWidth: true,
            isLoading: _isExecuting,
          ),
        ],
      ),
    );
  }
}
