import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/goal.dart';
import '../services/goal_investment_router.dart';
import '../../portfolio/screens/portfolio_screen.dart';

/// Goal Investment Routing Screen
/// Shows current allocation and allows routing goal funds to investments
class GoalInvestmentRoutingScreen extends StatefulWidget {
  final Goal goal;

  const GoalInvestmentRoutingScreen({
    super.key,
    required this.goal,
  });

  @override
  State<GoalInvestmentRoutingScreen> createState() => _GoalInvestmentRoutingScreenState();
}

class _GoalInvestmentRoutingScreenState extends State<GoalInvestmentRoutingScreen> {
  final GoalInvestmentRouter _router = GoalInvestmentRouter();
  GoalRoutingRecommendation? _recommendation;
  bool _isLoading = true;
  bool _isExecuting = false;

  @override
  void initState() {
    super.initState();
    _loadRecommendation();
  }

  Future<void> _loadRecommendation() async {
    setState(() => _isLoading = true);
    try {
      final recommendation = await _router.calculateRouting(widget.goal);
      setState(() {
        _recommendation = recommendation;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _executeRouting() async {
    if (_recommendation == null) return;

    setState(() => _isExecuting = true);

    try {
      await _router.executeRouting(_recommendation!);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Successfully routed ₦${NumberFormat('#,##0').format(_recommendation!.recommendedInvestmentAmount)} to investments',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        
        // Navigate to portfolio to see the new position
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const PortfolioScreen(),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isExecuting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error routing funds: $e'),
            backgroundColor: AppColors.error,
          ),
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
          'Route to Investments',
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
                      'Unable to generate routing recommendation',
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
                        // Goal Info
                        OriginCard(
                          padding: const EdgeInsets.all(AppSpacing.cardPadding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.goal.title,
                                style: AppTypography.headlineSmall.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Time Horizon: ${_recommendation!.timeHorizon} ${_recommendation!.timeHorizon == 1 ? 'year' : 'years'}',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                'Risk Level: ${_recommendation!.riskLevel}',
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
                        // Current Allocation
                        Text(
                          'Current Allocation',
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
                            children: [
                              _buildAllocationRow(
                                'Total Amount',
                                currencyFormatter.format(_recommendation!.currentAmount),
                                isDark,
                              ),
                              const Divider(),
                              _buildAllocationRow(
                                'In Savings',
                                currencyFormatter.format(_recommendation!.currentAmount),
                                isDark,
                                isSecondary: true,
                              ),
                              _buildAllocationRow(
                                'In Investments',
                                '₦0',
                                isDark,
                                isSecondary: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        // Recommended Allocation
                        Text(
                          'Recommended Allocation',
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
                            children: [
                              _buildAllocationRow(
                                'Keep in Savings',
                                currencyFormatter.format(_recommendation!.recommendedSavingsAmount),
                                isDark,
                                percentage: _recommendation!.allocation.savingsPercentage,
                              ),
                              const Divider(),
                              _buildAllocationRow(
                                'Move to Investments',
                                currencyFormatter.format(_recommendation!.recommendedInvestmentAmount),
                                isDark,
                                percentage: _recommendation!.allocation.investmentPercentage,
                                isHighlight: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        // Rationale
                        OriginCard(
                          padding: const EdgeInsets.all(AppSpacing.cardPadding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.lightbulb_outline,
                                    color: AppColors.brandPrimary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Text(
                                    'Why this allocation?',
                                    style: AppTypography.titleSmall.copyWith(
                                      color: isDark
                                          ? AppColors.darkTextPrimary
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                _recommendation!.rationale,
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
                        // Action Button
                        OriginButton(
                          text: 'Route ₦${currencyFormatter.format(_recommendation!.recommendedInvestmentAmount)} to Investments',
                          onPressed: _isExecuting ? null : _executeRouting,
                          isFullWidth: true,
                          isLoading: _isExecuting,
                        ),
                        const SizedBox(height: AppSpacing.xl),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildAllocationRow(
    String label,
    String amount,
    bool isDark, {
    double? percentage,
    bool isSecondary = false,
    bool isHighlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                    fontWeight: isHighlight ? FontWeight.w700 : FontWeight.normal,
                  ),
                ),
                if (percentage != null)
                  Text(
                    '${(percentage * 100).toStringAsFixed(0)}%',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            amount,
            style: AppTypography.titleMedium.copyWith(
              color: isHighlight
                  ? AppColors.brandPrimary
                  : (isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
