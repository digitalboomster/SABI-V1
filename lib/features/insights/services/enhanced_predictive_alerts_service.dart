import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../portfolio/models/portfolio_holding.dart' as holdings;
import '../../portfolio/models/portfolio_allocation.dart';
import '../../portfolio/services/portfolio_service.dart';
import '../../portfolio/services/auto_rebalancing_service.dart';
import '../../goals/models/goal.dart';
import '../../goals/repositories/goals_repository.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/services/market_data_service.dart';
import '../../../core/providers/portfolio_provider.dart';
import '../../portfolio/repositories/firestore_portfolio_repository.dart';
import '../models/predictive_alert.dart' show PredictiveAlert, AlertType, AlertPriority, DriftProjection, GoalShortfallPrediction, ShortfallSeverity, VolatilityRegime;

/// Enhanced Predictive Alerts Service
/// Provides 7-day ahead forecasts for portfolio drift, goal shortfalls, and market changes
class EnhancedPredictiveAlertsService {
  final PortfolioService _portfolioService = PortfolioService();
  final AutoRebalancingService _rebalancingService = AutoRebalancingService();
  final IGoalsRepository _goalsRepository = ServiceLocator().goalsRepository;
  final MarketDataService _marketData = ServiceLocator().marketDataService;

  /// Get all predictive alerts (7-day forecast)
  Future<List<PredictiveAlert>> getPredictiveAlerts() async {
    final alerts = <PredictiveAlert>[];

    try {
      // 1. Portfolio drift prediction
      final driftAlerts = await _predictPortfolioDrift();
      alerts.addAll(driftAlerts);

      // 2. Goal shortfall prediction
      final shortfallAlerts = await _predictGoalShortfalls();
      alerts.addAll(shortfallAlerts);

      // 3. Market regime change detection
      final regimeAlerts = await _detectMarketRegimeChanges();
      alerts.addAll(regimeAlerts);

      // 4. Tax optimization opportunities
      final taxAlerts = await _predictTaxOpportunities();
      alerts.addAll(taxAlerts);
    } catch (e) {
      debugPrint('Error generating predictive alerts: $e');
    }

    // Sort by priority and predicted date
    alerts.sort((a, b) {
      final priorityCompare = b.priority.index.compareTo(a.priority.index);
      if (priorityCompare != 0) return priorityCompare;
      return a.predictedDate.compareTo(b.predictedDate);
    });

    return alerts;
  }

