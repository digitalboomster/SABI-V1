import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/asset_allocation_donut_chart.dart';
import '../../../widgets/gradient_app_bar.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/portfolio_provider.dart';
import '../../../core/models/load_state.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/services/mock_data_service.dart';
import '../../../widgets/origin_button.dart';
import '../models/portfolio_holding.dart';
import '../models/portfolio_allocation.dart';
import '../services/virtual_wallet_service.dart';
import '../models/virtual_wallet.dart';
import '../../portfolio_health/screens/portfolio_health_details_screen.dart';
import '../../portfolio_health/widgets/bee_hive_visualization.dart';
import '../../../core/providers/dashboard_provider.dart';
import '../../portfolio_health/screens/portfolio_explain_screen.dart';
import '../../risk_profiling/screens/risk_profiling_chat_screen.dart';
import 'portfolio_builder_screen.dart';
import 'explain_portfolio_screen.dart';
import 'explain_diversification_screen.dart';
import 'detailed_report_screen.dart';
import 'analytics_dashboard_screen.dart';
import 'rebalance_center_screen.dart';
import 'add_funds_screen.dart';
import 'withdraw_screen.dart';
import 'asset_details_screen.dart';
import '../../stress_testing/screens/stress_test_screen.dart';
import '../../tax_optimization/services/tax_optimization_service.dart';
import '../../tax_optimization/models/tax_analysis.dart';
import '../../tax_optimization/screens/tax_optimization_dashboard.dart';

