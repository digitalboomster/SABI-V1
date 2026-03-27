/// Budget Ritual Model
/// Represents scheduled check-ins and reflections for budget management
class BudgetRitual {
  final String id;
  final BudgetRitualType type; // weekly or monthly
  final int scheduledDay; // Day of week (1-7) or day of month (1-31)
  final DateTime createdAt;
  final List<DateTime> completionHistory;
  final bool isActive;

  const BudgetRitual({
    required this.id,
    required this.type,
    required this.scheduledDay,
    required this.createdAt,
    this.completionHistory = const [],
    this.isActive = true,
  });

  /// Get next scheduled date
  DateTime get nextScheduledDate {
    final now = DateTime.now();
    
    if (type == BudgetRitualType.weekly) {
      // Find next occurrence of this day of week
      final currentDayOfWeek = now.weekday; // 1 = Monday, 7 = Sunday
      int daysUntilNext = scheduledDay - currentDayOfWeek;
      if (daysUntilNext <= 0) {
        daysUntilNext += 7; // Next week
      }
      return now.add(Duration(days: daysUntilNext));
    } else {
      // Monthly - find next occurrence of this day of month
      final nextMonth = DateTime(now.year, now.month + 1, scheduledDay);
      if (nextMonth.isBefore(now)) {
        return DateTime(now.year, now.month + 2, scheduledDay);
      }
      return nextMonth;
    }
  }

  /// Check if ritual is due
  bool get isDue {
    final nextDate = nextScheduledDate;
    final now = DateTime.now();
    return nextDate.isBefore(now) || nextDate.isAtSameMomentAs(now);
  }

  /// Get completion streak (consecutive completions)
  int get completionStreak {
    if (completionHistory.isEmpty) return 0;
    
    final sorted = List<DateTime>.from(completionHistory)..sort((a, b) => b.compareTo(a));
    int streak = 0;
    DateTime? lastDate;
    
    for (final date in sorted) {
      if (lastDate == null) {
        streak = 1;
        lastDate = date;
        continue;
      }
      
      final daysDiff = lastDate.difference(date).inDays;
      if (type == BudgetRitualType.weekly) {
        if (daysDiff <= 7) {
          streak++;
          lastDate = date;
        } else {
          break;
        }
      } else {
        if (daysDiff <= 31) {
          streak++;
          lastDate = date;
        } else {
          break;
        }
      }
    }
    
    return streak;
  }

  BudgetRitual copyWith({
    String? id,
    BudgetRitualType? type,
    int? scheduledDay,
    DateTime? createdAt,
    List<DateTime>? completionHistory,
    bool? isActive,
  }) {
    return BudgetRitual(
      id: id ?? this.id,
      type: type ?? this.type,
      scheduledDay: scheduledDay ?? this.scheduledDay,
      createdAt: createdAt ?? this.createdAt,
      completionHistory: completionHistory ?? this.completionHistory,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'scheduledDay': scheduledDay,
      'createdAt': createdAt.toIso8601String(),
      'completionHistory': completionHistory.map((d) => d.toIso8601String()).toList(),
      'isActive': isActive,
    };
  }

  factory BudgetRitual.fromMap(Map<String, dynamic> map) {
    return BudgetRitual(
      id: map['id'] as String,
      type: BudgetRitualType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => BudgetRitualType.weekly,
      ),
      scheduledDay: map['scheduledDay'] as int,
      createdAt: DateTime.parse(map['createdAt'] as String),
      completionHistory: (map['completionHistory'] as List<dynamic>?)
          ?.map((d) => DateTime.parse(d as String))
          .toList() ?? [],
      isActive: map['isActive'] as bool? ?? true,
    );
  }
}

enum BudgetRitualType {
  weekly,
  monthly,
}

/// Ritual Check-In Result
class RitualCheckInResult {
  final String summary;
  final List<String> insights;
  final List<String> suggestions;
  final DateTime completedAt;

  RitualCheckInResult({
    required this.summary,
    required this.insights,
    required this.suggestions,
    required this.completedAt,
  });
}
