import 'package:flutter/foundation.dart';
import '../../portfolio_health/services/portfolio_monitor_service.dart';
import '../../portfolio/models/portfolio_holding.dart' show PortfolioSummary;
import '../../portfolio/models/portfolio_allocation.dart';
import '../../portfolio/services/auto_rebalancing_service.dart';
import '../../../core/di/service_locator.dart';

/// Portfolio Alert Service
/// Delivers alerts and notifications for portfolio events
class PortfolioAlertService {
  final AutoRebalancingService _rebalancingService = ServiceLocator().autoRebalancingService;
  final PortfolioMonitorService _monitorService = PortfolioMonitorService();

  /// Calculate drift velocity (how fast allocations are moving away from target)
  Future<DriftVelocityResult> calculateDriftVelocity({
    required PortfolioSummary currentPortfolio,
    required PortfolioRecommendation targetPortfolio,
  }) async {
    try {
      // Get current allocations
      final totalValue = currentPortfolio.totalValue;
      if (totalValue == 0) {
        return DriftVelocityResult(
          currentDrift: 0.0,
          predictedDrift: 0.0,
          daysUntilThreshold: null,
          velocity: 0.0,
        );
      }

      final currentAllocations = <String, double>{};
      for (final holding in currentPortfolio.holdings) {
        String assetClass;
        if (holding.type.toLowerCase().contains('stock') ||
            holding.type.toLowerCase().contains('equity')) {
          assetClass = 'Equities';
        } else if (holding.type.toLowerCase().contains('bond')) {
          assetClass = 'Bonds';
        } else {
          assetClass = 'Money Market';
        }
        currentAllocations[assetClass] =
            (currentAllocations[assetClass] ?? 0.0) + holding.allocation;
      }

      // Calculate current drift
      double maxDrift = 0.0;
      for (final targetAlloc in targetPortfolio.allocations) {
        final current = currentAllocations[targetAlloc.assetClass] ?? 0.0;
        final drift = (current - targetAlloc.percentage).abs();
        if (drift > maxDrift) {
          maxDrift = drift;
        }
      }

      // Predict future drift (simplified - assumes linear trend)
      // In production, would use time-series forecasting
      final velocity = maxDrift * 0.1; // Assume 0.1% drift per day (simplified)
      final threshold = 5.0; // 5% drift threshold
      final daysUntilThreshold = velocity > 0
          ? ((threshold - maxDrift) / velocity).ceil()
          : null;

      final predictedDrift = maxDrift + (velocity * 14); // Predict 14 days ahead

      return DriftVelocityResult(
        currentDrift: maxDrift,
        predictedDrift: predictedDrift,
        daysUntilThreshold: daysUntilThreshold,
        velocity: velocity,
      );
    } catch (e) {
      debugPrint('⚠️ Failed to calculate drift velocity: $e');
      return DriftVelocityResult(
        currentDrift: 0.0,
        predictedDrift: 0.0,
        daysUntilThreshold: null,
        velocity: 0.0,
      );
    }
  }

  /// Generate alert for drift prediction
  Future<PortfolioAlert?> generateDriftAlert({
    required PortfolioSummary portfolio,
    required PortfolioRecommendation targetPortfolio,
  }) async {
    try {
      final velocityResult = await calculateDriftVelocity(
        currentPortfolio: portfolio,
        targetPortfolio: targetPortfolio,
      );

      if (velocityResult.predictedDrift >= 5.0) {
        return PortfolioAlert(
          type: AlertType.portfolioDrift,
          severity: AlertSeverity.medium,
          title: 'Portfolio Drift Warning',
          message: velocityResult.daysUntilThreshold != null
              ? 'Your portfolio is drifting. Expected to exceed 5% threshold in ${velocityResult.daysUntilThreshold} days.'
              : 'Your portfolio drift is ${velocityResult.currentDrift.toStringAsFixed(1)}% and may exceed threshold soon.',
          recommendedActions: ['Rebalance portfolio', 'Review allocation'],
          timestamp: DateTime.now(),
        );
      }

      return null;
    } catch (e) {
      debugPrint('⚠️ Failed to generate drift alert: $e');
      return null;
    }
  }

  /// Send alert (in production would use push notifications)
  void sendAlert(PortfolioAlert alert) {
    debugPrint('📢 Alert: ${alert.title} - ${alert.message}');
    // In production, would integrate with push notification service
  }
}

/// Drift Velocity Result
class DriftVelocityResult {
  final double currentDrift; // Current drift percentage
  final double predictedDrift; // Predicted drift in 14 days
  final int? daysUntilThreshold; // Days until drift exceeds 5% threshold
  final double velocity; // Drift velocity (% per day)

  DriftVelocityResult({
    required this.currentDrift,
    required this.predictedDrift,
    this.daysUntilThreshold,
    required this.velocity,
  });
}

/// Portfolio Alert
class PortfolioAlert {
  final AlertType type;
  final AlertSeverity severity;
  final String title;
  final String message;
  final List<String> recommendedActions;
  final DateTime timestamp;

  PortfolioAlert({
    required this.type,
    required this.severity,
    required this.title,
    required this.message,
    required this.recommendedActions,
    required this.timestamp,
  });
}

/// Alert Type
enum AlertType {
  portfolioDrift,
  goalShortfall,
  healthDegradation,
  rebalancingNeeded,
}

/// Alert Severity
enum AlertSeverity {
  low,
  medium,
  high,
}
