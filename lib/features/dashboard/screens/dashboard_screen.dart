import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/performance_chart.dart';
import '../../../widgets/enhanced_card.dart';
import '../../../widgets/metric_card.dart';
import '../../../widgets/status_badge.dart' show StatusBadge, BadgePriority, BadgeSize;
import '../../../widgets/illustration_container.dart';
import '../../portfolio_health/widgets/bee_hive_visualization.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../widgets/skeleton_loader.dart';
import '../../../widgets/empty_state.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../core/providers/portfolio_provider.dart';
import '../../../core/providers/dashboard_provider.dart';
import '../../../core/providers/insights_provider.dart';
import '../../../core/providers/savings_provider.dart';
import '../../../core/models/load_state.dart' hide EmptyState;
import '../../portfolio_health/models/health_score.dart';
import '../../behavioral_intervention/screens/intervention_screen.dart';
import '../../behavioral_intervention/models/intervention.dart';
import '../../risk_profiling/screens/risk_profiling_chat_screen.dart';
import '../../risk_profiling/screens/risk_profiling_screen.dart';
import '../../navigation/main_navigation.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../settings/screens/settings_screen.dart';
import '../../discovery/screens/asset_discovery_screen.dart';
import '../../portfolio/models/stock_quote.dart';
import '../../../core/services/market_data_service.dart';
import 'package:flutter/foundation.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/services/onboarding_service.dart';
import '../../tax_optimization/models/tax_analysis.dart';
import '../../tax_optimization/screens/tax_optimization_dashboard.dart';
import '../../portfolio/screens/analytics_dashboard_screen.dart';
import '../../portfolio/screens/asset_details_screen.dart';
import '../../portfolio/screens/portfolio_screen.dart';
import 'aurora_chat_screen.dart';
import '../../portfolio/screens/portfolio_builder_screen.dart';
import '../../portfolio/screens/asset_details_screen.dart';
import '../../portfolio/models/portfolio_holding.dart'
    show
        PortfolioSummary,
        PortfolioHolding,
        PerformanceDataPoint;
