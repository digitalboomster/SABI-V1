/// Budget Obligation Model
/// Represents a recurring financial obligation (bills, subscriptions, etc.)
class BudgetObligation {
  final String id;
  final String name;
  final double amount;
  final ObligationFrequency frequency;
  final DateTime nextDueDate;
  final DateTime? lastPaidDate;
  final ObligationPriority priority;
  final String? category;
  final bool isPaid; // For current period
  final DateTime createdAt;

  const BudgetObligation({
    required this.id,
    required this.name,
    required this.amount,
    required this.frequency,
    required this.nextDueDate,
    this.lastPaidDate,
    this.priority = ObligationPriority.medium,
    this.category,
    this.isPaid = false,
    required this.createdAt,
  });

  /// Days until next due date
  int get daysUntilDue {
    final now = DateTime.now();
    if (nextDueDate.isBefore(now)) return 0;
    return nextDueDate.difference(now).inDays;
  }

  /// Is obligation overdue
  bool get isOverdue => nextDueDate.isBefore(DateTime.now()) && !isPaid;

  /// Is obligation due soon (within 7 days)
  bool get isDueSoon => daysUntilDue <= 7 && daysUntilDue > 0 && !isPaid;

  BudgetObligation copyWith({
    String? id,
    String? name,
    double? amount,
    ObligationFrequency? frequency,
    DateTime? nextDueDate,
    DateTime? lastPaidDate,
    ObligationPriority? priority,
    String? category,
    bool? isPaid,
    DateTime? createdAt,
  }) {
    return BudgetObligation(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      frequency: frequency ?? this.frequency,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      lastPaidDate: lastPaidDate ?? this.lastPaidDate,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      isPaid: isPaid ?? this.isPaid,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'amount': amount,
      'frequency': frequency.name,
      'nextDueDate': nextDueDate.toIso8601String(),
      'lastPaidDate': lastPaidDate?.toIso8601String(),
      'priority': priority.name,
      'category': category,
      'isPaid': isPaid,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory BudgetObligation.fromMap(Map<String, dynamic> map) {
    return BudgetObligation(
      id: map['id'] as String,
      name: map['name'] as String,
      amount: (map['amount'] as num).toDouble(),
      frequency: ObligationFrequency.values.firstWhere(
        (e) => e.name == map['frequency'],
        orElse: () => ObligationFrequency.monthly,
      ),
      nextDueDate: DateTime.parse(map['nextDueDate'] as String),
      lastPaidDate: map['lastPaidDate'] != null
          ? DateTime.parse(map['lastPaidDate'] as String)
          : null,
      priority: ObligationPriority.values.firstWhere(
        (e) => e.name == map['priority'],
        orElse: () => ObligationPriority.medium,
      ),
      category: map['category'] as String?,
      isPaid: map['isPaid'] as bool? ?? false,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

/// Obligation Frequency
enum ObligationFrequency {
  weekly,
  biWeekly,
  monthly,
  quarterly,
  yearly,
}

/// Obligation Priority
enum ObligationPriority {
  high, // Critical (rent, utilities)
  medium, // Important (subscriptions)
  low, // Optional (entertainment)
}
