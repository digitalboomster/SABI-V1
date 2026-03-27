/// Predictive Alert Model
/// Represents a forward-looking alert with 7-day forecast
class PredictiveAlert {
  final String id;
  final AlertType type;
  final String title;
  final String message;
  final AlertPriority priority;
  final DateTime predictedDate;
  final List<String> recommendedActions;
  final double confidence; // 0.0 - 1.0
  final Map<String, dynamic>? metadata;

  const PredictiveAlert({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.priority,
    required this.predictedDate,
    required this.recommendedActions,
    required this.confidence,
    this.metadata,
  });
}

enum AlertType {
  portfolioDrift,
  goalShortfall,
  marketRegimeChange,
  taxOptimization,
}

enum AlertPriority {
  low,
  medium,
  high,
}

class DriftProjection {
  final double maxDrift;
  final String? driftingAsset;
  final String? driftDirection;
  final double confidence;

  const DriftProjection({
    required this.maxDrift,
    this.driftingAsset,
    this.driftDirection,
    required this.confidence,
  });
}

class GoalShortfallPrediction {
  final double predictedShortfall;
  final int daysUntilDeadline;
  final ShortfallSeverity severity;
  final List<String> catchUpPlan;
  final double confidence;

  const GoalShortfallPrediction({
    required this.predictedShortfall,
    required this.daysUntilDeadline,
    required this.severity,
    required this.catchUpPlan,
    required this.confidence,
  });
}

enum ShortfallSeverity {
  low,
  medium,
  high,
}

class VolatilityRegime {
  final String message;
  final String severity;
  final List<String> actions;

  const VolatilityRegime({
    required this.message,
    required this.severity,
    required this.actions,
  });
}
