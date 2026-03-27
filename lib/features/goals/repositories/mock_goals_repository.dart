import 'dart:async';

import 'package:uuid/uuid.dart';

import '../models/goal.dart';
import 'goals_repository.dart';

/// In-memory goals for web demo (no Firestore).
class MockGoalsRepository implements IGoalsRepository {
  static final _uuid = Uuid();
  final List<Goal> _goals = [];
  final StreamController<List<Goal>> _ctrl = StreamController<List<Goal>>.broadcast();

  MockGoalsRepository() {
    _seed();
    _ctrl.add(List.unmodifiable(_goals));
  }

  void _seed() {
    final now = DateTime.now();
    _goals.addAll([
      Goal(
        id: 'mock-goal-1',
        title: 'House down payment',
        description: 'Save toward your first home in Lagos.',
        type: GoalType.property,
        targetAmount: 5000000,
        currentAmount: 2500000,
        targetDate: now.add(const Duration(days: 180)),
        createdAt: now.subtract(const Duration(days: 90)),
      ),
      Goal(
        id: 'mock-goal-2',
        title: 'Emergency fund',
        description: 'Six months of expenses.',
        type: GoalType.emergency,
        targetAmount: 1000000,
        currentAmount: 800000,
        targetDate: now.add(const Duration(days: 60)),
        createdAt: now.subtract(const Duration(days: 45)),
      ),
    ]);
  }

  void _emit() {
    _ctrl.add(List.unmodifiable(_goals));
  }

  @override
  Future<List<Goal>> getGoals() async => List.unmodifiable(_goals);

  @override
  Future<Goal?> getGoal(String goalId) async {
    try {
      return _goals.firstWhere((g) => g.id == goalId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String> createGoal(Goal goal) async {
    final id = _uuid.v4();
    final created = Goal(
      id: id,
      title: goal.title,
      description: goal.description,
      type: goal.type,
      targetAmount: goal.targetAmount,
      currentAmount: goal.currentAmount,
      targetDate: goal.targetDate,
      createdAt: goal.createdAt,
      isCompleted: goal.isCompleted,
      targetAllocation: goal.targetAllocation,
      imageUrl: goal.imageUrl,
      storyText: goal.storyText,
      futureSelfNarrative: goal.futureSelfNarrative,
    );
    _goals.insert(0, created);
    _emit();
    return id;
  }

  @override
  Future<void> updateGoal(Goal goal) async {
    final i = _goals.indexWhere((g) => g.id == goal.id);
    if (i >= 0) {
      _goals[i] = goal;
      _emit();
    }
  }

  @override
  Future<void> deleteGoal(String goalId) async {
    _goals.removeWhere((g) => g.id == goalId);
    _emit();
  }

  @override
  Stream<List<Goal>> watchGoals() async* {
    yield List.unmodifiable(_goals);
    yield* _ctrl.stream;
  }
}
