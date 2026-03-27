import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/insights_provider.dart';
import '../../../core/models/load_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/color_coordination.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/enhanced_card.dart';
import '../../../widgets/status_badge.dart' show StatusBadge, BadgePriority, BadgeSize;
import '../../../widgets/illustration_container.dart';
import '../../../widgets/skeleton_loader.dart';
import '../../../widgets/gradient_app_bar.dart';
import '../../../widgets/performance_chart.dart';
import '../../behavioral_intervention/models/intervention.dart';
import '../../behavioral_intervention/screens/intervention_screen.dart';
import '../../xai/screens/xai_dashboard_screen.dart';
import '../../stress_testing/screens/stress_test_screen.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../../risk_profiling/screens/risk_profiling_chat_screen.dart';
import '../../portfolio/services/portfolio_service.dart';
import '../models/predictive_alert.dart' show PredictiveAlert, AlertType, AlertPriority;
import '../../tax_optimization/screens/tax_optimization_dashboard.dart';
import '../../learn/screens/learn_screen.dart';
import '../../portfolio/screens/analytics_dashboard_screen.dart';
import '../../portfolio/services/advanced_analytics_service.dart' show AdvancedAnalyticsService, PortfolioAnalytics;
import '../../portfolio/models/portfolio_holding.dart' show PortfolioSummary;
import '../../../core/providers/portfolio_provider.dart';
import 'predictive_insights_screen.dart';
import 'news_relevance_screen.dart';
import 'package:intl/intl.dart';
import '../../../core/di/service_locator.dart';
import '../../portfolio/screens/portfolio_builder_screen.dart';
import '../../risk_profiling/models/risk_question.dart';

