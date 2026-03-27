import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/goal.dart';
import '../../../core/errors/app_exceptions.dart';

/// Goals Repository Interface
abstract class IGoalsRepository {
  /// Get all goals for current user
  Future<List<Goal>> getGoals();

  /// Get a specific goal by ID
  Future<Goal?> getGoal(String goalId);

  /// Create a new goal
  Future<String> createGoal(Goal goal);

  /// Update an existing goal
  Future<void> updateGoal(Goal goal);

  /// Delete a goal
  Future<void> deleteGoal(String goalId);

  /// Stream of goals (for real-time updates)
  Stream<List<Goal>> watchGoals();
}

/// Firestore Goals Repository Implementation
class FirestoreGoalsRepository implements IGoalsRepository {
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;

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

  CollectionReference get _goalsCollection {
    if (_userId.isEmpty) {
      throw AppError('User must be authenticated to access goals');
    }
    return _firebaseFirestore.collection('users').doc(_userId).collection('goals');
  }

  @override
  Future<List<Goal>> getGoals() async {
    try {
      final snapshot = await _goalsCollection
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => _goalFromDocument(doc)).toList();
    } catch (e) {
      throw AppError('Failed to fetch goals: ${e.toString()}', originalError: e);
    }
  }

  @override
  Future<Goal?> getGoal(String goalId) async {
    try {
      final doc = await _goalsCollection.doc(goalId).get();
      if (!doc.exists) return null;
      return _goalFromDocument(doc);
    } catch (e) {
      throw AppError('Failed to fetch goal: ${e.toString()}', originalError: e);
    }
  }

  @override
  Future<String> createGoal(Goal goal) async {
    try {
      final docRef = await _goalsCollection.add(_goalToMap(goal));
      return docRef.id;
    } catch (e) {
      throw AppError('Failed to create goal: ${e.toString()}', originalError: e);
    }
  }

  @override
  Future<void> updateGoal(Goal goal) async {
    try {
      await _goalsCollection.doc(goal.id).update(_goalToMap(goal));
    } catch (e) {
      throw AppError('Failed to update goal: ${e.toString()}', originalError: e);
    }
  }

  @override
  Future<void> deleteGoal(String goalId) async {
    try {
      await _goalsCollection.doc(goalId).delete();
    } catch (e) {
      throw AppError('Failed to delete goal: ${e.toString()}', originalError: e);
    }
  }

  @override
  Stream<List<Goal>> watchGoals() {
    return _goalsCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => _goalFromDocument(doc)).toList());
  }

  Goal _goalFromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    Map<String, double>? targetAllocation;
    if (data['targetAllocation'] != null) {
      final allocMap = data['targetAllocation'] as Map<String, dynamic>;
      targetAllocation = allocMap.map(
        (k, v) => MapEntry(k, (v as num).toDouble()),
      );
    }
    return Goal(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      type: GoalType.values.firstWhere(
        (e) => e.toString().split('.').last == data['type'],
        orElse: () => GoalType.other,
      ),
      targetAmount: (data['targetAmount'] ?? 0).toDouble(),
      currentAmount: (data['currentAmount'] ?? 0).toDouble(),
      targetDate: (data['targetDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isCompleted: data['isCompleted'] ?? false,
      targetAllocation: targetAllocation,
      imageUrl: data['imageUrl'] as String?,
      storyText: data['storyText'] as String?,
      futureSelfNarrative: data['futureSelfNarrative'] as String?,
    );
  }

  Map<String, dynamic> _goalToMap(Goal goal) {
    return {
      'title': goal.title,
      'description': goal.description,
      'type': goal.type.toString().split('.').last,
      'targetAmount': goal.targetAmount,
      'currentAmount': goal.currentAmount,
      'targetDate': Timestamp.fromDate(goal.targetDate),
      'createdAt': Timestamp.fromDate(goal.createdAt),
      'isCompleted': goal.isCompleted,
      if (goal.targetAllocation != null) 'targetAllocation': goal.targetAllocation,
      if (goal.imageUrl != null) 'imageUrl': goal.imageUrl,
      if (goal.storyText != null) 'storyText': goal.storyText,
      if (goal.futureSelfNarrative != null) 'futureSelfNarrative': goal.futureSelfNarrative,
    };
  }
}