/// Portfolio Screen - Investopedia-style with holdings and performance charts
class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key});

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  String _selectedTimeframe = '1M';
  bool _checkingOnboarding = true;
  final _walletService = VirtualWalletService();
  VirtualWallet? _wallet;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensurePersonaPortfolio();
      _loadWallet();
      // Ensure health score is available even if user jumps straight to Portfolio.
      context.read<DashboardProvider>().loadDashboardData();
    });
  }

  Future<void> _loadWallet() async {
    try {
      final w = await _walletService.getWallet();
      if (!mounted) return;
      setState(() => _wallet = w);
    } catch (_) {
      // ignore
    }
  }

  Future<void> _ensurePersonaPortfolio() async {
    setState(() => _checkingOnboarding = true);
    try {
      final provider = context.read<PortfolioProvider>();
      if (provider.currentPortfolio != null) {
        setState(() => _checkingOnboarding = false);
        return;
      }

      final repo = ServiceLocator().portfolioRepository;
      if (repo.hasPortfolio()) {
        final repoPortfolio = repo.getCurrentPortfolio();
        if (repoPortfolio != null) {
          provider.setPortfolioDirectly(repoPortfolio);
          setState(() => _checkingOnboarding = false);
          return;
        }
      }

      // Default persona: Balanced Core
      debugPrint('🎬 Creating default persona portfolio (Balanced Core)...');
      final mockDataService = MockDataService();
      final mockPortfolio = await mockDataService.createMockPortfolioFromPersona(
        'balanced_core',
        initialInvestment: 2000000.0,
      );
      provider.setPortfolioDirectly(mockPortfolio);
    } catch (e) {
      debugPrint('❌ Persona bootstrap failed: $e');
    } finally {
      if (mounted) setState(() => _checkingOnboarding = false);
    }
  }

  Future<void> _refreshPortfolio() async {
    await context.read<PortfolioProvider>().loadPortfolio(forceRefresh: true);
    await _loadWallet();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // Get portfolio from provider
    final portfolioProvider = context.watch<PortfolioProvider>();
    final portfolio = portfolioProvider.currentPortfolio;
    final portfolioState = portfolioProvider.portfolioState;
    if (_checkingOnboarding) {
      return _buildBaseScaffold(
        isDark: isDark,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // We bypass risk assessment: always proceed to portfolio view
    if (portfolioState is ErrorState<PortfolioSummary>) {
      return _buildBaseScaffold(
        isDark: isDark,
        body: _buildErrorState(
          isDark: isDark,
          message: portfolioState.message,
        ),
      );
    }

    // If portfolio is null but we're in loading state, show loading
    if (portfolioState is LoadingState) {
      return _buildBaseScaffold(
        isDark: isDark,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    
    // If portfolio is null but we're in loading state, show loading
    if (portfolioState is LoadingState) {
      return _buildBaseScaffold(
        isDark: isDark,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    
    // Only show empty state if we're sure there's no portfolio
    if (portfolio == null && portfolioState is! LoadingState) {
      return _buildBaseScaffold(
        isDark: isDark,
        body: _buildEmptyState(
          isDark: isDark,
          // Risk step is bypassed; treat as having risk profile
          hasRiskProfile: true,
        ),
      );
    }
    
    // If still null after loading, try one more time
    if (portfolio == null) {
      // Force reload
      WidgetsBinding.instance.addPostFrameCallback((_) {
        portfolioProvider.loadPortfolio(forceRefresh: true);
      });
      return _buildBaseScaffold(
        isDark: isDark,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // At this point, portfolio is non-null
    final nonNullPortfolio = portfolio;

    final performanceData = portfolioProvider.getPerformanceForTimeframe(
      _selectedTimeframe,
    );

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: _buildAppBar(isDark),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.brandPrimary,
          onRefresh: _refreshPortfolio,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              const SizedBox(height: AppSpacing.lg),

              _buildPortfolioHero(
                portfolio: nonNullPortfolio,
                isDark: isDark,
                wallet: _wallet,
              ),
              const SizedBox(height: AppSpacing.xl),

              _buildQuarterlyPerformanceCard(
                portfolio: nonNullPortfolio,
                performanceData: performanceData,
                isDark: isDark,
              ),
              const SizedBox(height: AppSpacing.lg),

              _buildRecommendationsCard(isDark: isDark),
              const SizedBox(height: AppSpacing.lg),

              _buildDiversifyCard(
                current: nonNullPortfolio,
                isDark: isDark,
              ),
              const SizedBox(height: AppSpacing.xl),

              // Performance Chart - Origin Finance Style
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: AppSpacing.sm,
                      children: [
                        Text(
                          'Performance',
                          style: AppTypography.titleLarge.copyWith(
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: isDark 
                                ? AppColors.darkSurface 
                                : AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Wrap(
                            spacing: 2,
                            runSpacing: 2,
                            children: ['1W', '1M', '3M', '6M', 'YTD', '1Y'].map((tf) {
                              final isSelected = tf == _selectedTimeframe;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedTimeframe = tf;
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? (isDark 
                                            ? AppColors.brandMint 
                                            : AppColors.brandPrimary)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    tf,
                                    style: AppTypography.labelSmall.copyWith(
                                      color: isSelected
                                          ? Colors.white
                                          : (isDark
                                              ? AppColors.darkTextSecondary
                                              : AppColors.textSecondary),
                                      fontWeight: isSelected 
                                          ? FontWeight.w600 
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SizedBox(
                      height: 220,
                      child: ClipRect(
                        child: _buildLineChart(performanceData, isDark),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Risk Alignment CTA
              // Quick Actions - Origin Finance Style
              Row(
                children: [
                  Expanded(
                    child: OriginCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      onTap: () async {
                        final result = await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const AddFundsScreen(),
                          ),
                        );
                        if (result == true && mounted) {
                          setState(() {});
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_circle_outline,
                            color: AppColors.success,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            'Add Funds',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OriginCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      onTap: () async {
                        final result = await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const WithdrawScreen(),
                          ),
                        );
                        if (result == true && mounted) {
                          setState(() {});
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.remove_circle_outline,
                            color: isDark 
                                ? AppColors.darkTextSecondary 
                                : AppColors.textSecondary,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            'Withdraw',
                            style: AppTypography.bodyMedium.copyWith(
                              color: isDark 
                                  ? AppColors.darkTextPrimary 
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              
              // Secondary Actions
              Row(
                children: [
                  Expanded(
                    child: OriginButton(
                      text: 'Explain Portfolio',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const ExplainPortfolioScreen(),
                          ),
                        );
                      },
                      isOutlined: true,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OriginButton(
                      text: 'Analytics',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const AnalyticsDashboardScreen(),
                          ),
                        );
                      },
                      isOutlined: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Tax Optimization Card
              FutureBuilder<TaxAnalysis>(
                future: TaxOptimizationService().analyzeTaxImplications(
                  portfolio: nonNullPortfolio,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: OriginCard(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Analyzing tax opportunities…',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: OriginCard(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => const TaxOptimizationDashboard(),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: isDark ? AppColors.gold : AppColors.charcoal,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Tax insights are temporarily unavailable. Tap to open Tax Optimization.',
                                style: AppTypography.bodySmall.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasData) {
                    final taxAnalysis = snapshot.data!;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OriginCard(
                          padding: const EdgeInsets.all(AppSpacing.cardPadding),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => const TaxOptimizationDashboard(),
                              ),
                            );
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.account_balance,
                                    color: isDark ? AppColors.gold : AppColors.charcoal,
                                    size: 24,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Text(
                                    'Tax Optimization',
                                    style: AppTypography.titleMedium.copyWith(
                                      color: isDark
                                          ? AppColors.darkTextPrimary
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Tax Liability',
                                        style: AppTypography.bodySmall.copyWith(
                                          color: isDark
                                              ? AppColors.darkTextSecondary
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        '₦${NumberFormat('#,##0.00').format(taxAnalysis.currentTaxLiability)}',
                                        style: AppTypography.titleMedium.copyWith(
                                          color: isDark
                                              ? AppColors.darkTextPrimary
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'Potential Savings',
                                        style: AppTypography.bodySmall.copyWith(
                                          color: AppColors.success,
                                        ),
                                      ),
                                      Text(
                                        '₦${NumberFormat('#,##0.00').format(taxAnalysis.potentialSavings)}',
                                        style: AppTypography.titleMedium.copyWith(
                                          color: AppColors.success,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'After-tax return: ₦${NumberFormat('#,##0.00').format(taxAnalysis.afterTaxReturns)}',
                                style: AppTypography.bodySmall.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                              if (taxAnalysis.opportunities.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  'Opportunities:',
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                ...taxAnalysis.opportunities.take(3).map((opp) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.lightbulb_outline,
                                          size: 16,
                                          color: AppColors.gold,
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        Expanded(
                                          child: Text(
                                            opp.description,
                                            style: AppTypography.bodySmall.copyWith(
                                              color: isDark
                                                  ? AppColors.darkTextSecondary
                                                  : AppColors.textSecondary,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Text(
                                          '₦${NumberFormat('#,###').format(opp.potentialSavings)}',
                                          style: AppTypography.bodySmall.copyWith(
                                            color: AppColors.success,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                    );
                  }
                  // No data yet (should be rare once portfolio is present)
                  return const SizedBox.shrink();
                },
              ),

              // Asset Allocation Donut Chart
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: _buildAssetAllocationChart(nonNullPortfolio, isDark),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Portfolio Health (Pollinate PRD staple)
              Consumer<DashboardProvider>(
                builder: (context, dash, _) {
                  final score = dash.currentHealthScore;
                  if (score == null) return const SizedBox.shrink();

                  return Column(
                    children: [
                      OriginCard(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Portfolio health',
                                    style: AppTypography.titleLarge.copyWith(
                                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => PortfolioExplainScreen(score: score),
                                    ),
                                  ),
                                  child: const Text('Explain'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => PortfolioHealthDetailsScreen(score: score),
                                    ),
                                  ),
                                  child: const Text('Details'),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                BeeHiveVisualization(healthScore: score, size: 120),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${score.overallScore.toStringAsFixed(0)}/100',
                                        style: AppTypography.displaySmall.copyWith(
                                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        score.status,
                                        style: AppTypography.bodyMedium.copyWith(
                                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      ...score.factors.take(2).map((f) {
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 6),
                                          child: Text(
                                            '• ${f.name}: ${f.recommendation}',
                                            style: AppTypography.bodySmall.copyWith(
                                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                            ),
                                          ),
                                        );
                                      }),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  );
                },
              ),

              // Your Holdings Section - Origin Finance Style
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Holdings',
                    style: AppTypography.titleLarge.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${nonNullPortfolio.holdings.length} assets',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Holdings List - Premium Cards
              ...nonNullPortfolio.holdings.map((holding) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: OriginCard(
                    padding: const EdgeInsets.all(AppSpacing.cardPadding),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => AssetDetailsScreen(
                            symbol: holding.symbol,
                          ),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        // Asset Icon/Badge
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: (isDark ? AppColors.brandMint : AppColors.brandPrimary)
                                .withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              holding.symbol.substring(0, 2),
                              style: AppTypography.labelMedium.copyWith(
                                color: isDark 
                                    ? AppColors.brandMint 
                                    : AppColors.brandPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        
                        // Asset Details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                holding.symbol,
                                style: AppTypography.titleSmall.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                holding.name,
                                style: AppTypography.bodySmall.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '${holding.shares} shares • Avg ₦${holding.purchasePrice.toStringAsFixed(2)} • ${holding.allocation.toStringAsFixed(1)}%',
                                style: AppTypography.labelSmall.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextTertiary
                                      : AppColors.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        // Value & Performance
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '₦${_formatCurrency(holding.totalValue)}',
                              style: AppTypography.titleSmall.copyWith(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: (holding.gainLossPercent >= 0
                                        ? AppColors.success
                                        : AppColors.error)
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    holding.gainLossPercent >= 0
                                        ? Icons.arrow_upward_rounded
                                        : Icons.arrow_downward_rounded,
                                    size: 12,
                                    color: holding.gainLossPercent >= 0
                                        ? AppColors.success
                                        : AppColors.error,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '${holding.gainLossPercent >= 0 ? '+' : ''}${holding.gainLossPercent.toStringAsFixed(1)}%',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: holding.gainLossPercent >= 0
                                          ? AppColors.success
                                          : AppColors.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),

              const SizedBox(height: AppSpacing.xl),

              // Rebalance Button
              OriginButton(
                text: 'Rebalance Portfolio',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const RebalanceCenterScreen(),
                    ),
                  );
                },
                backgroundColor: AppColors.success,
                textColor: Colors.white,
                isFullWidth: true,
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildPortfolioHero({
    required PortfolioSummary portfolio,
    required bool isDark,
    VirtualWallet? wallet,
  }) {
    final gainColor =
        portfolio.totalGainLoss >= 0 ? AppColors.success : AppColors.error;
    final textColor = Colors.white;
    final subTextColor = Colors.white.withOpacity(0.8);
    final fmt = NumberFormat('#,##0.00');
    final displayTotalValue = wallet?.totalValue ?? portfolio.totalValue;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF0F172A), Color(0xFF1C2540)]
              : const [Color(0xFF0F62FE), Color(0xFF5EF0C2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.30)
                : AppColors.brandPrimary.withOpacity(0.20),
            blurRadius: 24,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Portfolio value',
                  style: AppTypography.bodyMedium.copyWith(
                    color: subTextColor,
                  ),
                ),
                const Spacer(),
                _buildLastUpdatedChip(portfolio.lastUpdated, false),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                '₦${_formatCurrency(displayTotalValue)}',
                key: ValueKey(displayTotalValue),
                style: AppTypography.displayLarge.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.2,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Icon(
                  portfolio.totalGainLoss >= 0
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  size: 18,
                  color: gainColor,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '₦${_formatCurrency(portfolio.totalGainLoss.abs())} '
                  '(${portfolio.totalGainLossPercent >= 0 ? '+' : ''}${portfolio.totalGainLossPercent.toStringAsFixed(2)}%)',
                  style: AppTypography.bodyMedium.copyWith(
                    color: gainColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 80,
              child: _buildMiniTrendChart(portfolio.performanceData),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: wallet != null
                      ? _heroStatSimple(
                          label: 'Buying power',
                          value: '₦${fmt.format(wallet.availableCash)}',
                          detail: 'Available cash',
                          isDark: isDark,
                        )
                      : _heroStatSimple(
                    label: 'Invested',
                    value: '₦${_formatCurrency(portfolio.totalCost)}',
                    detail: 'Total contributions',
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _heroStatSimple(
                    label: wallet != null ? 'Invested' : 'Net gain',
                    value: wallet != null
                        ? '₦${fmt.format(wallet.investedAmount)}'
                        : '₦${_formatCurrency(portfolio.totalGainLoss)} (${portfolio.totalGainLossPercent >= 0 ? '+' : ''}${portfolio.totalGainLossPercent.toStringAsFixed(2)}%)',
                    detail: wallet != null
                        ? 'Market value'
                        : (portfolio.totalGainLossPercent >= 0 ? 'Beating cash' : 'Below cash'),
                    isDark: isDark,
                    valueColor: wallet != null ? null : gainColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _heroStatSimple(
                    label: 'Total return',
                    value: '₦${_formatCurrency(portfolio.totalGainLoss)}',
                    detail: '${portfolio.totalGainLossPercent >= 0 ? '+' : ''}${portfolio.totalGainLossPercent.toStringAsFixed(2)}%',
                    isDark: isDark,
                    valueColor: gainColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroStatSimple({
    required String label,
    required String value,
    required String detail,
    required bool isDark,
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: isDark ? AppColors.neutral100 : AppColors.neutral0,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.titleLarge.copyWith(
                color: valueColor ?? (isDark ? AppColors.neutral0 : Colors.white),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            style: AppTypography.bodySmall.copyWith(
              color: isDark
                  ? AppColors.neutral0.withOpacity(0.8)
                  : Colors.white.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniTrendChart(List<PerformanceDataPoint> data) {
    if (data.isEmpty) {
      return Center(
        child: Text(
          'No performance data',
          style: AppTypography.bodySmall.copyWith(
            color: Colors.white.withOpacity(0.7),
          ),
        ),
      );
    }

    final spots = data.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.value);
    }).toList();

    final minY = spots.map((spot) => spot.y).reduce(math.min);
    final maxY = spots.map((spot) => spot.y).reduce(math.max);
    final padding = (maxY - minY).abs() * 0.15;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (spots.length - 1).toDouble(),
        minY: minY - padding,
        maxY: maxY + padding,
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.white,
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.white.withOpacity(0.18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLineChart(List<PerformanceDataPoint> data, bool isDark) {
    if (data.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final minValue = data.map((e) => e.value).reduce((a, b) => a < b ? a : b);
    final maxValue = data.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    final range = maxValue - minValue;
    final padding = range * 0.1;
    final interval = (range <= 0 ? 1 : (range / 4).clamp(1, double.infinity)).toDouble();
    final currency = NumberFormat.compactCurrency(locale: 'en_NG', symbol: '₦');

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: interval,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: isDark
                  ? AppColors.darkBorder.withOpacity(0.1)
                  : AppColors.borderLight.withOpacity(0.5),
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: data.length > 10 ? (data.length / 3).round().toDouble() : 1,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= 0 && value.toInt() < data.length) {
                  final date = data[value.toInt()].date;
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      DateFormat('MMM d').format(date),
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                        fontSize: AppTypography.labelSmall.fontSize ?? 10,
                      ),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 50,
              interval: interval,
              getTitlesWidget: (value, meta) {
                return Text(
                  currency.format(value),
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(
            color: isDark
                ? AppColors.darkBorder.withOpacity(0.2)
                : AppColors.borderLight.withOpacity(0.3),
          ),
        ),
        minX: 0,
        maxX: (data.length - 1).toDouble(),
        minY: minValue - padding,
        maxY: maxValue + padding,
        lineBarsData: [
          LineChartBarData(
            spots: data.asMap().entries.map((entry) {
              return FlSpot(entry.key.toDouble(), entry.value.value);
            }).toList(),
            isCurved: true,
            color: AppColors.success,
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.success.withOpacity(0.1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHoldingRow(PortfolioHolding holding, bool isDark) {
    final isPositive = holding.gainLoss >= 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          // Symbol Badge
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (isDark ? AppColors.gold : AppColors.charcoal).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                holding.symbol.substring(0, 2),
                style: AppTypography.labelMedium.copyWith(
                  color: isDark ? AppColors.gold : AppColors.charcoal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),

          // Holding Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  holding.symbol,
                  style: AppTypography.titleSmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  holding.name,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                  maxLines: null,
                  overflow: TextOverflow.visible,
                ),
              ],
            ),
          ),

          // Value & Gain/Loss
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₦${_formatCurrency(holding.totalValue)}',
                style: AppTypography.titleSmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isPositive ? Icons.trending_up : Icons.trending_down,
                    size: 12,
                    color: isPositive ? AppColors.success : AppColors.error,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '${isPositive ? '+' : ''}${holding.gainLossPercent.toStringAsFixed(2)}%',
                    style: AppTypography.bodySmall.copyWith(
                      color: isPositive ? AppColors.success : AppColors.error,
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

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }

  Widget _buildRiskAlignmentCard(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.brandPrimary.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shield_moon_rounded,
              color: AppColors.brandPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Risk Alignment',
                  style: AppTypography.titleMedium.copyWith(
                    color:
                        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Bee recommends revisiting your risk conversation every 90 days or after major life events to keep your allocations in sync with reality.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    OriginButton(
                      text: 'Review Risk Profile',
                      width: 190,
                      isFullWidth: false,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const RiskProfilingChatScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    TextButton(
                      onPressed: () async {
                        if (!context.mounted) return;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const RiskProfilingChatScreen(),
                          ),
                        );
                      },
                      child: const Text('Run Stress Test'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Calculate asset allocation from holdings
  List<AssetAllocationData> _calculateAssetAllocation(
    PortfolioSummary portfolio,
  ) {
    // Group holdings by type
    final Map<String, double> allocationMap = {};
    
    for (final holding in portfolio.holdings) {
      final type = _normalizeAssetType(holding.type);
      allocationMap[type] = (allocationMap[type] ?? 0) + holding.totalValue;
    }

    // Convert to percentage and create allocation data
    final totalValue = portfolio.totalValue;
    final allocations = <AssetAllocationData>[];
    
    final colors = [
      const Color(0xFF6366F1), // Indigo - Stocks
      const Color(0xFF10B981), // Green - Bonds
      const Color(0xFFF59E0B), // Amber - ETFs
      const Color(0xFFEF4444), // Red - Crypto
      const Color(0xFF8B5CF6), // Purple - Mutual Funds
      const Color(0xFF06B6D4), // Cyan - Cash
    ];

    int colorIndex = 0;
    allocationMap.forEach((type, value) {
      final percentage = (value / totalValue) * 100;
      if (percentage > 0.1) { // Only show allocations > 0.1%
        allocations.add(
          AssetAllocationData(
            assetClass: type,
            percentage: percentage,
            value: value,
            color: colors[colorIndex % colors.length],
          ),
        );
        colorIndex++;
      }
    });

    // Sort by percentage (descending)
    allocations.sort((a, b) => b.percentage.compareTo(a.percentage));

    return allocations;
  }

  /// Normalize asset type names
  String _normalizeAssetType(String type) {
    final lowerType = type.toLowerCase();
    if (lowerType.contains('stock') || lowerType.contains('equity')) {
      return 'Stocks';
    } else if (lowerType.contains('bond') || lowerType.contains('fixed income')) {
      return 'Bonds';
    } else if (lowerType.contains('etf')) {
      return 'ETFs';
    } else if (lowerType.contains('crypto')) {
      return 'Crypto';
    } else if (lowerType.contains('mutual fund')) {
      return 'Mutual Funds';
    } else if (lowerType.contains('cash') || lowerType.contains('savings')) {
      return 'Cash';
    }
    return type; // Return original if no match
  }

  Widget _buildAssetAllocationChart(PortfolioSummary portfolio, bool isDark) {
    final allocations = _calculateAssetAllocation(portfolio);
    
    if (allocations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            'No asset allocation data available',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    return AssetAllocationDonutChart(
      allocations: allocations,
      size: 220,
      showLegend: true,
      showCenterText: false,
    );
  }

  /// Build polished empty state for portfolio screen
  PreferredSizeWidget _buildAppBar(bool isDark) {
    return GradientAppBar(
      title: 'Portfolio',
      icon: Icons.account_balance_wallet_rounded,
    );
  }

  Scaffold _buildBaseScaffold({
    required bool isDark,
    required Widget body,
  }) {
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: _buildAppBar(isDark),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: body,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRiskRequiredState(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.psychology_alt_outlined,
            size: 64,
            color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Complete your risk profile',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Finish the quick assessment so we know how bold or cautious to make your practice portfolio.',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          OriginButton(
            text: 'Start risk assessment',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const RiskProfilingChatScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState({required bool isDark, required String message}) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 56,
            color: AppColors.warning,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Unable to load your portfolio',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          OriginButton(
            text: 'Try again',
            onPressed: _refreshPortfolio,
            backgroundColor: AppColors.brandPrimary,
            textColor: AppColors.neutral0,
          ),
        ],
      ),
    );
  }

  Widget _buildLastUpdatedChip(DateTime timestamp, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: (isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceHigh).withOpacity(0.6),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.borderLight,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule, size: 12, color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            _formatRelativeTime(timestamp),
            style: AppTypography.labelSmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuarterlyPerformanceCard({
    required PortfolioSummary portfolio,
    required List<PerformanceDataPoint> performanceData,
    required bool isDark,
  }) {
    final totalReturn = portfolio.totalGainLossPercent;
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Q2 Performance Review',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _miniKpiTile(
                'Total Return',
                '${totalReturn >= 0 ? '+' : ''}${totalReturn.toStringAsFixed(1)}%',
                isDark,
              ),
              _miniKpiTile('Mutual Funds', '+8%', isDark),
              _miniKpiTile('Equities', '+3%', isDark),
              _miniKpiTile('Fixed Income', '+4%', isDark),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Portfolio Performance',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '₦${_formatCurrency(portfolio.totalValue)}',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 140,
            child: ClipRect(child: _buildLineChart(performanceData, isDark)),
          ),
        ],
      ),
    );
  }

  Widget _miniKpiTile(String label, String value, bool isDark) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.neutral100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.success,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsCard({required bool isDark}) {
    final items = const [
      'Your portfolio is performing well. Keep allocations steady and watch volatility.',
      'Understanding Market Volatility',
      'Diversification Strategies',
    ];
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recommendations',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...items.map(
            (text) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      text,
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      ),
                      maxLines: null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OriginButton(
            text: 'View Detailed Report',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const DetailedReportScreen(),
                ),
              );
            },
            backgroundColor: AppColors.charcoal,
            textColor: Colors.white,
            isFullWidth: true,
          ),
        ],
      ),
    );
  }

  Widget _buildDiversifyCard({
    required PortfolioSummary current,
    required bool isDark,
  }) {
    final persona = MockDataService().personaById('balanced_core');
    final rec = MockDataService().getRecommendationForCategory(persona.riskCategory);
    final currentAllocations = _calculateAssetAllocation(current);
    final suggestedAllocations = rec.allocations.asMap().entries.map((entry) {
      final colors = [
        const Color(0xFF6366F1),
        const Color(0xFF10B981),
        const Color(0xFFF59E0B),
        const Color(0xFFEF4444),
        const Color(0xFF8B5CF6),
        const Color(0xFF06B6D4),
      ];
      final color = colors[entry.key % colors.length];
      final a = entry.value;
      return AssetAllocationData(
        assetClass: a.assetClass,
        percentage: a.percentage,
        value: a.percentage,
        color: color,
      );
    }).toList();
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Time to Diversify?',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _allocationList(
                  title: 'Your Current Portfolio',
                  allocations: currentAllocations,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _allocationList(
                  title: 'Suggested Diversification',
                  allocations: suggestedAllocations,
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const ExplainDiversificationScreen(),
                  ),
                );
              },
              child: const Text('Explain diversification'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OriginButton(
            text: 'Explore Diversification',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const ExplainDiversificationScreen(),
                ),
              );
            },
            backgroundColor: AppColors.brandPrimary,
            textColor: Colors.white,
            isFullWidth: true,
          ),
          const SizedBox(height: AppSpacing.sm),
          OriginButton(
            text: 'Remind Me Later',
            isOutlined: true,
            onPressed: () {
              Navigator.of(context).pop(); // Close the dialog/sheet
            },
            isFullWidth: true,
          ),
        ],
      ),
    );
  }

  Widget _allocationList({
    required String title,
    required List<AssetAllocationData> allocations,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...allocations.take(3).map(
          (a) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${a.assetClass}: ${a.percentage.toStringAsFixed(0)}%',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _formatRelativeTime(DateTime timestamp) {
    final difference = DateTime.now().difference(timestamp);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return DateFormat('MMM d • h:mma').format(timestamp);
  }

  Widget _buildEmptyState({
    required bool isDark,
    required bool hasRiskProfile,
  }) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: (isDark ? AppColors.gold : AppColors.charcoal).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.pie_chart_outline,
              size: 60,
              color: isDark ? AppColors.gold : AppColors.charcoal,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Build your first mock portfolio',
            style: AppTypography.displaySmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'We\'ll instantly create a demo portfolio for you. No APIs, no waiting.',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xxl),
          OriginButton(
            text: 'Create mock portfolio',
            onPressed: () async {
              final provider = context.read<PortfolioProvider>();
              final mockPortfolio = await MockDataService().createMockPortfolioFromPersona(
                'balanced_core',
                initialInvestment: 2000000.0,
              );
              provider.setPortfolioDirectly(mockPortfolio);
            },
            backgroundColor: AppColors.brandPrimary,
            textColor: AppColors.neutral0,
          ),
        ],
      ),
    );
  }
}

