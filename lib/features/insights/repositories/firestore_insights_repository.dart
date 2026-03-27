import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/interfaces/insights_repository.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../behavioral_intervention/models/intervention.dart';
import '../../behavioral_intervention/services/intervention_service.dart';

/// Firestore Insights Repository Implementation
/// Stores and retrieves insights/interventions from Firestore
class FirestoreInsightsRepository implements IInsightsRepository {
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;
  final InterventionService _interventionService = InterventionService();

  FirebaseFirestore get _firebaseFirestore {
    try {
      _firestore ??= FirebaseFirestore.instance;
      return _firestore!;
    } catch (e) {
      throw AppError('Firebase is not initialized. Please restart the app.');
    }
  }

  FirebaseAuth get _firebaseAuth {
    try {
      _auth ??= FirebaseAuth.instance;
      return _auth!;
    } catch (e) {
      throw AppError('Firebase is not initialized. Please restart the app.');
    }
  }

  String get _userId => _firebaseAuth.currentUser?.uid ?? '';

  CollectionReference get _insightsCollection {
    if (_userId.isEmpty) {
      throw AppError('User must be authenticated to access insights');
    }
    return _firebaseFirestore.collection('users').doc(_userId).collection('insights');
  }

  @override
  Future<List<Intervention>> getAlerts() async {
    try {
      // Fetch active (non-dismissed) interventions from Firestore
      final snapshot = await _insightsCollection
          .where('isDismissed', isEqualTo: false)
          .orderBy('createdAt', descending: true)
          .limit(10)
          .get();

      final interventions = snapshot.docs
          .map((doc) => _interventionFromDocument(doc))
          .toList();

      // If no interventions exist, generate a demo one
      if (interventions.isEmpty) {
        final demoIntervention = await _interventionService.generateDemoIntervention();
        // Save demo intervention to Firestore
        await _saveIntervention(demoIntervention);
        return [demoIntervention];
      }

      return interventions;
    } catch (e) {
      // Fallback to demo intervention if Firestore fails
      return [await _interventionService.generateDemoIntervention()];
    }
  }

  @override
  Future<Intervention> generateDemoIntervention() async {
    final intervention = await _interventionService.generateDemoIntervention();
    // Save to Firestore
    await _saveIntervention(intervention);
    return intervention;
  }

  /// Save intervention to Firestore
  Future<void> _saveIntervention(Intervention intervention) async {
    try {
      await _insightsCollection.doc(intervention.id).set(_interventionToMap(intervention));
    } catch (e) {
      // Log error but don't throw - allow app to continue
      if (e is! InsightsException) {
        throw InsightsException(
          'Failed to save intervention: ${e.toString()}',
          originalError: e,
        );
      }
    }
  }

  /// Create a new intervention
  Future<void> createIntervention(Intervention intervention) async {
    try {
      await _insightsCollection.doc(intervention.id).set(_interventionToMap(intervention));
    } catch (e) {
      throw InsightsException(
        'Failed to create intervention: ${e.toString()}',
        originalError: e,
      );
    }
  }

  /// Update intervention (e.g., mark as dismissed/acknowledged)
  Future<void> updateIntervention(Intervention intervention) async {
    try {
      await _insightsCollection.doc(intervention.id).update(_interventionToMap(intervention));
    } catch (e) {
      throw InsightsException(
        'Failed to update intervention: ${e.toString()}',
        originalError: e,
      );
    }
  }

  /// Delete intervention
  Future<void> deleteIntervention(String interventionId) async {
    try {
      await _insightsCollection.doc(interventionId).delete();
    } catch (e) {
      throw InsightsException(
        'Failed to delete intervention: ${e.toString()}',
        originalError: e,
      );
    }
  }

  /// Stream of interventions (for real-time updates)
  Stream<List<Intervention>> watchInterventions() {
    return _insightsCollection
        .where('isDismissed', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => _interventionFromDocument(doc)).toList());
  }

  /// Convert Firestore document to Intervention
  Intervention _interventionFromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Intervention(
      id: doc.id,
      trigger: InterventionTrigger.values.firstWhere(
        (e) => e.toString().split('.').last == data['trigger'],
        orElse: () => InterventionTrigger.portfolioDrawdown,
      ),
      type: InterventionType.values.firstWhere(
        (e) => e.toString().split('.').last == data['type'],
        orElse: () => InterventionType.proactiveMessage,
      ),
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      recommendation: data['recommendation'] ?? '',
      data: data['data'] as Map<String, dynamic>?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isDismissed: data['isDismissed'] ?? false,
      isAcknowledged: data['isAcknowledged'] ?? false,
    );
  }

  /// Convert Intervention to Firestore map
  Map<String, dynamic> _interventionToMap(Intervention intervention) {
    return {
      'trigger': intervention.trigger.toString().split('.').last,
      'type': intervention.type.toString().split('.').last,
      'title': intervention.title,
      'message': intervention.message,
      'recommendation': intervention.recommendation,
      'data': intervention.data,
      'createdAt': Timestamp.fromDate(intervention.createdAt),
      'isDismissed': intervention.isDismissed,
      'isAcknowledged': intervention.isAcknowledged,
    };
  }
}

