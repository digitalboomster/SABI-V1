import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../portfolio/models/portfolio_holding.dart' show PortfolioSummary;
import '../../portfolio/models/portfolio_allocation.dart';
import '../services/health_score_service.dart';
import '../models/health_score.dart';
import '../../goals/services/goal_portfolio_linker.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../../../core/providers/portfolio_provider.dart';
import '../../../core/di/service_locator.dart';

/// Portfolio Monitor Service
/// Background monitoring for drift detection, goal shortfalls, and health score degradation
class PortfolioMonitorService {
  final HealthScoreService _healthScoreService = HealthScoreService();
  final GoalPortfolioLinker _goalLinker = GoalPortfolioLinker();
  Timer? _monitoringTimer;
  StreamController<MonitoringEvent>? _eventController;

  /// Start continuous monitoring (checks every 6 hours)
  void startMonitoring() {
    if (_monitoringTimer != null) return;

    _eventController = StreamController<MonitoringEvent>.broadcast();

    // Check immediately
    _performCheck();

    // Then check every 6 hours
    _monitoringTimer = Timer.periodic(
      const Duration(hours: 6),
      (_) => _performCheck(),
    );
  }

  /// Stop monitoring
  void stopMonitoring() {
    _monitoringTimer?.cancel();
    _monitoringTimer = null;
    _eventController?.close();
    _eventController = null;
  }

  /// Stream of monitoring events
  Stream<MonitoringEvent> get events => _eventController?.stream ?? const Stream.empty();

  /// Perform monitoring check
  Future<void> _performCheck() async {
    try {
      // Get current portfolio
      final portfolioProvider = PortfolioProvider();
      await portfolioProvider.loadPortfolio();
      final portfolio = portfolioProvider.currentPortfolio;

      if (portfolio == null) return;

      // Check portfolio drift
      await _checkPortfolioDrift(portfolio);

      // Check goal shortfalls
      await _checkGoalShortfalls(portfolio);

      // Check health score degradation
      await _checkHealthScore(portfolio);
    } catch (e) {
      debugPrint('⚠️ Monitoring check failed: $e');
    }
  }

  /// Check for portfolio drift
  Future<void> _checkPortfolioDrift(PortfolioSummary portfolio) async {
    // In a real implementation, we'd compare against target allocations
    // For MVP, we'll use a simplified check
    final totalValue = portfolio.totalValue;
    if (totalValue == 0) return;

    // Calculate if any holding is >30% of portfolio (concentration risk)
    for (final holding in portfolio.holdings) {
      final allocation = holding.allocation;
      if (allocation > 30.0) {
        _emitEvent(MonitoringEvent(
          type: MonitoringEventType.driftWarning,
          severity: MonitoringSeverity.medium,
          title: 'Portfolio Concentration Detected',
          message: '${holding.symbol} represents ${allocation.toStringAsFixed(1)}% of your portfolio. Consider diversifying.',
          action: 'Review portfolio allocation',
          timestamp: DateTime.now(),
        ));
      }
    }
  }

  /// Check for goal shortfalls
  Future<void> _checkGoalShortfalls(PortfolioSummary portfolio) async {
    try {
      final goalsWithProgress = await _goalLinker.getGoalsWithPortfolioProgress(
        portfolio: portfolio,
      );

      for (final goalProgress in goalsWithProgress) {
        final goal = goalProgress.goal;
        final progress = goalProgress.progressPercentage;
        final monthsRemaining = (goal.targetDate.difference(DateTime.now()).inDays / 30).ceil();

        if (monthsRemaining <= 6 && progress < 0.5) {
          _emitEvent(MonitoringEvent(
            type: MonitoringEventType.goalShortfall,
            severity: MonitoringSeverity.high,
            title: 'Goal Behind Schedule',
            message: '${goal.title} is ${(progress * 100).toStringAsFixed(0)}% complete with ${monthsRemaining} months remaining. Consider increasing contributions.',
            action: 'Review goal funding',
            timestamp: DateTime.now(),
          ));
        }
      }
    } catch (e) {
      debugPrint('⚠️ Goal shortfall check failed: $e');
    }
  }

  /// Check health score degradation
  Future<void> _checkHealthScore(PortfolioSummary portfolio) async {
    try {
      // Get target portfolio (simplified - would come from risk profile)
      final targetAllocations = portfolio.holdings.map((h) {
        String assetClass;
        if (h.type.toLowerCase().contains('stock') ||
            h.type.toLowerCase().contains('equity')) {
          assetClass = 'Equities';
        } else if (h.type.toLowerCase().contains('bond')) {
          assetClass = 'Bonds';
        } else {
          assetClass = 'Money Market';
        }
        return PortfolioAllocation(
          assetClass: assetClass,
          percentage: h.allocation,
          description: assetClass,
          icon: '📊',
        );
      }).toList();

      final targetPortfolio = PortfolioRecommendation(
        riskCategory: 'Moderate',
        allocations: targetAllocations,
        rationale: 'Target allocation',
        expectedReturn: 12.0,
        expectedVolatility: 10.0,
      );

      // Get risk profile (simplified - would come from user profile)
      final riskProfile = RiskProfile(
        userId: null,
        overallRiskScore: 0.5,
        dimensionScores: {},
        riskCategory: 'Moderate',
        detectedBiases: [],
        personalizedRecommendation: '',
      );

      final healthScore = await _healthScoreService.calculateHealthScore(
        riskProfile: riskProfile,
        portfolio: targetPortfolio,
        currentValue: portfolio.totalValue,
        currentHoldings: portfolio.holdings,
      );

      if (healthScore.overallScore < 60) {
        _emitEvent(MonitoringEvent(
          type: MonitoringEventType.healthDegradation,
          severity: MonitoringSeverity.medium,
          title: 'Portfolio Health Score Low',
          message: 'Your portfolio health score is ${healthScore.overallScore.toStringAsFixed(0)}. Review recommendations to improve.',
          action: 'View portfolio health details',
          timestamp: DateTime.now(),
        ));
      }

      // Check for predictive warnings
      for (final warning in healthScore.warnings) {
        if (warning.severity == PredictiveWarningSeverity.high) {
          _emitEvent(MonitoringEvent(
            type: MonitoringEventType.predictiveWarning,
            severity: MonitoringSeverity.high,
            title: warning.message,
            message: warning.action,
            action: 'Take action',
            timestamp: DateTime.now(),
          ));
        }
      }
    } catch (e) {
      debugPrint('⚠️ Health score check failed: $e');
    }
  }

  /// Emit monitoring event
  void _emitEvent(MonitoringEvent event) {
    _eventController?.add(event);
    debugPrint('📊 Monitoring event: ${event.title}');
  }
}

/// Monitoring Event
class MonitoringEvent {
  final MonitoringEventType type;
  final MonitoringSeverity severity;
  final String title;
  final String message;
  final String action;
  final DateTime timestamp;

  MonitoringEvent({
    required this.type,
    required this.severity,
    required this.title,
    required this.message,
    required this.action,
    required this.timestamp,
  });
}

/// Monitoring Event Type
enum MonitoringEventType {
  driftWarning,
  goalShortfall,
  healthDegradation,
  predictiveWarning,
}

/// Monitoring Severity
enum MonitoringSeverity {
  low,
  medium,
  high,
}
