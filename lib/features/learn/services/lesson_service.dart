import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/lesson.dart';

/// Lesson Service
/// Manages educational lessons and progress tracking
class LessonService {
  static const String _lessonsKey = 'learn_lessons';
  static const String _progressKey = 'learn_progress';

  /// Get all lessons
  Future<List<Lesson>> getLessons() async {
    // For MVP, return predefined lessons
    // In production, would fetch from backend
    return _getPredefinedLessons();
  }

  /// Get lessons by category
  Future<List<Lesson>> getLessonsByCategory(LessonCategory category) async {
    final allLessons = await getLessons();
    return allLessons.where((l) => l.category == category).toList();
  }

  /// Get lesson progress
  Future<Map<String, bool>> getProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_progressKey);
      if (json == null) return {};

      final map = jsonDecode(json) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, v as bool));
    } catch (e) {
      return {};
    }
  }

  /// Mark lesson as completed
  Future<void> markCompleted(String lessonId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final progress = await getProgress();
      progress[lessonId] = true;
      final json = jsonEncode(progress);
      await prefs.setString(_progressKey, json);
    } catch (e) {
      debugPrint('⚠️ Failed to mark lesson as completed: $e');
    }
  }

  /// Get predefined lessons (MVP)
  List<Lesson> _getPredefinedLessons() {
    return [
      Lesson(
        id: '1',
        title: 'Understanding Portfolio Diversification',
        description: 'Learn why diversification matters and how to achieve it',
        content: '''
# Portfolio Diversification

Diversification is a risk management strategy that mixes a wide variety of investments within a portfolio.

## Why It Matters

- **Reduces Risk**: Spreading investments across different assets reduces the impact of any single investment's poor performance
- **Smoother Returns**: Diversified portfolios tend to have more stable returns over time
- **Protection**: If one asset class performs poorly, others may perform well

## How to Diversify

1. **Asset Classes**: Mix stocks, bonds, and cash
2. **Geographic**: Invest in different countries/regions
3. **Sectors**: Spread across different industries
4. **Time**: Invest regularly (dollar-cost averaging)

## Nigerian Context

In Nigeria, consider:
- Local equities (NGX)
- Government bonds (FGN)
- Money market funds
- International diversification (when possible)
''',
        tags: ['diversification', 'risk', 'basics'],
        category: LessonCategory.basics,
        estimatedMinutes: 5,
        createdAt: DateTime.now(),
      ),
      Lesson(
        id: '2',
        title: 'Rebalancing Your Portfolio',
        description: 'When and how to rebalance to maintain your target allocation',
        content: '''
# Portfolio Rebalancing

Rebalancing is the process of realigning the weightings of assets in your portfolio.

## When to Rebalance

- **Time-based**: Quarterly or annually
- **Threshold-based**: When allocations drift 5% or more from target
- **Life changes**: Major income changes, new goals

## How to Rebalance

1. Sell overweight positions
2. Buy underweight positions
3. Use new contributions to adjust

## Benefits

- Maintains risk level
- Locks in gains
- Enforces discipline
''',
        tags: ['rebalancing', 'portfolio', 'advanced'],
        category: LessonCategory.advanced,
        estimatedMinutes: 7,
        createdAt: DateTime.now(),
      ),
      Lesson(
        id: '3',
        title: 'Emergency Fund Basics',
        description: 'Why you need an emergency fund and how much to save',
        content: '''
# Emergency Fund

An emergency fund is money set aside to cover unexpected expenses.

## Why You Need It

- **Unexpected Expenses**: Medical bills, car repairs, job loss
- **Peace of Mind**: Reduces financial stress
- **Avoids Debt**: Prevents borrowing for emergencies

## How Much to Save

- **Minimum**: 3 months of expenses
- **Recommended**: 6 months of expenses
- **Variable Income**: 6-12 months

## Where to Keep It

- High-yield savings account
- Money market fund
- Easily accessible (not locked)
''',
        tags: ['emergency', 'savings', 'basics'],
        category: LessonCategory.basics,
        estimatedMinutes: 4,
        createdAt: DateTime.now(),
      ),
    ];
  }
}
