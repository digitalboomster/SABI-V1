/// Debt Item Model
/// Represents a single debt obligation
class DebtItem {
  final String id;
  final String name;
  final double principal; // Original loan amount
  final double currentBalance; // Current outstanding balance
  final double interestRate; // Annual interest rate (percentage)
  final double minimumPayment; // Minimum monthly payment
  final DateTime dueDate; // Next payment due date
  final DateTime? payoffDate; // Estimated or actual payoff date
  final DebtType type;
  final DateTime createdAt;
  
  // Informal debt fields (for friends/family debts)
  final bool isInformal;
  final String? counterpartyName; // Name of person owed
  final String? relationship; // e.g., "Friend", "Family", "Colleague"
  final String? notes; // Additional notes about the debt
  final DateTime? lastReminderSent; // Last time reminder was sent

  const DebtItem({
    required this.id,
    required this.name,
    required this.principal,
    required this.currentBalance,
    required this.interestRate,
    required this.minimumPayment,
    required this.dueDate,
    this.payoffDate,
    this.type = DebtType.other,
    required this.createdAt,
    this.isInformal = false,
    this.counterpartyName,
    this.relationship,
    this.notes,
    this.lastReminderSent,
  });

  /// Is debt overdue
  bool get isOverdue => dueDate.isBefore(DateTime.now());

  /// Days until due date
  int get daysUntilDue {
    if (dueDate.isBefore(DateTime.now())) return 0;
    return dueDate.difference(DateTime.now()).inDays;
  }

  /// Total interest paid (estimated)
  double get totalInterestPaid => principal - currentBalance > 0
      ? principal - currentBalance
      : 0.0;

  DebtItem copyWith({
    String? id,
    String? name,
    double? principal,
    double? currentBalance,
    double? interestRate,
    double? minimumPayment,
    DateTime? dueDate,
    DateTime? payoffDate,
    DebtType? type,
    DateTime? createdAt,
    bool? isInformal,
    String? counterpartyName,
    String? relationship,
    String? notes,
    DateTime? lastReminderSent,
  }) {
    return DebtItem(
      id: id ?? this.id,
      name: name ?? this.name,
      principal: principal ?? this.principal,
      currentBalance: currentBalance ?? this.currentBalance,
      interestRate: interestRate ?? this.interestRate,
      minimumPayment: minimumPayment ?? this.minimumPayment,
      dueDate: dueDate ?? this.dueDate,
      payoffDate: payoffDate ?? this.payoffDate,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      isInformal: isInformal ?? this.isInformal,
      counterpartyName: counterpartyName ?? this.counterpartyName,
      relationship: relationship ?? this.relationship,
      notes: notes ?? this.notes,
      lastReminderSent: lastReminderSent ?? this.lastReminderSent,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'principal': principal,
      'currentBalance': currentBalance,
      'interestRate': interestRate,
      'minimumPayment': minimumPayment,
      'dueDate': dueDate.toIso8601String(),
      'payoffDate': payoffDate?.toIso8601String(),
      'type': type.name,
      'createdAt': createdAt.toIso8601String(),
      'isInformal': isInformal,
      'counterpartyName': counterpartyName,
      'relationship': relationship,
      'notes': notes,
      'lastReminderSent': lastReminderSent?.toIso8601String(),
    };
  }

  factory DebtItem.fromMap(Map<String, dynamic> map) {
    return DebtItem(
      id: map['id'] as String,
      name: map['name'] as String,
      principal: (map['principal'] as num).toDouble(),
      currentBalance: (map['currentBalance'] as num).toDouble(),
      interestRate: (map['interestRate'] as num).toDouble(),
      minimumPayment: (map['minimumPayment'] as num).toDouble(),
      dueDate: DateTime.parse(map['dueDate'] as String),
      payoffDate: map['payoffDate'] != null
          ? DateTime.parse(map['payoffDate'] as String)
          : null,
      type: DebtType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => DebtType.other,
      ),
      createdAt: DateTime.parse(map['createdAt'] as String),
      isInformal: map['isInformal'] as bool? ?? false,
      counterpartyName: map['counterpartyName'] as String?,
      relationship: map['relationship'] as String?,
      notes: map['notes'] as String?,
      lastReminderSent: map['lastReminderSent'] != null
          ? DateTime.parse(map['lastReminderSent'] as String)
          : null,
    );
  }
}

/// Debt Type
enum DebtType {
  creditCard,
  personalLoan,
  mortgage,
  carLoan,
  studentLoan,
  informal, // Debt to friends/family
  other,
}