  /// Predict portfolio drift 7 days ahead
  Future<List<PredictiveAlert>> _predictPortfolioDrift() async {
    final alerts = <PredictiveAlert>[];

    try {
      // Get portfolio from repository via ServiceLocator
      final portfolioRepo = ServiceLocator().portfolioRepository;
      holdings.PortfolioSummary? portfolio;
      
      if (portfolioRepo is FirestorePortfolioRepository) {
        portfolio = await portfolioRepo.getCurrentPortfolioAsync();
      } else {
        portfolio = portfolioRepo.getCurrentPortfolio();
      }
      
      if (portfolio == null) return alerts;

      // Get target portfolio (would come from risk profile)
      // For now, using a mock target
      final targetPortfolio = PortfolioRecommendation(
        riskCategory: 'Moderate',
        allocations: [
          PortfolioAllocation(
            assetClass: 'Equity',
            percentage: 60.0,
            description: 'Equity allocation',
            icon: '📈',
          ),
          PortfolioAllocation(
            assetClass: 'Bonds',
            percentage: 30.0,
            description: 'Bond allocation',
            icon: '📊',
          ),
          PortfolioAllocation(
            assetClass: 'Money Market',
            percentage: 10.0,
            description: 'Money Market allocation',
            icon: '💰',
          ),
        ],
        rationale: 'Moderate risk portfolio with balanced allocation',
        expectedReturn: 12.0,
        expectedVolatility: 15.0,
      );

      // Calculate current drift
      final totalValue = portfolio.totalValue;
      final currentAllocations = _calculateCurrentAllocations(
        portfolio.holdings,
        totalValue,
      );

      // Project drift 7 days ahead based on historical performance
      final projectedDrift = await _projectDrift7Days(
        currentAllocations: currentAllocations,
        targetAllocations: targetPortfolio.allocations,
        portfolio: portfolio,
      );

      // Check if drift will exceed threshold in 7 days
      if (projectedDrift.maxDrift > 0.05) {
        // Will exceed 5% threshold
        alerts.add(PredictiveAlert(
          id: 'drift_${DateTime.now().millisecondsSinceEpoch}',
          type: AlertType.portfolioDrift,
          title: 'Portfolio Drift Warning',
          message:
              'Your portfolio is projected to drift ${(projectedDrift.maxDrift * 100).toStringAsFixed(1)}% '
              'from target allocation within 7 days. '
              '${projectedDrift.driftingAsset} is expected to be ${projectedDrift.driftDirection}.',
          priority: projectedDrift.maxDrift > 0.08
              ? AlertPriority.high
              : AlertPriority.medium,
          predictedDate: DateTime.now().add(const Duration(days: 7)),
          recommendedActions: [
            'Consider rebalancing before drift exceeds 5% threshold',
            'Review asset allocation to maintain target risk profile',
            'Use new contributions to rebalance (tax-free)',
          ],
          confidence: projectedDrift.confidence,
        ));
      } else if (projectedDrift.maxDrift > 0.035) {
        // Approaching threshold (3.5-5%)
        alerts.add(PredictiveAlert(
          id: 'drift_warning_${DateTime.now().millisecondsSinceEpoch}',
          type: AlertType.portfolioDrift,
          title: 'Portfolio Drift Approaching',
          message:
              'Portfolio drift is approaching threshold. '
              'Current drift: ${(projectedDrift.maxDrift * 100).toStringAsFixed(1)}%. '
              'Expected to reach ${(projectedDrift.maxDrift * 100).toStringAsFixed(1)}% in 7 days.',
          priority: AlertPriority.medium,
          predictedDate: DateTime.now().add(const Duration(days: 7)),
          recommendedActions: [
            'Monitor portfolio allocation closely',
            'Prepare for potential rebalancing',
          ],
          confidence: projectedDrift.confidence,
        ));
      }
    } catch (e) {
      debugPrint('Error predicting portfolio drift: $e');
    }

    return alerts;
  }

  /// Predict goal shortfalls 7 days ahead
  Future<List<PredictiveAlert>> _predictGoalShortfalls() async {
    final alerts = <PredictiveAlert>[];

    try {
      final goals = await _goalsRepository.getGoals();
      final activeGoals = goals.where((g) => !g.isCompleted).toList();

      for (final goal in activeGoals) {
        final shortfallPrediction = await _predictGoalShortfall(goal);

        if (shortfallPrediction != null) {
          alerts.add(PredictiveAlert(
            id: 'goal_shortfall_${goal.id}',
            type: AlertType.goalShortfall,
            title: 'Goal Shortfall Predicted',
            message:
                '${goal.title} is projected to fall short by ₦${shortfallPrediction.predictedShortfall.toStringAsFixed(0)} '
                'in 7 days if current contribution rate continues.',
            priority: shortfallPrediction.severity == ShortfallSeverity.high
                ? AlertPriority.high
                : AlertPriority.medium,
            predictedDate: DateTime.now().add(const Duration(days: 7)),
            recommendedActions: shortfallPrediction.catchUpPlan,
            confidence: shortfallPrediction.confidence,
            metadata: {
              'goalId': goal.id,
              'goalName': goal.title,
              'currentProgress': goal.progress.toString(),
              'targetAmount': goal.targetAmount.toString(),
              'currentAmount': goal.currentAmount.toString(),
            },
          ));
        }
      }
    } catch (e) {
      debugPrint('Error predicting goal shortfalls: $e');
    }

    return alerts;
  }

