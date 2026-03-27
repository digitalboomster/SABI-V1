import '../../../core/interfaces/insights_repository.dart';
import '../../behavioral_intervention/models/intervention.dart';
import '../../behavioral_intervention/services/intervention_service.dart';

/// Insights Repository Implementation
/// Wraps InterventionService to implement IInsightsRepository
class InsightsRepositoryImpl implements IInsightsRepository {
  final InterventionService _interventionService = InterventionService();

  @override
  Future<List<Intervention>> getAlerts() async {
    // In real app, this would fetch from Firestore/API
    // For MVP, return demo data (AI-powered)
    return [
      await _interventionService.generateDemoIntervention(),
    ];
  }

  @override
  Future<Intervention> generateDemoIntervention() async {
    return await _interventionService.generateDemoIntervention();
  }
}

