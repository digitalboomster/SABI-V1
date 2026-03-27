import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/providers/portfolio_provider.dart';
import 'package:provider/provider.dart';
import '../services/advanced_analytics_service.dart';
import '../models/portfolio_holding.dart' show PortfolioSummary;

/// Advanced Analytics Dashboard Screen
/// Displays institutional-grade portfolio metrics (Sharpe, Sortino, Beta, Alpha, VaR)
class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() => _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  final AdvancedAnalyticsService _analyticsService = ServiceLocator().advancedAnalyticsService;
  PortfolioAnalytics? _analytics;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final portfolioProvider = context.read<PortfolioProvider>();
      final portfolio = portfolioProvider.currentPortfolio;
      
      if (portfolio == null) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Get performance history (use all available data)
      final performanceHistory = portfolioProvider.getPerformanceForTimeframe('ALL') ?? [];

      // Calculate analytics
      final analytics = _analyticsService.calculateAnalytics(
        portfolio: portfolio,
        performanceHistory: performanceHistory.isEmpty ? portfolio.performanceData : performanceHistory,
        benchmarkReturn: 12.0, // 12% benchmark (Nigerian market)
        benchmarkVolatility: 15.0, // 15% volatility
      );

      if (mounted) {
        setState(() {
          _analytics = analytics;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading analytics: $e'),
            backgroundColor: AppColors.error,
          ),
        );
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
          'Advanced Analytics',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: AppColors.gold,
                ),
              )
            : _analytics == null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.analytics_outlined,
                          size: 64,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'No analytics available',
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Create a portfolio to see analytics',
                          style: AppTypography.bodyMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.screenPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Risk-Adjusted Returns Section
                        _buildSectionTitle('Risk-Adjusted Returns', isDark),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: _buildMetricCard(
                                title: 'Sharpe Ratio',
                                value: _analytics!.sharpeRatio.toStringAsFixed(2),
                                subtitle: _analytics!.sharpeRatio > 1.0
                                    ? 'Excellent'
                                    : _analytics!.sharpeRatio > 0.5
                                        ? 'Good'
                                        : 'Fair',
                                color: _analytics!.sharpeRatio > 1.0
                                    ? AppColors.success
                                    : _analytics!.sharpeRatio > 0.5
                                        ? AppColors.gold
                                        : AppColors.warning,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: _buildMetricCard(
                                title: 'Sortino Ratio',
                                value: _analytics!.sortinoRatio.toStringAsFixed(2),
                                subtitle: _analytics!.sortinoRatio > 1.5
                                    ? 'Excellent'
                                    : _analytics!.sortinoRatio > 0.8
                                        ? 'Good'
                                        : 'Fair',
                                color: _analytics!.sortinoRatio > 1.5
                                    ? AppColors.success
                                    : _analytics!.sortinoRatio > 0.8
                                        ? AppColors.gold
                                        : AppColors.warning,
                                isDark: isDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),

                        // Market Comparison Section
                        if (_analytics!.beta != null || _analytics!.alpha != null) ...[
                          _buildSectionTitle('Market Comparison', isDark),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              if (_analytics!.beta != null)
                                Expanded(
                                  child: _buildMetricCard(
                                    title: 'Beta',
                                    value: _analytics!.beta!.toStringAsFixed(2),
                                    subtitle: _analytics!.beta! > 1.0
                                        ? 'More volatile'
                                        : _analytics!.beta! < 1.0
                                            ? 'Less volatile'
                                            : 'Market aligned',
                                    color: _analytics!.beta!.abs() > 1.2
                                        ? AppColors.warning
                                        : AppColors.gold,
                                    isDark: isDark,
                                  ),
                                ),
                              if (_analytics!.beta != null && _analytics!.alpha != null)
                                const SizedBox(width: AppSpacing.md),
                              if (_analytics!.alpha != null)
                                Expanded(
                                  child: _buildMetricCard(
                                    title: 'Alpha',
                                    value: '${_analytics!.alpha! > 0 ? '+' : ''}${_analytics!.alpha!.toStringAsFixed(2)}%',
                                    subtitle: _analytics!.alpha! > 2.0
                                        ? 'Outperforming'
                                        : _analytics!.alpha! > 0
                                            ? 'Positive'
                                            : 'Underperforming',
                                    color: _analytics!.alpha! > 0
                                        ? AppColors.success
                                        : AppColors.error,
                                    isDark: isDark,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                        ],

                        // Risk Metrics Section
                        _buildSectionTitle('Risk Metrics', isDark),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: _buildMetricCard(
                                title: 'VaR (95%)',
                                value: '${_analytics!.var95.toStringAsFixed(2)}%',
                                subtitle: 'Value at Risk',
                                color: AppColors.warning,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: _buildMetricCard(
                                title: 'VaR (99%)',
                                value: '${_analytics!.var99.toStringAsFixed(2)}%',
                                subtitle: 'Value at Risk',
                                color: AppColors.error,
                                isDark: isDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _buildMetricCard(
                          title: 'Max Drawdown',
                          value: '${_analytics!.maxDrawdown.toStringAsFixed(2)}%',
                          subtitle: 'Largest peak-to-trough decline',
                          color: _analytics!.maxDrawdown > 20
                              ? AppColors.error
                              : _analytics!.maxDrawdown > 10
                                  ? AppColors.warning
                                  : AppColors.success,
                          isDark: isDark,
                        ),
                        const SizedBox(height: AppSpacing.xxl),

                        // Performance Metrics Section
                        _buildSectionTitle('Performance Metrics', isDark),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: _buildMetricCard(
                                title: 'Annualized Return',
                                value: '${_analytics!.annualizedReturn.toStringAsFixed(2)}%',
                                subtitle: 'Expected annual return',
                                color: _analytics!.annualizedReturn > 15
                                    ? AppColors.success
                                    : _analytics!.annualizedReturn > 10
                                        ? AppColors.gold
                                        : AppColors.warning,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: _buildMetricCard(
                                title: 'Volatility',
                                value: '${_analytics!.annualizedVolatility.toStringAsFixed(2)}%',
                                subtitle: 'Annual volatility',
                                color: _analytics!.annualizedVolatility > 20
                                    ? AppColors.error
                                    : _analytics!.annualizedVolatility > 15
                                        ? AppColors.warning
                                        : AppColors.success,
                                isDark: isDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),

                        // Win/Loss Statistics Section
                        _buildSectionTitle('Win/Loss Statistics', isDark),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: _buildMetricCard(
                                title: 'Win Rate',
                                value: '${_analytics!.winRate.toStringAsFixed(1)}%',
                                subtitle: 'Positive return days',
                                color: _analytics!.winRate > 55
                                    ? AppColors.success
                                    : _analytics!.winRate > 50
                                        ? AppColors.gold
                                        : AppColors.warning,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: _buildMetricCard(
                                title: 'Avg Win',
                                value: '${_analytics!.avgWin.toStringAsFixed(2)}%',
                                subtitle: 'Average gain',
                                color: AppColors.success,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: _buildMetricCard(
                                title: 'Avg Loss',
                                value: '${_analytics!.avgLoss.toStringAsFixed(2)}%',
                                subtitle: 'Average loss',
                                color: AppColors.error,
                                isDark: isDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),

                        // Last Updated
                        Text(
                          'Last updated: ${_formatDateTime(_analytics!.calculatedAt)}',
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Text(
      title,
      style: AppTypography.titleLarge.copyWith(
        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    required bool isDark,
  }) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.titleLarge.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

