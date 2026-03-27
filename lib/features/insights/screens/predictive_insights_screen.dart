import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import 'package:provider/provider.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';
import '../../portfolio/models/portfolio_holding.dart' show PortfolioSummary;
import '../../../core/providers/portfolio_provider.dart';
import '../../goals/services/goal_portfolio_linker.dart';

/// Predictive Insights Screen
/// Displays AI-generated forward-looking market and goal forecasts
class PredictiveInsightsScreen extends StatefulWidget {
  const PredictiveInsightsScreen({super.key});

  @override
  State<PredictiveInsightsScreen> createState() => _PredictiveInsightsScreenState();
}

class _PredictiveInsightsScreenState extends State<PredictiveInsightsScreen> {
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;
  final GoalPortfolioLinker _goalLinker = GoalPortfolioLinker();
  
  List<InsightCard> _insights = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInsights();
  }

  Future<void> _loadInsights() async {
    setState(() => _isLoading = true);
    try {
      // Get portfolio context from provider
      final portfolioProvider = Provider.of<PortfolioProvider>(context, listen: false);
      final portfolio = portfolioProvider.currentPortfolio;
      
      // Get goal progress
      final goalProgress = await _goalLinker.getGoalProgressSummary(portfolio: portfolio);
      
      // Generate predictive insights
      final insights = await _generateInsights(portfolio, goalProgress);
      
      setState(() {
        _insights = insights;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<List<InsightCard>> _generateInsights(
    PortfolioSummary? portfolio,
    GoalProgressSummary goalProgress,
  ) async {
    final insights = <InsightCard>[];

    try {
      // Market prediction insight
      if (portfolio != null) {
        final marketInsight = await _aiService.generatePredictiveInsights(
          context: 'Portfolio market outlook analysis',
          historicalData: {
            'totalValue': portfolio.totalValue,
            'holdings': portfolio.holdings.length,
          },
          currentMetrics: {
            'allocation': portfolio.holdings.map((h) => {
              'symbol': h.symbol,
              'value': h.totalValue,
            }).toList(),
          },
        );

        insights.add(InsightCard(
          title: 'Market Outlook',
          content: marketInsight,
          type: InsightType.market,
          priority: InsightPriority.medium,
        ));
      }

      // Goal achievement forecast
      if (goalProgress.totalGoals > 0) {
        final goalInsight = await _aiService.generatePredictiveInsights(
          context: 'Goal achievement forecast',
          historicalData: {
            'totalGoals': goalProgress.totalGoals,
            'onTrackGoals': goalProgress.onTrackGoals,
          },
          currentMetrics: {
            'overallProgress': goalProgress.overallProgress,
            'totalTarget': goalProgress.totalTarget,
            'totalCurrent': goalProgress.totalCurrent,
          },
        );

        insights.add(InsightCard(
          title: 'Goal Forecast',
          content: goalInsight,
          type: InsightType.goal,
          priority: goalProgress.overallProgress < 0.5
              ? InsightPriority.high
              : InsightPriority.medium,
        ));
      }

      // Risk warning (if applicable)
      if (portfolio != null && portfolio.totalValue > 0) {
        final riskInsight = await _aiService.generatePredictiveInsights(
          context: 'Portfolio risk assessment',
          historicalData: {
            'portfolioValue': portfolio.totalValue,
          },
          currentMetrics: {
            'risk': 'volatility_ahead',
          },
        );

        insights.add(InsightCard(
          title: 'Risk Alert',
          content: riskInsight,
          type: InsightType.risk,
          priority: InsightPriority.high,
        ));
      }
    } catch (e) {
      // Fallback insights
      insights.add(InsightCard(
        title: 'Market Analysis',
        content: 'Continue monitoring your portfolio and stay diversified.',
        type: InsightType.market,
        priority: InsightPriority.low,
      ));
    }

    return insights;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Predictive Insights',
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
                onRefresh: _loadInsights,
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenPadding,
                  ),
                  children: [
                    const SizedBox(height: AppSpacing.lg),
                    // Visual Insights Grid
                    if (_insights.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xxl),
                          child: Column(
                            children: [
                              Icon(
                                Icons.insights_outlined,
                                size: 64,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                'No insights available',
                                style: AppTypography.titleMedium.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: AppSpacing.md,
                          crossAxisSpacing: AppSpacing.md,
                          childAspectRatio: 1.1,
                        ),
                        itemCount: _insights.length,
                        itemBuilder: (context, index) {
                          return _buildVisualInsightCard(_insights[index], isDark);
                        },
                      ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildVisualInsightCard(InsightCard insight, bool isDark) {
    final priorityColor = insight.priority == InsightPriority.high
        ? AppColors.error
        : insight.priority == InsightPriority.medium
            ? AppColors.warning
            : AppColors.success;

    final typeIcon = insight.type == InsightType.market
        ? Icons.trending_up
        : insight.type == InsightType.goal
            ? Icons.flag
            : Icons.warning;

    // Extract key metrics from content (simplified - in production would parse better)
    final hasPositive = insight.content.toLowerCase().contains('positive') || 
                       insight.content.toLowerCase().contains('increase') ||
                       insight.content.toLowerCase().contains('growth');
    final trend = hasPositive ? '+' : '-';
    final trendValue = insight.content.contains('%') 
        ? insight.content.split('%').first.split(' ').last 
        : 'N/A';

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
                  color: priorityColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  typeIcon,
                  color: priorityColor,
                  size: 20,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: priorityColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  insight.priority.name.substring(0, 1).toUpperCase(),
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
            insight.title,
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Text(
                trend,
                style: AppTypography.headlineSmall.copyWith(
                  color: priorityColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (trendValue != 'N/A')
                Text(
                  trendValue,
                  style: AppTypography.titleMedium.copyWith(
                    color: priorityColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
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
              widthFactor: insight.priority == InsightPriority.high ? 0.9 
                  : insight.priority == InsightPriority.medium ? 0.6 
                  : 0.3,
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

class InsightCard {
  final String title;
  final String content;
  final InsightType type;
  final InsightPriority priority;

  InsightCard({
    required this.title,
    required this.content,
    required this.type,
    required this.priority,
  });
}

enum InsightType {
  market,
  goal,
  risk,
}

enum InsightPriority {
  low,
  medium,
  high,
}