/// Insights Screen - AI insights, behavioral interventions, explainable AI
/// From specs: AI Insights & Alerts, XAI Dashboard access, Stress Testing
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> with WidgetsBindingObserver {
  final AdvancedAnalyticsService _analyticsService = ServiceLocator().advancedAnalyticsService;
  PortfolioAnalytics? _analytics;
  bool _isLoadingAnalytics = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Load insights from provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<InsightsProvider>();
      provider.loadAlerts();
      provider.loadPredictiveAlerts();
      _loadAnalytics();
    });
  }

  Future<void> _loadAnalytics() async {
    setState(() => _isLoadingAnalytics = true);
    try {
      final portfolioProvider = context.read<PortfolioProvider>();
      final portfolio = portfolioProvider.currentPortfolio;
      
      if (portfolio != null) {
        final performanceHistory = portfolioProvider.getPerformanceForTimeframe('ALL') ?? [];
        final analytics = _analyticsService.calculateAnalytics(
          portfolio: portfolio,
          performanceHistory: performanceHistory.isEmpty ? portfolio.performanceData : performanceHistory,
          benchmarkReturn: 12.0,
          benchmarkVolatility: 15.0,
        );
        if (mounted) {
          setState(() {
            _analytics = analytics;
            _isLoadingAnalytics = false;
          });
        }
      } else {
        setState(() => _isLoadingAnalytics = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingAnalytics = false);
      }
    }
  }

  Widget _buildAnalyticsHeroCard(bool isDark) {
    final portfolioProvider = context.read<PortfolioProvider>();
    final portfolio = portfolioProvider.currentPortfolio;
    
    // Show loading state
    if (_isLoadingAnalytics) {
      return Container(
        height: 280,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(32),
        ),
        child: const Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    
    // Show placeholder if no data
    if (_analytics == null || portfolio == null) {
      return _buildPlaceholderHeroCard(isDark);
    }

    // Main hero card with gradient
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const AnalyticsDashboardScreen(),
          ),
        );
      },
      child: Container(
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
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Portfolio Analytics',
                    style: AppTypography.titleLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward,
                    color: Colors.white.withValues(alpha: 0.8),
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              
              // Main metric - Sharpe Ratio (most important)
              Text(
                'Risk-Adjusted Return',
                style: AppTypography.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _analytics!.sharpeRatio.toStringAsFixed(2),
                style: AppTypography.displayMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _analytics!.sharpeRatio > 1.0 
                    ? 'Excellent · Above benchmark'
                    : _analytics!.sharpeRatio > 0.5 
                        ? 'Good · Solid performance'
                        : 'Fair · Room for improvement',
                style: AppTypography.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              
              // Sub-cards row
              Row(
                children: [
                  Expanded(
                    child: _buildHeroStatTile(
                      title: 'Alpha',
                      value: _analytics!.alpha != null 
                          ? '${_analytics!.alpha! > 0 ? '+' : ''}${_analytics!.alpha!.toStringAsFixed(1)}%'
                          : 'N/A',
                      helper: _analytics!.alpha != null 
                          ? (_analytics!.alpha! > 0 ? 'Outperforming' : 'Underperforming')
                          : 'No benchmark',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _buildHeroStatTile(
                      title: 'Beta',
                      value: _analytics!.beta?.toStringAsFixed(2) ?? 'N/A',
                      helper: _analytics!.beta != null 
                          ? (_analytics!.beta! > 1.0 ? 'High volatility' : 'Low volatility')
                          : 'No benchmark',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              
              // Second row of sub-cards
              Row(
                children: [
                  Expanded(
                    child: _buildHeroStatTile(
                      title: 'Annual Return',
                      value: '${_analytics!.annualizedReturn.toStringAsFixed(1)}%',
                      helper: 'Portfolio performance',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _buildHeroStatTile(
                      title: 'Max Drawdown',
                      value: '${_analytics!.maxDrawdown.toStringAsFixed(1)}%',
                      helper: 'Largest decline',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroStatTile({
    required String title,
    required String value,
    required String helper,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.bodySmall.copyWith(
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTypography.titleLarge.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          helper,
          style: AppTypography.bodySmall.copyWith(
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceholderHeroCard(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Portfolio Analytics',
              style: AppTypography.titleLarge.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Create a portfolio to see analytics',
              style: AppTypography.bodyMedium.copyWith(
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: () {
                _navigateToPortfolioBuilder();
              },
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
              ),
              child: Text(
                'Build Portfolio',
                style: AppTypography.bodyMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(bool isDark, String title, String value, String subtitle, Color accentColor, IconData icon) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: AppTypography.headlineSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: AppTypography.labelMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTypography.labelSmall.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Refresh predictive alerts when app becomes visible
    if (state == AppLifecycleState.resumed) {
      context.read<InsightsProvider>().refreshPredictiveAlerts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // Get alerts from provider
    final insightsProvider = context.watch<InsightsProvider>();
    final alerts = insightsProvider.currentAlerts;
    final alertsState = insightsProvider.alertsState;
    final predictiveAlerts = insightsProvider.currentPredictiveAlerts;
    final predictiveAlertsState = insightsProvider.predictiveAlertsState;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral50,
      appBar: GradientAppBar(
        title: 'Insights',
        icon: Icons.insights_rounded,
        automaticallyImplyLeading: false,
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

              // Massive Hero Card with Portfolio Analytics - ALWAYS SHOW
              _buildAnalyticsHeroCard(isDark),
              const SizedBox(height: AppSpacing.xxl),

              // Performance Chart Section - ALWAYS SHOW (with empty state)
              _buildPerformanceSection(isDark),
              const SizedBox(height: AppSpacing.xxl),

              // Additional Metrics Grid - ALWAYS SHOW (with empty state)
              _buildAdditionalMetricsGrid(isDark),
              const SizedBox(height: AppSpacing.xxl),

              // Comparison Section - ALWAYS SHOW (with empty state)
              _buildComparisonSection(isDark),
              const SizedBox(height: AppSpacing.xxl),

              // Predictive Alerts - Visual Grid
              if (predictiveAlertsState is LoadingState)
                const SizedBox.shrink()
              else if (predictiveAlerts.isEmpty)
                _buildEmptyAlertsSection(isDark, '7-Day Forecast', 'No alerts predicted for the next 7 days')
              else ...[
                Text(
                  '7-Day Forecast',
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
                    childAspectRatio: 1.2,
                  ),
                  itemCount: predictiveAlerts.length,
                  itemBuilder: (context, index) {
                    return _buildVisualAlertCard(predictiveAlerts[index], isDark);
                  },
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],

              // AI Insights - Visual Grid
              if (alertsState is LoadingState)
                const SizedBox.shrink()
              else if (alerts.isEmpty)
                _buildEmptyAlertsSection(isDark, 'Active Alerts', 'All clear! No active alerts')
              else ...[
                Text(
                  'Active Alerts',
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
                    childAspectRatio: 1.2,
                  ),
                  itemCount: alerts.length,
                  itemBuilder: (context, index) {
                    return _buildVisualInsightCard(alerts[index], isDark);
                  },
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],

              const SizedBox(height: AppSpacing.xxl),

              // Quick Actions Grid
              _buildQuickActionsGrid(isDark),
              const SizedBox(height: AppSpacing.xxl),

              // Explore AI Features
              Text(
                'Explore AI Features',
                style: AppTypography.titleLarge.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Explainable AI Dashboard
              EnhancedCard(
                elevated: true,
                onTap: () async {
                  // Get risk profile and portfolio for XAI Dashboard
                  // In real app, this would come from stored state
                  final mockRiskProfile = RiskProfile(
                    userId: null, // Demo mode
                    overallRiskScore: 0.4,
                    dimensionScores: {
                      RiskQuestionType.riskTolerance: 0.4,
                      RiskQuestionType.lossAversion: 0.5,
                      RiskQuestionType.timeHorizon: 0.5,
                    },
                    riskCategory: 'Moderate',
                    detectedBiases: ['Loss Aversion', 'Present Bias'],
                    personalizedRecommendation: 'Your balanced portfolio is designed for long-term growth',
                  );
                  final portfolioService = PortfolioService();
                  final portfolio = await portfolioService.generateRecommendation(mockRiskProfile);

                  // Navigate to XAI Dashboard
                  if (context.mounted) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => XAIDashboardScreen(
                          riskProfile: mockRiskProfile,
                          portfolio: portfolio,
                        ),
                      ),
                    );
                  }
                },
                child: Row(
                  children: [
                    IllustrationContainer(
                      icon: Icons.auto_awesome,
                      usePrimaryColor: true,
                      size: 48,
                      elevated: true,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Explainable AI Dashboard',
                            style: AppTypography.titleMedium.copyWith(
                              color: ColorCoordination.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Understand why your portfolio was recommended',
                            style: AppTypography.bodySmall.copyWith(
                              color: ColorCoordination.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Stress Testing
              EnhancedCard(
                elevated: true,
                onTap: () {
                  // Get risk profile for Stress Testing
                  final mockRiskProfile = RiskProfile(
                    userId: null,
                    overallRiskScore: 0.4,
                    dimensionScores: {
                      RiskQuestionType.riskTolerance: 0.4,
                      RiskQuestionType.lossAversion: 0.5,
                      RiskQuestionType.timeHorizon: 0.5,
                    },
                    riskCategory: 'Moderate',
                    detectedBiases: ['Loss Aversion', 'Present Bias'],
                    personalizedRecommendation: 'Your balanced portfolio is designed for long-term growth',
                  );
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => StressTestScreen(
                        riskProfile: mockRiskProfile,
                      ),
                    ),
                  );
                },
                child: Row(
                  children: [
                    IllustrationContainer(
                      icon: Icons.speed_outlined,
                      useSecondaryColor: true,
                      size: 48,
                      elevated: true,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Stress Testing',
                            style: AppTypography.titleMedium.copyWith(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Test your portfolio under different market scenarios',
                            style: AppTypography.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPerformanceSection(bool isDark) {
    final portfolioProvider = context.read<PortfolioProvider>();
    final portfolio = portfolioProvider.currentPortfolio;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Performance Trend',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OriginCard(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: portfolio != null && portfolio.performanceData.isNotEmpty
              ? PerformanceChart(
                  data: portfolio.performanceData,
                  currentValue: portfolio.totalValue,
                  changePercent: portfolio.totalGainLossPercent,
                  title: 'Portfolio Value',
                )
              : SizedBox(
                  height: 220,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.show_chart,
                          size: 48,
                          color: AppColors.textSecondary.withOpacity(0.5),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Create a portfolio to see performance',
                          style: AppTypography.bodyMedium.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextButton(
                          onPressed: () {
                            _navigateToPortfolioBuilder();
                          },
                          child: const Text('Build Portfolio'),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildAdditionalMetricsGrid(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Advanced Metrics',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _analytics == null
            ? _isLoadingAnalytics
                ? GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: AppSpacing.md,
                    crossAxisSpacing: AppSpacing.md,
                    childAspectRatio: 1.3,
                    children: List.generate(4, (index) => const SkeletonLoader.card()),
                  )
                : _buildEmptyMetricsState(isDark)
            : GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: AppSpacing.md,
                crossAxisSpacing: AppSpacing.md,
                childAspectRatio: 1.3,
                children: [
                  _buildStatCard(
                    isDark,
                    'Sortino Ratio',
                    _analytics!.sortinoRatio.toStringAsFixed(2),
                    _analytics!.sortinoRatio > 1.5 ? 'Excellent' : _analytics!.sortinoRatio > 1.0 ? 'Good' : 'Fair',
                    _analytics!.sortinoRatio > 1.5 ? AppColors.success : _analytics!.sortinoRatio > 1.0 ? AppColors.gold : AppColors.warning,
                    Icons.trending_down,
                  ),
                  _buildStatCard(
                    isDark,
                    'VaR (95%)',
                    '${_analytics!.var95.toStringAsFixed(1)}%',
                    'Downside risk',
                    AppColors.warning,
                    Icons.shield_outlined,
                  ),
                  _buildStatCard(
                    isDark,
                    'Win Rate',
                    '${(_analytics!.winRate * 100).toStringAsFixed(0)}%',
                    'Positive days',
                    _analytics!.winRate > 0.6 ? AppColors.success : AppColors.warning,
                    Icons.check_circle_outline,
                  ),
                  _buildStatCard(
                    isDark,
                    'Volatility',
                    '${_analytics!.annualizedVolatility.toStringAsFixed(1)}%',
                    'Annual std dev',
                    _analytics!.annualizedVolatility < 15 ? AppColors.success : AppColors.warning,
                    Icons.show_chart,
                  ),
                ],
              ),
      ],
    );
  }

  Widget _buildComparisonSection(bool isDark) {
    final portfolioProvider = context.read<PortfolioProvider>();
    final portfolio = portfolioProvider.currentPortfolio;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Portfolio vs Benchmark',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OriginCard(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: _analytics == null || portfolio == null
              ? SizedBox(
                  height: 200,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.compare_arrows,
                          size: 48,
                          color: AppColors.textSecondary.withOpacity(0.5),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Create a portfolio to see comparisons',
                          style: AppTypography.bodyMedium.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildComparisonMetric(
                          'Your Return',
                          '${_analytics!.annualizedReturn.toStringAsFixed(1)}%',
                          AppColors.success,
                          isDark,
                        ),
                        _buildComparisonMetric(
                          'Benchmark',
                          '12.0%',
                          AppColors.textSecondary,
                          isDark,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildComparisonMetric(
                          'Your Sharpe',
                          _analytics!.sharpeRatio.toStringAsFixed(2),
                          AppColors.brandPrimary,
                          isDark,
                        ),
                        _buildComparisonMetric(
                          'Benchmark Sharpe',
                          '0.80',
                          AppColors.textSecondary,
                          isDark,
                        ),
                      ],
                    ),
                    if (_analytics!.alpha != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: (_analytics!.alpha! > 0 ? AppColors.success : AppColors.error)
                              .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _analytics!.alpha! > 0 ? Icons.trending_up : Icons.trending_down,
                              color: _analytics!.alpha! > 0 ? AppColors.success : AppColors.error,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Alpha: ${_analytics!.alpha! > 0 ? '+' : ''}${_analytics!.alpha!.toStringAsFixed(2)}%',
                              style: AppTypography.titleMedium.copyWith(
                                color: _analytics!.alpha! > 0 ? AppColors.success : AppColors.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildComparisonMetric(String label, String value, Color color, bool isDark) {
    return Column(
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
          style: AppTypography.headlineSmall.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyAlertsSection(bool isDark, String title, String message) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OriginCard(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 64,
                color: AppColors.success.withOpacity(0.6),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                message,
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  Widget _buildQuickActionsGrid(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          childAspectRatio: 1.4,
          children: [
            _buildQuickActionCard(
              isDark,
              'Predictive Insights',
              Icons.trending_up,
              ColorCoordination.iconPrimary(context),
              () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PredictiveInsightsScreen()),
              ),
            ),
            _buildQuickActionCard(
              isDark,
              'Relevant News',
              Icons.newspaper,
              ColorCoordination.iconPrimary(context),
              () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NewsRelevanceScreen()),
              ),
            ),
            _buildQuickActionCard(
              isDark,
              'Tax Optimization',
              Icons.account_balance_wallet,
              ColorCoordination.iconSecondary(context),
              () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TaxOptimizationDashboard()),
              ),
            ),
            _buildQuickActionCard(
              isDark,
              'Learn',
              Icons.school,
              ColorCoordination.iconAccent(context),
              () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LearnScreen()),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionCard(
    bool isDark,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: AppTypography.bodyMedium.copyWith(
              color: ColorCoordination.textPrimary(context),
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _navigateToPortfolioBuilder() async {
    final onboardingService = ServiceLocator().onboardingService;
    final riskProfile = await onboardingService.getCurrentRiskProfile();
    if (riskProfile != null && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PortfolioBuilderScreen(riskProfile: riskProfile),
        ),
      );
    } else if (mounted) {
      // If no risk profile, navigate to risk profiling
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const RiskProfilingChatScreen(),
        ),
      );
    }
  }

  Widget _buildEmptyMetricsState(bool isDark) {
    final portfolioProvider = context.read<PortfolioProvider>();
    final portfolio = portfolioProvider.currentPortfolio;
    
    return SizedBox(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 48,
              color: AppColors.textSecondary.withOpacity(0.5),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              portfolio == null 
                  ? 'Create a portfolio to see advanced metrics'
                  : 'No analytics data available',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (portfolio == null) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () {
                  _navigateToPortfolioBuilder();
                },
                child: const Text('Create Portfolio'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPredictiveAlertCard(PredictiveAlert alert, bool isDark) {
    final dateFormatter = DateFormat('MMM dd, yyyy');
    Color priorityColor;
    String priorityText;
    
    switch (alert.priority) {
      case AlertPriority.high:
        priorityColor = AppColors.error;
        priorityText = 'HIGH';
        break;
      case AlertPriority.medium:
        priorityColor = AppColors.warning;
        priorityText = 'MEDIUM';
        break;
      case AlertPriority.low:
        priorityColor = AppColors.info;
        priorityText = 'LOW';
        break;
    }

    IconData alertIcon;
    switch (alert.type) {
      case AlertType.portfolioDrift:
        alertIcon = Icons.trending_up;
        break;
      case AlertType.goalShortfall:
        alertIcon = Icons.flag_outlined;
        break;
      case AlertType.marketRegimeChange:
        alertIcon = Icons.show_chart;
        break;
      case AlertType.taxOptimization:
        alertIcon = Icons.account_balance;
        break;
    }

    return EnhancedCard(
      elevated: true,
      onTap: () {
        // Show alert details dialog
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: isDark ? AppColors.darkSurface : AppColors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                IllustrationContainer(
                  icon: alertIcon,
                  color: priorityColor,
                  size: 40,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    alert.title,
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alert.message,
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      StatusBadge(
                        label: priorityText,
                        priority: alert.priority == AlertPriority.high
                            ? BadgePriority.high
                            : alert.priority == AlertPriority.medium
                                ? BadgePriority.medium
                                : BadgePriority.low,
                        size: BadgeSize.medium,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '${dateFormatter.format(alert.predictedDate)}',
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Confidence: ${(alert.confidence * 100).toStringAsFixed(0)}%',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  if (alert.recommendedActions.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Recommended Actions:',
                      style: AppTypography.titleSmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ...alert.recommendedActions.map((action) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.check_circle_outline,
                                size: 16,
                                color: priorityColor,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  action,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Close',
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark ? AppColors.gold : AppColors.charcoal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
      child: Row(
        children: [
          IllustrationContainer(
            icon: alertIcon,
            color: priorityColor,
            size: 44,
            elevated: true,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        alert.title,
                        style: AppTypography.titleSmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    StatusBadge(
                      label: priorityText,
                      priority: alert.priority == AlertPriority.high
                          ? BadgePriority.high
                          : alert.priority == AlertPriority.medium
                              ? BadgePriority.medium
                              : BadgePriority.low,
                      size: BadgeSize.small,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  alert.message,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Predicted: ${dateFormatter.format(alert.predictedDate)}',
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios,
            size: 16,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildVisualAlertCard(PredictiveAlert alert, bool isDark) {
    final priorityColor = alert.priority == AlertPriority.high
        ? AppColors.error
        : alert.priority == AlertPriority.medium
            ? AppColors.warning
            : AppColors.info;
    
    final alertIcon = alert.type == AlertType.portfolioDrift
        ? Icons.trending_up
        : alert.type == AlertType.goalShortfall
            ? Icons.flag_outlined
            : alert.type == AlertType.marketRegimeChange
                ? Icons.show_chart
                : Icons.account_balance;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: isDark ? AppColors.darkSurface : AppColors.white,
            title: Text(alert.title),
            content: Text(alert.message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: priorityColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(alertIcon, color: priorityColor, size: 20),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: priorityColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  alert.priority.name.substring(0, 1).toUpperCase(),
                  style: AppTypography.labelSmall.copyWith(
                    color: priorityColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            alert.title.split(' ').take(3).join(' '), // First 3 words only
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${(alert.confidence * 100).toStringAsFixed(0)}%',
            style: AppTypography.labelMedium.copyWith(
              color: priorityColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkBorder : AppColors.neutral200,
              borderRadius: BorderRadius.circular(2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: alert.confidence,
              child: Container(
                decoration: BoxDecoration(
                  color: priorityColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisualInsightCard(Intervention alert, bool isDark) {
    final priorityColor = AppColors.gold;
    
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => InterventionScreen(intervention: alert),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: priorityColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.psychology, color: AppColors.gold, size: 20),
          ),
          const Spacer(),
          Text(
            alert.title.split(' ').take(2).join(' '), // First 2 words only
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkBorder : AppColors.neutral200,
              borderRadius: BorderRadius.circular(2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: 0.7, // Fixed progress
              child: Container(
                decoration: BoxDecoration(
                  color: priorityColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

}