  /// Predict individual goal shortfall
  Future<GoalShortfallPrediction?> _predictGoalShortfall(Goal goal) async {
    final now = DateTime.now();
    final daysRemaining = goal.targetDate.difference(now).inDays;

    if (daysRemaining < 7) {
      // Already past 7-day window, check immediate shortfall
      final shortfall = goal.targetAmount - goal.currentAmount;
      if (shortfall > 0) {
        return GoalShortfallPrediction(
          predictedShortfall: shortfall,
          daysUntilDeadline: daysRemaining,
          severity: shortfall > goal.targetAmount * 0.2
              ? ShortfallSeverity.high
              : ShortfallSeverity.medium,
          catchUpPlan: [
            'Increase monthly contribution by ₦${(shortfall / daysRemaining * 30).toStringAsFixed(0)}',
            'Consider one-time contribution of ₦${shortfall.toStringAsFixed(0)}',
            'Extend goal deadline if possible',
          ],
          confidence: 0.95, // High confidence for immediate shortfall
        );
      }
      return null;
    }

    // Project 7 days ahead
    final amountNeeded = goal.targetAmount - goal.currentAmount;
    final dailyRateNeeded = amountNeeded / daysRemaining;

    // Calculate current contribution rate
    final daysElapsed = now.difference(goal.createdAt).inDays;
    final currentDailyRate = daysElapsed > 0
        ? goal.currentAmount / daysElapsed
        : 0.0;

    // Project 7 days ahead
    final projectedAmountIn7Days = goal.currentAmount + (currentDailyRate * 7);
    final projectedShortfall = goal.targetAmount - projectedAmountIn7Days;

    if (projectedShortfall > 0 && currentDailyRate < dailyRateNeeded * 0.9) {
      // Likely to fall short
      return GoalShortfallPrediction(
        predictedShortfall: projectedShortfall,
        daysUntilDeadline: daysRemaining - 7,
        severity: projectedShortfall > goal.targetAmount * 0.2
            ? ShortfallSeverity.high
            : ShortfallSeverity.medium,
        catchUpPlan: [
          'Increase monthly contribution by ₦${((dailyRateNeeded - currentDailyRate) * 30).toStringAsFixed(0)}',
          'Consider one-time catch-up contribution',
          'Review goal timeline and adjust if needed',
        ],
        confidence: 0.75, // Moderate confidence for 7-day projection
      );
    }

    return null;
  }

  /// Detect market regime changes
  Future<List<PredictiveAlert>> _detectMarketRegimeChanges() async {
    final alerts = <PredictiveAlert>[];

    try {
      // Get market data for analysis
      // In production, would use historical data and ML models
      // For now, using simplified detection

      // Check volatility regime
      final volatilityRegime = await _detectVolatilityRegime();
      if (volatilityRegime != null) {
        alerts.add(PredictiveAlert(
          id: 'market_regime_${DateTime.now().millisecondsSinceEpoch}',
          type: AlertType.marketRegimeChange,
          title: 'Market Regime Change Detected',
          message: volatilityRegime.message,
          priority: volatilityRegime.severity == 'high'
              ? AlertPriority.high
              : AlertPriority.medium,
          predictedDate: DateTime.now().add(const Duration(days: 7)),
          recommendedActions: volatilityRegime.actions,
          confidence: 0.70,
        ));
      }
    } catch (e) {
      debugPrint('Error detecting market regime: $e');
    }

    return alerts;
  }

