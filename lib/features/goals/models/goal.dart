/// Investment Goal Model
class Goal {
  final String id;
  final String title;
  final String description;
  final GoalType type;
  final double targetAmount;
  final double currentAmount;
  final DateTime targetDate;
  final DateTime createdAt;
  final bool isCompleted;
  final Map<String, double>? targetAllocation; // Asset class -> percentage (e.g., {"Equities": 80.0, "Bonds": 20.0})
  final String? imageUrl; // Custom image/icon URL
  final String? storyText; // Motivational story text
  final String? futureSelfNarrative; // Future-self narrative

  const Goal({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.targetAmount,
    required this.currentAmount,
    required this.targetDate,
    required this.createdAt,
    this.isCompleted = false,
    this.targetAllocation,
    this.imageUrl,
    this.storyText,
    this.futureSelfNarrative,
  });

  /// Progress percentage (0.0 to 1.0)
  double get progress => targetAmount > 0 
      ? (currentAmount / targetAmount).clamp(0.0, 1.0) 
      : 0.0;

  /// Progress percentage as string (0% to 100%)
  String get progressPercentage => '${(progress * 100).toStringAsFixed(0)}%';

  /// Days remaining until target date
  int get daysRemaining {
    final now = DateTime.now();
    if (targetDate.isBefore(now)) return 0;
    return targetDate.difference(now).inDays;
  }

  /// Estimated monthly contribution needed
  double get monthlyContributionNeeded {
    final monthsRemaining = (daysRemaining / 30).ceil();
    if (monthsRemaining <= 0) return 0.0;
    final remaining = targetAmount - currentAmount;
    return remaining / monthsRemaining;
  }
}

/// Goal types
enum GoalType {
  retirement,
  property,
  education,
  emergency,
  vacation,
  business,
  other,
}

/// Extension for goal type display names
extension GoalTypeExtension on GoalType {
  String get displayName {
    switch (this) {
      case GoalType.retirement:
        return 'Retirement';
      case GoalType.property:
        return 'Buy Property';
      case GoalType.education:
        return 'Education Fund';
      case GoalType.emergency:
        return 'Emergency Fund';
      case GoalType.vacation:
        return 'Vacation';
      case GoalType.business:
        return 'Start Business';
      case GoalType.other:
        return 'Other';
    }
  }

  String get icon {
    switch (this) {
      case GoalType.retirement:
        return '🏖️';
      case GoalType.property:
        return '🏠';
      case GoalType.education:
        return '🎓';
      case GoalType.emergency:
        return '🛡️';
      case GoalType.vacation:
        return '✈️';
      case GoalType.business:
        return '💼';
      case GoalType.other:
        return '🎯';
    }
  }
}