import '../../portfolio/services/virtual_wallet_service.dart';
import '../../portfolio/models/virtual_wallet.dart';
import '../../portfolio_health/screens/portfolio_health_details_screen.dart';
import '../../portfolio_health/screens/portfolio_explain_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _taxService = ServiceLocator().taxOptimizationService;
  final _onboardingService = ServiceLocator().onboardingService;
  final MarketDataService _marketDataService = ServiceLocator().marketDataService;
  final _virtualWalletService = VirtualWalletService();
  TaxAnalysis? _taxAnalysis;
  OnboardingStatus? _onboardingStatus;
  VirtualWallet? _virtualWallet;
  String _performanceRange = '1M';
  final List<_MarketLabTab> _marketLabTabs = const [
    _MarketLabTab(
      id: 'NGX',
      label: 'NGX',
      tickers: ['DANGCEM', 'GTCO', 'MTNN', 'BUACEMENT'],
    ),
    _MarketLabTab(
      id: 'USTECH',
      label: 'US Tech',
      tickers: ['AAPL', 'MSFT', 'GOOGL', 'TSLA'],
    ),
    _MarketLabTab(
      id: 'FX',
      label: 'FX',
      tickers: ['USDNGN', 'EURUSD', 'XAUUSD'],
    ),
  ];
  String _selectedMarketTab = 'NGX';
  Map<String, List<StockQuote>> _marketLabQuotes = {};
  bool _isMarketLabLoading = true;
  List<_SectorTrend> _sectorTrends = [];
  bool _isSectorTrendsLoading = true;
  List<StockQuote> _recommendedQuotes = const [];

  @override
  void initState() {
    super.initState();
    // Load data from providers
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkOnboardingStatus();
      _loadVirtualWallet();
      context.read<PortfolioProvider>().loadPortfolio();
      context.read<DashboardProvider>().loadDashboardData();
      context.read<InsightsProvider>().loadAlerts();
      _loadTaxAnalysis();
      _loadMarketLabData();
      _loadDiscoveryTiles();
      _loadSectorTrends();
    });
  }

  Future<void> _loadVirtualWallet() async {
    try {
      // Only get wallet if it exists - don't auto-create
      final wallet = await _virtualWalletService.getWallet();
      if (mounted) {
        setState(() {
          _virtualWallet = wallet; // Can be null for new users
        });
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error loading virtual wallet: $e');
      }
      // Don't set wallet if error - new users should see empty state
      if (mounted) {
        setState(() {
          _virtualWallet = null;
        });
      }
    }
  }

  Future<void> _checkOnboardingStatus() async {
    try {
      final status = await _onboardingService.getOnboardingStatus();
      if (mounted) {
        setState(() {
          _onboardingStatus = status;
        });
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error checking onboarding status: $e');
      }
    }
  }

  Future<void> _loadTaxAnalysis() async {
    final portfolio = context.read<PortfolioProvider>().currentPortfolio;
    if (portfolio == null) return;

    try {
      final analysis = await _taxService.analyzeTaxImplications(
        portfolio: portfolio,
      );
      if (mounted) {
        setState(() {
          _taxAnalysis = analysis;
        });
      }
    } catch (e) {
      // Silently fail - tax analysis is not critical
      if (kDebugMode) {
        debugPrint('Tax analysis error: $e');
      }
    }
  }

  Future<void> _loadMarketLabData() async {
    setState(() {
      _isMarketLabLoading = true;
    });

    final quotesMap = <String, List<StockQuote>>{};

    for (final tab in _marketLabTabs) {
      final tabQuotes = <StockQuote>[];
      for (final ticker in tab.tickers) {
        try {
          final quote = await _marketDataService.getQuote(ticker);
          tabQuotes.add(quote);
        } catch (e) {
          if (kDebugMode) {
            debugPrint('Market Lab quote failed for $ticker: $e');
          }
        }
      }
      quotesMap[tab.id] = tabQuotes;
    }

    if (!mounted) return;
    setState(() {
      _marketLabQuotes = quotesMap;
      _isMarketLabLoading = false;
    });
  }

  Future<void> _loadDiscoveryTiles() async {
    final tickers = ['VOD', 'QQQ', 'AMZN', 'BTCUSD'];
    final quotes = <StockQuote>[];
    for (final ticker in tickers) {
      try {
        final quote = await _marketDataService.getQuote(ticker);
        quotes.add(quote);
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Recommendation quote failed for $ticker: $e');
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _recommendedQuotes = quotes;
    });
  }

  /// Load sector trends from representative stocks
  Future<void> _loadSectorTrends() async {
    setState(() {
      _isSectorTrendsLoading = true;
    });

    try {
      // Define sectors with representative stocks
      final sectors = [
        {
          'name': 'Financial Services',
          'tickers': ['GTCO', 'ZENITHBANK', 'UBA', 'ACCESS'],
        },
        {
          'name': 'Consumer Goods',
          'tickers': ['NESTLE', 'BUACEMENT', 'DANGCEM'],
        },
        {
          'name': 'Energy & Oil',
          'tickers': ['SEPLAT', 'MTNN'],
        },
        {
          'name': 'Tech Stocks',
          'tickers': ['AAPL', 'MSFT', 'GOOGL', 'TSLA'],
        },
      ];

      final trends = <_SectorTrend>[];

      for (final sector in sectors) {
        final sectorName = sector['name'] as String;
        final tickers = sector['tickers'] as List<String>;

        try {
          // Fetch quotes for sector stocks
          final quotes = await _marketDataService.getQuotes(tickers);

          if (quotes.isNotEmpty) {
            // Calculate average change for sector
            final avgChange = quotes
                .map((q) => q.changePercent)
                .reduce((a, b) => a + b) /
                quotes.length;

            final changeString = '${avgChange >= 0 ? '+' : ''}${avgChange.toStringAsFixed(1)}%';
            trends.add(_SectorTrend(sectorName, changeString, avgChange >= 0));
          } else {
            // Fallback: show neutral trend if no data
            trends.add(_SectorTrend(sectorName, '0.0%', true));
          }
        } catch (e) {
          if (kDebugMode) {
            debugPrint('Sector trend failed for $sectorName: $e');
          }
          // Fallback: show neutral trend on error
          trends.add(_SectorTrend(sectorName, '0.0%', true));
        }
      }

      if (!mounted) return;
      setState(() {
        _sectorTrends = trends;
        _isSectorTrendsLoading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error loading sector trends: $e');
      }
      if (!mounted) return;
      setState(() {
        _isSectorTrendsLoading = false;
        // Keep empty trends if loading fails - UI will handle empty state
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // Get data from providers
    final portfolioProvider = context.watch<PortfolioProvider>();
    final dashboardProvider = context.watch<DashboardProvider>();
    final insightsProvider = context.watch<InsightsProvider>();
    final savingsProvider = context.watch<SavingsProvider>();
    
    final portfolio = portfolioProvider.currentPortfolio;
    final healthScore = dashboardProvider.currentHealthScore;
    final healthScoreState = dashboardProvider.healthScoreState;
    final alerts = insightsProvider.currentAlerts;
    final performanceData =
        portfolioProvider.getPerformanceForTimeframe(_performanceRange);
    // Calculate total savings from products directly (same as savings screen)
    final savingsProducts = savingsProvider.currentProducts;
    final totalSavings = savingsProducts.fold<double>(0, (sum, product) => sum + product.balance);

    return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral50,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Savvy Bee Invest 🚀',
          style: AppTypography.titleLarge.copyWith(
            color: isDark
                ? AppColors.darkTextPrimary
                : AppColors.textPrimary,
          ),
        ),
        actions: [
                 IconButton(
                   icon: const Icon(Icons.notifications_outlined),
                   onPressed: () {
                     Navigator.of(context).push(
                       MaterialPageRoute(
                         builder: (context) => const NotificationsScreen(),
                       ),
                     );
                   },
                 ),
                 IconButton(
                   icon: const Icon(Icons.settings_outlined),
                   onPressed: () {
                     Navigator.of(context).push(
                       MaterialPageRoute(
                         builder: (context) => const SettingsScreen(),
                       ),
                     );
                   },
                 ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.md),
              _buildHeroSection(
                isDark: isDark,
                portfolio: portfolio,
                status: _onboardingStatus,
                healthScore: healthScore,
                totalSavings: totalSavings,
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Only show KPI grid if user has real data (portfolio, savings, wallet) or health score
              if ((portfolio != null || _virtualWallet != null || totalSavings > 0) || healthScore != null) ...[
                _buildKpiGrid(
                  isDark: isDark,
                  portfolio: portfolio,
                  healthScore: healthScore,
                  totalSavings: totalSavings,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],

              if (_onboardingStatus == OnboardingStatus.notStarted) ...[
                _buildNoRiskProfileEmptyState(isDark),
                const SizedBox(height: AppSpacing.xxl),
              ] else if (_onboardingStatus == OnboardingStatus.profileComplete && portfolio == null) ...[
                _buildNoPortfolioEmptyState(isDark),
                const SizedBox(height: AppSpacing.xxl),
              ] else ...[
                _buildPerformanceBeeSection(
                  isDark: isDark,
                  performanceData: performanceData,
                  healthScoreState: healthScoreState,
                  healthScore: healthScore,
                ),
                const SizedBox(height: AppSpacing.xxl),

                _buildAIInsightBubble(isDark),
                const SizedBox(height: AppSpacing.md),
                _buildInsightsCarousel(
                  isDark: isDark,
                  insights: alerts,
                ),
                const SizedBox(height: AppSpacing.xxl),

              // Tax Optimization Card
              if (portfolio != null && _taxAnalysis != null) ...[
                _buildTaxOptimizationCard(isDark),
                const SizedBox(height: AppSpacing.xxl),
              ],

              _buildMarketLabSection(isDark),
              const SizedBox(height: AppSpacing.xxl),

              _buildDiscoveryTiles(isDark),
              const SizedBox(height: AppSpacing.xxl),

              ], // Close else block
              
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Color _getFactorColor(HealthFactorStatus status, bool isDark) {
    switch (status) {
      case HealthFactorStatus.excellent:
        return AppColors.success;
      case HealthFactorStatus.good:
        return AppColors.gold;
      case HealthFactorStatus.fair:
        return AppColors.warning;
      case HealthFactorStatus.needsAttention:
        return AppColors.error;
    }
  }

  /// Build empty state for users without risk profile
  Widget _buildNoRiskProfileEmptyState(bool isDark) {
    return EmptyState(
      icon: Icons.psychology_outlined,
      title: 'Complete Your Risk Assessment',
      message: 'Understanding your risk tolerance helps us create a portfolio tailored to your goals. Take 2 minutes to complete your personalized risk profile.',
      actionLabel: 'Start Risk Assessment',
      onAction: () {
        HapticFeedbackService.medium();
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const RiskProfilingChatScreen(),
          ),
        );
      },
      iconColor: isDark ? AppColors.brandAmber : AppColors.neutral900,
    );
  }

  Widget _buildAIInsightBubble(bool isDark) {
    // Generate a simple AI insight based on portfolio state
    final portfolio = context.read<PortfolioProvider>().currentPortfolio;
    String insight;
    
    if (portfolio == null) {
      insight = 'Start investing to see personalized insights';
    } else if (portfolio.totalGainLossPercent > 5) {
      insight = 'Your portfolio beat inflation this quarter.';
    } else if (portfolio.totalGainLossPercent < -5) {
      insight = 'Market volatility detected. Stay the course.';
    } else {
      insight = 'Portfolio aligned with your risk profile.';
    }
    
    return EnhancedCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      elevated: true,
      child: Row(
        children: [
          IllustrationContainer(
            icon: Icons.auto_awesome,
            color: AppColors.gold,
            size: 40,
            elevated: true,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              insight,
              style: AppTypography.bodyMedium.copyWith(
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsCarousel({
    required bool isDark,
    required List<Intervention> insights,
  }) {
    if (insights.isEmpty) {
      return EnhancedCard(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        elevated: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IllustrationContainer(
                  icon: Icons.psychology_outlined,
                  color: AppColors.gold,
                  size: 40,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'AI Insights',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'AI Insights',
              style: AppTypography.titleLarge.copyWith(
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.textPrimary,
              ),
            ),
            Text(
              '${insights.length} new',
              style: AppTypography.bodySmall.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 160,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemBuilder: (context, index) {
              final insight = insights[index];
              return SizedBox(
                width: 280,
                child: EnhancedCard(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  elevated: true,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) =>
                            InterventionScreen(intervention: insight),
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IllustrationContainer(
                            icon: Icons.psychology,
                            color: AppColors.gold,
                            size: 36,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              insight.title,
                              maxLines: null,
                              overflow: TextOverflow.visible,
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
                      Expanded(
                        child: Text(
                          insight.message,
                          maxLines: null,
                          overflow: TextOverflow.visible,
                          style: AppTypography.bodySmall.copyWith(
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
            },
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
            itemCount: insights.length,
          ),
        ),
      ],
    );
  }

  /// Build empty state for users without portfolio
  Widget _buildNoPortfolioEmptyState(bool isDark) {
    return EmptyState(
      icon: Icons.pie_chart_outline,
      title: 'Build Your Portfolio',
      message: 'Create your first AI-optimized portfolio based on your risk profile. Our intelligent system will recommend the perfect asset allocation for your investment goals.',
      actionLabel: 'Create Portfolio',
      onAction: () async {
        HapticFeedbackService.medium();
        final riskProfile = await _onboardingService.getCurrentRiskProfile();
        if (riskProfile != null && mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => PortfolioBuilderScreen(riskProfile: riskProfile),
            ),
          );
        }
      },
      iconColor: isDark ? AppColors.brandAmber : AppColors.neutral900,
    );
  }

  Widget _buildPerformanceBeeSection({
    required bool isDark,
    required List<PerformanceDataPoint> performanceData,
    required LoadState healthScoreState,
    required PortfolioHealthScore? healthScore,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;
        final performanceCard = Expanded(
          child: _buildPerformanceCard(isDark, performanceData),
        );
        final beeCard = Expanded(
          child: _buildBeeCard(
            isDark: isDark,
            healthScoreState: healthScoreState,
            healthScore: healthScore,
          ),
        );

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              performanceCard,
              const SizedBox(width: AppSpacing.md),
              beeCard,
            ],
          );
        }
        return Column(
          children: [
            _buildPerformanceCard(isDark, performanceData),
            const SizedBox(height: AppSpacing.md),
            _buildBeeCard(
              isDark: isDark,
              healthScoreState: healthScoreState,
              healthScore: healthScore,
            ),
          ],
        );
      },
    );
  }

  Widget _buildPerformanceCard(bool isDark, List<PerformanceDataPoint> data) {
    final ranges = ['1W', '1M', '3M', '6M', 'YTD', '1Y'];
    return EnhancedCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      elevated: true,
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const AnalyticsDashboardScreen(),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                    'Performance',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
              ),
              Flexible(
                child: Wrap(
                spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                children: ranges.map((range) {
                  final selected = _performanceRange == range;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _performanceRange = range;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: selected
                            ? (isDark
                                    ? AppColors.gold
                                    : AppColors.charcoal)
                                .withOpacity(0.15)
                            : Colors.transparent,
                        border: Border.all(
                          color: selected
                              ? (isDark ? AppColors.gold : AppColors.charcoal)
                              : (isDark
                                  ? AppColors.darkBorder
                                  : AppColors.borderLight),
                        ),
                      ),
                      child: Text(
                        range,
                        style: AppTypography.labelSmall.copyWith(
                          color: selected
                              ? (isDark ? AppColors.gold : AppColors.charcoal)
                              : (isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary),
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.normal,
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
            child: data.isEmpty
                ? Center(
                    child: Text(
                      'No performance history yet',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  )
                : _buildPerformanceChart(data, isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceChart(List<PerformanceDataPoint> data, bool isDark) {
    final minValue =
        data.map((e) => e.value).reduce((a, b) => a < b ? a : b);
    final maxValue =
        data.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    final range = maxValue - minValue == 0 ? 1 : maxValue - minValue;
    final padding = range * 0.1;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (data.length - 1).toDouble(),
        minY: minValue - padding,
        maxY: maxValue + padding,
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: data.length > 6
                  ? (data.length / 4).floorToDouble()
                  : 1,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= data.length) {
                  return const SizedBox.shrink();
                }
                final date = data[index].date;
                return Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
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
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              interval: range / 4,
              getTitlesWidget: (value, meta) {
                return Text(
                  '₦${_formatCompactCurrency(value)}',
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
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: isDark
                ? AppColors.darkBorder.withOpacity(0.2)
                : AppColors.borderLight.withOpacity(0.4),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(
            color: isDark
                ? AppColors.darkBorder.withOpacity(0.4)
                : AppColors.borderLight.withOpacity(0.6),
          ),
        ),
        lineBarsData: [
          // Portfolio line
          LineChartBarData(
            spots: data
                .asMap()
                .entries
                .map((entry) => FlSpot(
                      entry.key.toDouble(),
                      entry.value.value,
                    ))
                .toList(),
            isCurved: true,
            color: AppColors.success,
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  AppColors.success.withOpacity(0.3),
                  Colors.transparent,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          // Inflation benchmark (simplified - flat line for now)
          LineChartBarData(
            spots: data
                .asMap()
                .entries
                .map((entry) {
                  // Inflation ~15% annually, so ~1.25% monthly
                  final inflationValue = data.first.value * (1 + (entry.key * 0.0125));
                  return FlSpot(entry.key.toDouble(), inflationValue);
                })
                .toList(),
            isCurved: true,
            color: AppColors.textSecondary.withOpacity(0.5),
            barWidth: 2,
            dotData: const FlDotData(show: false),
            dashArray: [5, 5],
          ),
          // Treasury Bill benchmark (simplified)
          LineChartBarData(
            spots: data
                .asMap()
                .entries
                .map((entry) {
                  // T-Bill ~12% annually, so ~1% monthly
                  final tbillValue = data.first.value * (1 + (entry.key * 0.01));
                  return FlSpot(entry.key.toDouble(), tbillValue);
                })
                .toList(),
            isCurved: true,
            color: AppColors.gold.withOpacity(0.6),
            barWidth: 2,
            dotData: const FlDotData(show: false),
            dashArray: [5, 5],
          ),
        ],
      ),
    );
  }

  Widget _buildBeeCard({
    required bool isDark,
    required LoadState healthScoreState,
    required PortfolioHealthScore? healthScore,
  }) {
    Widget child;
    if (healthScoreState is LoadingState) {
      child = SizedBox(
        height: 220,
        child: Center(
          child: SkeletonLoader(
            width: 180,
            height: 180,
            borderRadius: BorderRadius.circular(90),
          ),
        ),
      );
    } else if (healthScore == null) {
      child = Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Text(
          'No health data',
          style: AppTypography.bodyMedium.copyWith(
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      );
    } else {
      child = Column(
        children: [
          BeeHiveVisualization(
            healthScore: healthScore,
            size: 180,
          ),
          const SizedBox(height: AppSpacing.md),
          _buildHealthFactors(healthScore, isDark),
        ],
      );
    }

    return EnhancedCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      elevated: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Portfolio Health',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (healthScore != null)
                Row(
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PortfolioExplainScreen(score: healthScore),
                          ),
                        );
                      },
                      child: const Text('Explain'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PortfolioHealthDetailsScreen(score: healthScore),
                          ),
                        );
                      },
                      child: const Text('Details'),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          child,
        ],
      ),
    );
  }

  Widget _buildHealthFactors(PortfolioHealthScore score, bool isDark) {
    return Column(
      children: score.factors.take(3).map((factor) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _getFactorColor(factor.status, isDark),
                    boxShadow: [
                      BoxShadow(
                        color: _getFactorColor(factor.status, isDark).withValues(alpha: 0.4),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        factor.name,
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${factor.score.toStringAsFixed(0)}%',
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
          );
      }).toList(),
    );
  }

  Widget _buildTaxOptimizationCard(bool isDark) {
    final formatter = NumberFormat('#,###');
    final savings = _taxAnalysis!.potentialSavings;
    final current = _taxAnalysis!.currentTaxLiability;
    final opportunities = _taxAnalysis!.opportunities;
    final updatedAt = _taxAnalysis!.timestamp;

    return EnhancedCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      elevated: true,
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
              IllustrationContainer(
                icon: Icons.calculate_outlined,
                color: AppColors.success,
                size: 40,
                elevated: true,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Tax Optimization',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                'Updated • ${DateFormat.MMMd().format(updatedAt)}',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _TaxMetric(
                  label: 'Potential Savings',
                  value: '₦${formatter.format(savings)}',
                  valueColor: AppColors.success,
                ),
              ),
              Expanded(
                child: _TaxMetric(
                  label: 'Current Liability',
                  value: '₦${formatter.format(current)}',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (opportunities.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.sm),
                Column(
                  children: opportunities.take(3).map((opportunity) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            size: 16,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              opportunity.description,
                              style: AppTypography.bodySmall.copyWith(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            '₦${formatter.format(opportunity.potentialSavings)}',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                if (opportunities.length > 3)
                  Text(
                    '+ ${opportunities.length - 3} more',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.gold : AppColors.charcoal,
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                OriginButton(
                  text: 'Review Tax Playbook',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const TaxOptimizationDashboard(),
                      ),
                    );
                  },
                  isFullWidth: false,
                  width: 220,
                ),
              ],
            )
          else
            Text(
              'No tax adjustments',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMarketLabSection(bool isDark) {
    final activeTab = _marketLabTabs
        .firstWhere((tab) => tab.id == _selectedMarketTab, orElse: () => _marketLabTabs.first);
    final quotes = _marketLabQuotes[_selectedMarketTab] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Market Lab',
              style: AppTypography.titleLarge.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
            ),
            TextButton(
              onPressed: _navigateToDiscover,
              child: Text(
                'Open Discover',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.gold : AppColors.charcoal,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _marketLabTabs.map((tab) {
              final selected = tab.id == _selectedMarketTab;
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: ChoiceChip(
                  label: Text(tab.label),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _selectedMarketTab = tab.id;
                    });
                  },
                  selectedColor:
                      (isDark ? AppColors.gold : AppColors.charcoal).withOpacity(0.15),
                  labelStyle: AppTypography.bodySmall.copyWith(
                    color: selected
                        ? (isDark ? AppColors.gold : AppColors.charcoal)
                        : (isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary),
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                  backgroundColor: Colors.transparent,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: selected
                          ? (isDark ? AppColors.gold : AppColors.charcoal)
                          : (isDark
                              ? AppColors.darkBorder
                              : AppColors.borderLight),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 170,
          child: _isMarketLabLoading
              ? Center(
                  child: SkeletonLoader(
                    width: double.infinity,
                    height: 150,
                    borderRadius: BorderRadius.circular(16),
                  ),
                )
              : quotes.isEmpty
                  ? Center(
                      child: Text(
                        'No data available for ${activeTab.label}',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      ),
                    )
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemBuilder: (context, index) => _MarketAssetCard(
                        quote: quotes[index],
                        isDark: isDark,
                      ),
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: AppSpacing.md),
                      itemCount: quotes.length,
                    ),
        ),
      ],
    );
  }

  Widget _buildDiscoveryTiles(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Discovery',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SizedBox(height: AppSpacing.md),
        if (_isSectorTrendsLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_sectorTrends.isEmpty)
          EnhancedCard(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            elevated: true,
            child: Row(
              children: [
                IllustrationContainer(
                  icon: Icons.trending_up,
                  color: AppColors.gold,
                  size: 40,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Sector trends loading...',
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            children: _sectorTrends
                .map((trend) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: EnhancedCard(
                        elevated: true,
                        child: Row(
                          children: [
                            IllustrationContainer(
                              icon: trend.isPositive
                                  ? Icons.trending_up
                                  : Icons.trending_down,
                              color: trend.isPositive
                                  ? AppColors.success
                                  : AppColors.error,
                              size: 46,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                trend.name,
                                style: AppTypography.bodyLarge.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              trend.change,
                              style: AppTypography.titleSmall.copyWith(
                                color: trend.isPositive
                                    ? AppColors.success
                                    : AppColors.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ))
                .toList(),
          ),
        const SizedBox(height: AppSpacing.xl),
        const SizedBox(height: AppSpacing.sm),
        if (_recommendedQuotes.isEmpty)
          EnhancedCard(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            elevated: true,
            child: Row(
              children: [
                IllustrationContainer(
                  icon: Icons.auto_awesome_outlined,
                  color: AppColors.brandPrimary,
                  size: 40,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'No recommendations',
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            children: _recommendedQuotes
                .map(
                  (quote) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _MarketAssetCard(
                      quote: quote,
                      isDark: isDark,
                      dense: true,
                    ),
                  ),
                )
                .toList(),
          ),
      ],
    );
  }

  Widget _buildHeroSection({
    required bool isDark,
    required PortfolioSummary? portfolio,
    required OnboardingStatus? status,
    required PortfolioHealthScore? healthScore,
    required double totalSavings,
  }) {
    // Calculate total wealth: portfolio + savings + cash
    final portfolioValue = portfolio?.totalValue ?? 0.0;
    final walletValue = _virtualWallet?.totalValue ?? 0.0;
    final totalWealth = portfolioValue + totalSavings + walletValue;
    final hasRealData = portfolio != null || _virtualWallet != null || totalSavings > 0;
    final gainLoss = portfolio?.totalGainLoss ?? 0;
    final gainLossPercent = portfolio?.totalGainLossPercent ?? 0;
    final dailyDelta = _calculateDailyMove(portfolio);
    final cashBuffer = _virtualWallet?.availableCash ?? _calculateCashBuffer(portfolio);
    final healthScoreValue = healthScore?.overallScore.toStringAsFixed(0);
    final healthStatus = healthScore?.status ?? 'Calibrating';
    final onboardingChip = status == OnboardingStatus.notStarted
        ? 'Finish risk profile'
        : status == OnboardingStatus.profileComplete && portfolio == null
            ? 'Build first mock portfolio'
            : 'Coach synced';

    final chips = <String>[
      if (healthScoreValue != null) 'Health score $healthScoreValue/100',
      'Status · $healthStatus',
      onboardingChip,
    ];

    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandPrimary.withValues(alpha: 0.3),
            blurRadius: 50,
            offset: const Offset(0, 20),
            spreadRadius: 2,
          ),
          BoxShadow(
            color: AppColors.brandMint.withValues(alpha: 0.15),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const AuroraChatScreen(),
                  ),
                );
              },
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Aurora · AI Wealth Coach',
                          style: AppTypography.bodyMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.visible,
                          maxLines: null,
                        ),
                        Text(
                          'Daily discipline + predictive guardrails',
                          style: AppTypography.bodySmall.copyWith(
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                          overflow: TextOverflow.visible,
                          maxLines: null,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward, color: Colors.white),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Total wealth',
              style: AppTypography.bodyMedium.copyWith(
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              hasRealData 
                  ? '₦${_formatCompactCurrency(totalWealth)}'
                  : '₦0.00',
              style: AppTypography.displayMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            if (hasRealData && portfolio != null)
              Text(
                '${gainLoss >= 0 ? '+' : ''}₦${_formatCompactCurrency(gainLoss)} '
                '(${gainLossPercent >= 0 ? '+' : ''}${gainLossPercent.toStringAsFixed(2)}%) since day 1',
                style: AppTypography.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              )
            else if (status == OnboardingStatus.notStarted)
              Text(
                'Complete your risk profile to get started',
                style: AppTypography.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              )
            else if (status == OnboardingStatus.profileComplete && portfolio == null)
              Text(
                'Create your first portfolio to begin investing',
                style: AppTypography.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              )
            else
              Text(
                'Set up your account to see your wealth',
                style: AppTypography.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: chips.map((chip) => _DashboardChip(text: chip)).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: _HeroStatTile(
                    title: 'Daily move',
                    value: dailyDelta != null
                        ? '${dailyDelta.value >= 0 ? '+' : ''}₦${_formatCompactCurrency(dailyDelta.value)}'
                        : 'Awaiting data',
                    helper: dailyDelta != null
                        ? '${dailyDelta.percent >= 0 ? '+' : ''}${dailyDelta.percent.toStringAsFixed(1)}% vs prev day'
                        : 'Connect markets',
                    valueColor: Colors.white,
                    helperColor: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _HeroStatTile(
                    title: 'Cash buffer',
                    value: hasRealData 
                        ? '₦${_formatCompactCurrency(cashBuffer)}'
                        : '₦0.00',
                    helper: hasRealData 
                        ? 'Ready-to-deploy liquidity'
                        : 'Add funds to start',
                    valueColor: Colors.white,
                    helperColor: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPremiumKpiGrid({
    required bool isDark,
    required PortfolioSummary? portfolio,
    required PortfolioHealthScore? healthScore,
    required double totalSavings,
  }) {
    // Calculate total wealth: portfolio + savings + cash
    final portfolioValue = portfolio?.totalValue ?? 0.0;
    final walletValue = _virtualWallet?.totalValue ?? 0.0;
    final totalValue = portfolioValue + totalSavings + walletValue;
    final hasRealData = portfolio != null || _virtualWallet != null || totalSavings > 0;
    final gainLoss = portfolio?.totalGainLoss ?? 0;
    final bestPerformer = _getBestPerformingFund(portfolio);
    final volatility = _calculateVolatility(portfolio);

    final metrics = [
      {
        'label': 'Current Value',
        'value': hasRealData 
            ? '₦${_formatCompactCurrency(totalValue)}'
            : '₦147M',
        'helper': hasRealData 
            ? 'All holdings incl. cash'
            : 'All holdings incl. cash',
        'icon': Icons.account_balance_wallet_rounded,
        'gradient': [AppColors.brandPrimary, AppColors.brandMint],
        'valueColor': null,
      },
      {
        'label': 'Profit/Loss',
        'value': hasRealData && portfolio != null
            ? '${gainLoss >= 0 ? '+' : ''}₦${_formatCompactCurrency(gainLoss)}'
            : '+₦145M',
        'helper': hasRealData && portfolio != null
            ? 'Lifetime performance'
            : 'Lifetime performance',
        'icon': Icons.trending_up_rounded,
        'gradient': [AppColors.success, AppColors.brandMint],
        'valueColor': hasRealData && portfolio != null && gainLoss != 0
            ? (gainLoss >= 0 ? AppColors.success : AppColors.error)
            : AppColors.success,
      },
      {
        'label': 'Best Fund',
        'value': bestPerformer ?? 'TBILL-182D',
        'helper': bestPerformer != null
            ? 'Top holding right now'
            : 'Top holding right now',
        'icon': Icons.star_rounded,
        'gradient': [AppColors.brandAmber, AppColors.brandLilac],
        'valueColor': null,
      },
      {
        'label': 'Volatility',
        'value': hasRealData && portfolio != null && volatility > 0
            ? '${volatility.toStringAsFixed(1)}%'
            : '0.0%',
        'helper': hasRealData && portfolio != null
            ? 'Rolling 30-day'
            : 'Rolling 30-day',
        'icon': Icons.waves_rounded,
        'gradient': [AppColors.brandLilac, AppColors.brandPrimary],
        'valueColor': null,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Text(
            'Portfolio Overview',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.35,
            crossAxisSpacing: AppSpacing.md,
            mainAxisSpacing: AppSpacing.md,
          ),
          itemCount: metrics.length,
          itemBuilder: (context, index) {
            final metric = metrics[index];
            return _PremiumMetricCard(
              label: metric['label'] as String,
              value: metric['value'] as String,
              helper: metric['helper'] as String,
              icon: metric['icon'] as IconData,
              gradient: metric['gradient'] as List<Color>,
              valueColor: metric['valueColor'] as Color?,
              isDark: isDark,
            );
          },
        ),
      ],
    );
  }

  Widget _buildKpiGrid({
    required bool isDark,
    required PortfolioSummary? portfolio,
    required PortfolioHealthScore? healthScore,
    required double totalSavings,
  }) {
    // Calculate total wealth: portfolio + savings + cash
    final portfolioValue = portfolio?.totalValue ?? 0.0;
    final walletValue = _virtualWallet?.totalValue ?? 0.0;
    final totalValue = portfolioValue + totalSavings + walletValue;
    final hasRealData = portfolio != null || _virtualWallet != null || totalSavings > 0;
    final gainLoss = portfolio?.totalGainLoss ?? 0;
    final bestPerformer = _getBestPerformingFund(portfolio);
    final volatility = _calculateVolatility(portfolio);

    final accentColors = [
      AppColors.brandPrimary,
      AppColors.brandMint,
      AppColors.brandAmber,
      AppColors.brandLilac,
    ];
    final icons = [
      Icons.account_balance_wallet_outlined,
      Icons.trending_up_outlined,
      Icons.auto_graph,
      Icons.waves_outlined,
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: MetricCard(
            label: 'Current Value',
            value: hasRealData 
                ? '₦${_formatCompactCurrency(totalValue)}'
                : '₦0.00',
            helper: hasRealData 
                ? 'All holdings incl. cash'
                : 'No portfolio yet',
            icon: icons[0],
            iconColor: accentColors[0],
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const PortfolioScreen(),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: MetricCard(
            label: 'Profit/Loss',
            value: hasRealData && portfolio != null
                ? '${gainLoss >= 0 ? '+' : ''}₦${_formatCompactCurrency(gainLoss)}'
                : '₦0.00',
            helper: hasRealData && portfolio != null
                ? 'Lifetime performance'
                : 'Start investing to track',
            icon: icons[1],
            iconColor: accentColors[1],
            valueColor: hasRealData && portfolio != null && gainLoss != 0
                ? (gainLoss >= 0 ? AppColors.success : AppColors.error)
                : null,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const AnalyticsDashboardScreen(),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: MetricCard(
            label: 'Best Fund',
            value: bestPerformer ?? '—',
            helper: bestPerformer != null
                ? 'Top holding right now'
                : 'No holdings yet',
            icon: icons[2],
            iconColor: accentColors[2],
            onTap: bestPerformer != null && portfolio != null
                ? () {
                    // Find the best performing holding and navigate to its details
                    final bestHolding = portfolio!.holdings.reduce((a, b) => 
                      a.gainLossPercent > b.gainLossPercent ? a : b
                    );
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => AssetDetailsScreen(symbol: bestHolding.symbol),
                      ),
                    );
                  }
                : null,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: MetricCard(
            label: 'Volatility',
            value: hasRealData && portfolio != null && volatility > 0
                ? '${volatility.toStringAsFixed(1)}%'
                : '0.0%',
            helper: hasRealData && portfolio != null
                ? 'Rolling 30-day'
                : 'Create portfolio to measure',
            icon: icons[3],
            iconColor: accentColors[3],
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const AnalyticsDashboardScreen(),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  _DailyDelta? _calculateDailyMove(PortfolioSummary? portfolio) {
    if (portfolio == null || portfolio.performanceData.length < 2) return null;
    final latest = portfolio.performanceData.last;
    final previous = portfolio.performanceData[portfolio.performanceData.length - 2];
    final valueDelta = latest.value - previous.value;
    final percentDelta = previous.value == 0 ? 0.0 : (valueDelta / previous.value) * 100;
    return _DailyDelta(value: valueDelta, percent: percentDelta);
  }

  double _calculateCashBuffer(PortfolioSummary? portfolio) {
    if (portfolio == null) return 0;
    return portfolio.holdings.fold<double>(0, (sum, holding) {
      if (_isCashHolding(holding)) {
        return sum + holding.totalValue;
      }
      return sum;
    });
  }

  bool _isCashHolding(PortfolioHolding holding) {
    final type = holding.type.toLowerCase();
    return type.contains('cash') ||
        type.contains('savings') ||
        type.contains('money market') ||
        type.contains('treasury');
  }

  String? _getBestPerformingFund(PortfolioSummary? portfolio) {
    if (portfolio == null || portfolio.holdings.isEmpty) return null;
    final best = portfolio.holdings.reduce((a, b) => 
      a.gainLossPercent > b.gainLossPercent ? a : b
    );
    return best.name.length > 12 ? '${best.name.substring(0, 12)}...' : best.name;
  }

  double _calculateVolatility(PortfolioSummary? portfolio) {
    if (portfolio == null || portfolio.performanceData.length < 2) return 0.0;
    
    final returns = <double>[];
    for (int i = 1; i < portfolio.performanceData.length; i++) {
      final prev = portfolio.performanceData[i - 1].value;
      final curr = portfolio.performanceData[i].value;
      if (prev > 0) {
        returns.add((curr - prev) / prev);
      }
    }
    
    if (returns.isEmpty) return 0.0;
    
    final mean = returns.reduce((a, b) => a + b) / returns.length;
    final variance = returns.map((r) => (r - mean) * (r - mean)).reduce((a, b) => a + b) / returns.length;
    final stdDev = variance > 0 ? (variance * 100) : 0.0;
    
    return stdDev;
  }

  String _formatCompactCurrency(double amount) {
    final formatter = NumberFormat.compactCurrency(
      decimalDigits: 1,
      symbol: '',
    );
    return formatter.format(amount);
  }

  void _openRiskProfiling() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => RiskProfilingScreen(),
      ),
    );
  }

  Future<void> _openPortfolioBuilder() async {
    final riskProfile = await _onboardingService.getCurrentRiskProfile();
    if (!mounted) return;
    if (riskProfile != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PortfolioBuilderScreen(riskProfile: riskProfile),
        ),
      );
    }
  }

  void _navigateToPortfolioTab() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const MainNavigation(initialIndex: 1),
      ),
    );
  }

  void _navigateToDiscover() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AssetDiscoveryScreen(),
      ),
    );
  }
}

class _HeroActionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _HeroActionChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStatTile extends StatelessWidget {
  final String title;
  final String value;
  final String? helper;
  final Color? valueColor;
  final Color? helperColor;

  const _HeroStatTile({
    required this.title,
    required this.value,
    this.helper,
    this.valueColor,
    this.helperColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.85)),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTypography.titleLarge.copyWith(
            color: valueColor ?? Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 4),
          Text(
            helper!,
            style: AppTypography.bodySmall.copyWith(
              color: helperColor ?? Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ],
    );
  }
}

class _DashboardChip extends StatelessWidget {
  final String text;

  const _DashboardChip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Text(
        text,
        style: AppTypography.bodySmall.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _KpiItem {
  final String label;
  final String value;
  final String? helper;
  final Color? trendColor;

  const _KpiItem({
    required this.label,
    required this.value,
    this.helper,
    this.trendColor,
  });
}

class _DailyDelta {
  final double value;
  final double percent;

  const _DailyDelta({
    required this.value,
    required this.percent,
  });
}

class _TaxMetric extends StatelessWidget {
  final String label;
  final String value;
  final String? helper;
  final Color? valueColor;

  const _TaxMetric({
    required this.label,
    required this.value,
    this.helper,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color:
                isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTypography.titleMedium.copyWith(
            color:
                valueColor ?? (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
            fontWeight: FontWeight.w700,
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 2),
          Text(
            helper!,
            style: AppTypography.bodySmall.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _MarketLabTab {
  final String id;
  final String label;
  final List<String> tickers;

  const _MarketLabTab({
    required this.id,
    required this.label,
    required this.tickers,
  });
}

class _SectorTrend {
  final String name;
  final String change;
  final bool isPositive;

  _SectorTrend(this.name, this.change, this.isPositive);
}

class _PremiumMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String helper;
  final IconData icon;
  final List<Color> gradient;
  final Color? valueColor;
  final bool isDark;

  const _PremiumMetricCard({
    required this.label,
    required this.value,
    required this.helper,
    required this.icon,
    required this.gradient,
    this.valueColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return EnhancedCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      elevated: true,
      gradient: LinearGradient(
        colors: [
          gradient[0].withValues(alpha: 0.1),
          gradient[1].withValues(alpha: 0.05),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: gradient[0].withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                    fontSize: 10,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: AppTypography.titleLarge.copyWith(
                      color: valueColor ??
                          (isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary),
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      letterSpacing: -0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  helper,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                    fontSize: 9,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketAssetCard extends StatelessWidget {
  final StockQuote quote;
  final bool isDark;
  final bool dense;

  const _MarketAssetCard({
    required this.quote,
    required this.isDark,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = quote.change >= 0;
    final formatter = NumberFormat('#,##0.00');
    return SizedBox(
      width: dense ? double.infinity : 220,
      child: EnhancedCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        elevated: true,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => AssetDetailsScreen(symbol: quote.symbol),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IllustrationContainer(
                  size: 40,
                  color: isDark ? AppColors.gold : AppColors.charcoal,
                  child: Text(
                    quote.symbol.substring(0, quote.symbol.length > 3 ? 3 : quote.symbol.length),
                    style: AppTypography.labelMedium.copyWith(
                      color: isDark ? AppColors.gold : AppColors.charcoal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        quote.name,
                        maxLines: null,
                        overflow: TextOverflow.visible,
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        quote.symbol,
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
            const SizedBox(height: AppSpacing.sm),
            Text(
              '₦${formatter.format(quote.currentPrice)}',
              style: AppTypography.titleMedium.copyWith(
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            StatusBadge(
              label: '${isPositive ? '+' : ''}${quote.changePercent.toStringAsFixed(2)}%',
              priority: isPositive ? BadgePriority.success : BadgePriority.high,
              size: BadgeSize.small,
              icon: isPositive ? Icons.trending_up : Icons.trending_down,
            ),
            const Spacer(),
            TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) =>
                        AssetDetailsScreen(symbol: quote.symbol),
                  ),
                );
              },
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 0),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    dense ? 'View in Discover' : 'Details',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.gold : AppColors.charcoal,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward,
                    size: 14,
                    color: isDark ? AppColors.gold : AppColors.charcoal,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

