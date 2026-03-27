import '../../features/behavioral_intervention/models/intervention.dart';

/// Insights Repository Interface
/// Defines contract for insights and alerts data access
abstract class IInsightsRepository {
  /// Get current alerts/interventions for user
  Future<List<Intervention>> getAlerts();

  /// Generate demo intervention (for MVP)
  Future<Intervention> generateDemoIntervention();
}

