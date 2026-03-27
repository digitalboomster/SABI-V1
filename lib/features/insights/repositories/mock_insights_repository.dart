import '../../../core/interfaces/insights_repository.dart';
import '../../behavioral_intervention/models/intervention.dart';
import '../../behavioral_intervention/services/intervention_service.dart';

/// Demo insights without Firestore (web MVP / offline).
class MockInsightsRepository implements IInsightsRepository {
  final InterventionService _interventionService = InterventionService();

  @override
  Future<List<Intervention>> getAlerts() async {
    return [await _interventionService.generateDemoIntervention()];
  }

  @override
  Future<Intervention> generateDemoIntervention() async {
    return _interventionService.generateDemoIntervention();
  }
}
