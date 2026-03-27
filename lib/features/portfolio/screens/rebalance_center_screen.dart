import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../services/portfolio_service.dart';
import '../services/auto_rebalancing_service.dart';
import '../services/rebalance_history_service.dart';
import '../models/rebalance_event.dart';
import '../models/portfolio_allocation.dart';
import '../../../core/providers/portfolio_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../risk_profiling/models/risk_question.dart';

/// Rebalance Center Screen
/// Toggle auto/manual rebalancing, set thresholds, view rebalance history
class RebalanceCenterScreen extends StatefulWidget {
  final String? entryReason;
  final double? suggestedDriftThreshold;

  const RebalanceCenterScreen({
    super.key,
    this.entryReason,
    this.suggestedDriftThreshold,
  });

  @override
  State<RebalanceCenterScreen> createState() => _RebalanceCenterScreenState();
}

class _RebalanceCenterScreenState extends State<RebalanceCenterScreen> {
  final PortfolioService _portfolioService = PortfolioService();
  final AutoRebalancingService _rebalancingService = ServiceLocator().autoRebalancingService;
  final RebalanceHistoryService _historyService = RebalanceHistoryService();
  bool _autoRebalanceEnabled = false;
  double _driftThreshold = 5.0; // Percentage drift before rebalancing
  List<RebalanceEvent> _rebalanceHistory = [];
  bool _isLoading = true;
  bool _isRebalancing = false;

  @override
  void initState() {
    super.initState();
    _loadRebalanceSettings();
    _loadRebalanceHistory();
  }

  Future<void> _loadRebalanceSettings() async {
    // TODO: Load from backend/user preferences
    setState(() {
      _autoRebalanceEnabled = false;
      _driftThreshold = widget.suggestedDriftThreshold ?? 5.0;
    });
  }

  Future<void> _loadRebalanceHistory() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final history = await _historyService.getRebalanceHistory(limit: 20);
      setState(() {
        _rebalanceHistory = history;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _executeRebalance() async {
    if (_isRebalancing) return;

    setState(() {
      _isRebalancing = true;
    });

    try {
      // Get current portfolio
      final portfolioProvider = Provider.of<PortfolioProvider>(context, listen: false);
      final portfolio = portfolioProvider.currentPortfolio;

      if (portfolio == null) {
        throw Exception('No portfolio found. Create a portfolio first.');
      }

      // Get target portfolio (from recommendation or current allocations)
      // For now, we'll use the current portfolio's allocations as target
      // In a real implementation, we'd get this from the portfolio recommendation
      final targetAllocations = portfolio.holdings.map((h) {
        String assetClass;
        if (h.type.toLowerCase().contains('stock') ||
            h.type.toLowerCase().contains('equity') ||
            h.type.toLowerCase().contains('etf')) {
          assetClass = 'Equities';
        } else if (h.type.toLowerCase().contains('bond')) {
          assetClass = 'Bonds';
        } else if (h.type.toLowerCase().contains('money')) {
          assetClass = 'Money Market';
        } else {
          assetClass = h.type;
        }
        return PortfolioAllocation(
          assetClass: assetClass,
          percentage: h.allocation,
          description: assetClass,
          icon: '📊',
        );
      }).toList();

      // Create target portfolio recommendation
      final targetPortfolio = PortfolioRecommendation(
        riskCategory: 'Moderate', // Would come from risk profile
        allocations: targetAllocations,
        rationale: 'Target allocation based on current portfolio',
        expectedReturn: 12.0,
        expectedVolatility: 10.0,
      );

      // Show loading
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rebalancing portfolio...'),
            duration: Duration(seconds: 5),
          ),
        );
      }

      // Execute rebalance
      final result = await _rebalancingService.executeRebalance(
        currentPortfolio: portfolio,
        targetPortfolio: targetPortfolio,
        totalValue: portfolio.totalValue,
        reason: widget.entryReason ??
            'Manual rebalancing (drift threshold: ${_driftThreshold.toStringAsFixed(1)}%)',
        isAutoRebalance: _autoRebalanceEnabled,
      );

      if (mounted) {
        if (result.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Portfolio rebalanced successfully'),
              backgroundColor: AppColors.success,
            ),
          );

          // Reload portfolio and history
          await portfolioProvider.loadPortfolio(forceRefresh: true);
          await _loadRebalanceHistory();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Rebalance failed: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRebalancing = false;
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
          'Auto-Rebalancing',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),
              if (widget.entryReason != null) ...[
                OriginCard(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(Icons.info_outline_rounded, color: AppColors.gold),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Why you’re here',
                              style: AppTypography.titleSmall.copyWith(
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.entryReason!,
                              style: AppTypography.bodySmall.copyWith(
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              // Auto-Rebalance Toggle
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Auto-Rebalancing',
                              style: AppTypography.titleMedium.copyWith(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              _autoRebalanceEnabled
                                  ? 'Portfolio will rebalance automatically'
                                  : 'Manual rebalancing only',
                              style: AppTypography.bodySmall.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        Switch(
                          value: _autoRebalanceEnabled,
                          onChanged: (value) {
                            setState(() {
                              _autoRebalanceEnabled = value;
                            });
                            // TODO: Save to backend
                          },
                          activeColor: AppColors.gold,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Drift Threshold Slider
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Drift Threshold',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Rebalance when allocation drifts more than ${_driftThreshold.toStringAsFixed(1)}%',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Text(
                          '1%',
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: _driftThreshold,
                            min: 1.0,
                            max: 10.0,
                            divisions: 18,
                            label: '${_driftThreshold.toStringAsFixed(1)}%',
                            onChanged: (value) {
                              setState(() {
                                _driftThreshold = value;
                              });
                              // TODO: Save to backend
                            },
                            activeColor: AppColors.gold,
                          ),
                        ),
                        Text(
                          '10%',
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Last Rebalance Info
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Last Rebalance',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (_rebalanceHistory.isNotEmpty)
                      Text(
                        DateFormat('MMM dd, yyyy • hh:mm a')
                            .format(_rebalanceHistory.first.timestamp),
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      )
                    else
                      Text(
                        'No rebalances yet',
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

              // Manual Rebalance Button
              OriginButton(
                text: _isRebalancing ? 'Rebalancing...' : 'Rebalance Now',
                onPressed: _isRebalancing ? null : _executeRebalance,
                backgroundColor: AppColors.gold,
                textColor: AppColors.charcoal,
                isFullWidth: true,
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Rebalance History
              Text(
                'Rebalance History',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (_rebalanceHistory.isEmpty)
                OriginCard(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: Center(
                    child: Text(
                      'No rebalance history',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                ..._rebalanceHistory.map((event) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _buildRebalanceEventCard(event, isDark),
                  );
                }),

              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRebalanceEventCard(RebalanceEvent event, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormat('MMM dd, yyyy').format(event.timestamp),
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                DateFormat('hh:mm a').format(event.timestamp),
                style: AppTypography.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            event.reason,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          if (event.changes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            ...event.changes.map((change) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        change.fromAsset,
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward,
                      size: 16,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        change.toAsset,
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      '${change.units.toStringAsFixed(0)} units',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.gold,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

// RebalanceEvent and RebalanceChange are now imported from rebalance_event.dart