  /// Predict tax optimization opportunities
  Future<List<PredictiveAlert>> _predictTaxOpportunities() async {
    final alerts = <PredictiveAlert>[];

    try {
      // Get portfolio from repository
      final portfolioRepo = ServiceLocator().portfolioRepository;
      holdings.PortfolioSummary? portfolio;
      
      if (portfolioRepo is FirestorePortfolioRepository) {
        portfolio = await portfolioRepo.getCurrentPortfolioAsync();
      } else {
        portfolio = portfolioRepo.getCurrentPortfolio();
      }
      
      if (portfolio == null) return alerts;

      // Check for year-end tax planning (if within 30 days of year-end)
      final now = DateTime.now();
      final yearEnd = DateTime(now.year, 12, 31);
      final daysToYearEnd = yearEnd.difference(now).inDays;

      if (daysToYearEnd <= 30 && daysToYearEnd > 0) {
        // Check for tax-loss harvesting opportunities
        final lossHoldings = portfolio.holdings
            .where((h) => h.gainLoss < 0 && h.gainLoss.abs() > 10000)
            .toList();

        if (lossHoldings.isNotEmpty) {
          final totalLosses = lossHoldings.fold<double>(
            0.0,
            (sum, h) => sum + h.gainLoss.abs(),
          );

          alerts.add(PredictiveAlert(
            id: 'tax_harvesting_${DateTime.now().millisecondsSinceEpoch}',
            type: AlertType.taxOptimization,
            title: 'Tax-Loss Harvesting Opportunity',
            message:
                'You have ${lossHoldings.length} positions with unrealized losses totaling '
                '₦${totalLosses.toStringAsFixed(0)}. Consider harvesting these losses before year-end '
                'to offset capital gains and reduce tax liability.',
            priority: AlertPriority.medium,
            predictedDate: yearEnd,
            recommendedActions: [
              'Review positions with losses',
              'Consider selling losing positions to realize losses',
              'Reinvest in similar but not identical assets',
              'Consult tax advisor for specific guidance',
            ],
            confidence: 0.85,
          ));
        }
      }
    } catch (e) {
      debugPrint('Error predicting tax opportunities: $e');
    }

    return alerts;
  }

  /// Project drift 7 days ahead
  Future<DriftProjection> _projectDrift7Days({
    required Map<String, double> currentAllocations,
    required List<PortfolioAllocation> targetAllocations,
    required holdings.PortfolioSummary portfolio,
  }) async {
    // Simplified projection based on historical performance
    // In production, would use time-series forecasting or ML models

    double maxDrift = 0.0;
    String? driftingAsset;
    String? driftDirection;

    for (final target in targetAllocations) {
      final current = currentAllocations[target.assetClass] ?? 0.0;
      final targetPercent = target.percentage;
      final currentDrift = (current - targetPercent).abs() / 100;

      // Project forward (simplified: assume 1% drift per week for volatile assets)
      final projectedDrift = currentDrift + (0.01 * (target.assetClass == 'Equity' ? 1.5 : 0.5));

      if (projectedDrift > maxDrift) {
        maxDrift = projectedDrift;
        driftingAsset = target.assetClass;
        driftDirection = current > targetPercent ? 'overweight' : 'underweight';
      }
    }

    return DriftProjection(
      maxDrift: maxDrift,
      driftingAsset: driftingAsset,
      driftDirection: driftDirection,
      confidence: 0.70, // Moderate confidence for 7-day projection
    );
  }

  /// Calculate current allocations
  Map<String, double> _calculateCurrentAllocations(
    List<holdings.PortfolioHolding> holdings,
    double totalValue,
  ) {
    final allocations = <String, double>{};
    for (final holding in holdings) {
      final assetClass = _getAssetClass(holding.type);
      allocations[assetClass] = (allocations[assetClass] ?? 0.0) +
          (holding.totalValue / totalValue);
    }
    return allocations;
  }

  /// Get asset class from holding type
  String _getAssetClass(String type) {
    if (type.toLowerCase().contains('stock') ||
        type.toLowerCase().contains('equity') ||
        type.toLowerCase().contains('etf')) {
      return 'equity';
    } else if (type.toLowerCase().contains('bond') ||
        type.toLowerCase().contains('fixed')) {
      return 'bonds';
    } else if (type.toLowerCase().contains('money market') ||
        type.toLowerCase().contains('mm')) {
      return 'mm';
    }
    return 'other';
  }

  /// Detect volatility regime
  Future<VolatilityRegime?> _detectVolatilityRegime() async {
    // Simplified detection - in production would use historical volatility data
    // For now, returning null (would be implemented with market data)
    return null;
  }
}

// Models are now in ../models/predictive_alert.dart
