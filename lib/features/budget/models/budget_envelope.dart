/// Budget Envelope Model
/// Represents a category-based budget allocation
class BudgetEnvelope {
  final String id;
  final String name;
  final String category;
  final double allocatedAmount;
  final double spentAmount;
  final double protectionLevel; // 0.0 to 1.0 (how protected from spillover)
  final double? minAllocation; // Minimum allocation percentage (guardrail)
  final double? maxAllocation; // Maximum allocation percentage (guardrail)
  final DateTime createdAt;
  final DateTime? lastUpdated;

  const BudgetEnvelope({
    required this.id,
    required this.name,
    required this.category,
    required this.allocatedAmount,
    required this.spentAmount,
    required this.protectionLevel,
    required this.createdAt,
    this.lastUpdated,
    this.minAllocation,
    this.maxAllocation,
  });

  /// Remaining amount in envelope
  double get remainingAmount => (allocatedAmount - spentAmount).clamp(0.0, double.infinity);

  /// Spent percentage (0.0 to 1.0)
  double get spentPercentage => allocatedAmount > 0
      ? (spentAmount / allocatedAmount).clamp(0.0, 1.0)
      : 0.0;

  /// Is envelope over budget
  bool get isOverBudget => spentAmount > allocatedAmount;

  BudgetEnvelope copyWith({
    String? id,
    String? name,
    String? category,
    double? allocatedAmount,
    double? spentAmount,
    double? protectionLevel,
    double? minAllocation,
    double? maxAllocation,
    DateTime? createdAt,
    DateTime? lastUpdated,
  }) {
    return BudgetEnvelope(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      allocatedAmount: allocatedAmount ?? this.allocatedAmount,
      spentAmount: spentAmount ?? this.spentAmount,
      protectionLevel: protectionLevel ?? this.protectionLevel,
      minAllocation: minAllocation ?? this.minAllocation,
      maxAllocation: maxAllocation ?? this.maxAllocation,
      createdAt: createdAt ?? this.createdAt,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'allocatedAmount': allocatedAmount,
      'spentAmount': spentAmount,
      'protectionLevel': protectionLevel,
      'minAllocation': minAllocation,
      'maxAllocation': maxAllocation,
      'createdAt': createdAt.toIso8601String(),
      'lastUpdated': lastUpdated?.toIso8601String(),
    };
  }

  factory BudgetEnvelope.fromMap(Map<String, dynamic> map) {
    return BudgetEnvelope(
      id: map['id'] as String,
      name: map['name'] as String,
      category: map['category'] as String,
      allocatedAmount: (map['allocatedAmount'] as num).toDouble(),
      spentAmount: (map['spentAmount'] as num).toDouble(),
      protectionLevel: (map['protectionLevel'] as num).toDouble(),
      minAllocation: map['minAllocation'] != null ? (map['minAllocation'] as num).toDouble() : null,
      maxAllocation: map['maxAllocation'] != null ? (map['maxAllocation'] as num).toDouble() : null,
      createdAt: DateTime.parse(map['createdAt'] as String),
      lastUpdated: map['lastUpdated'] != null
          ? DateTime.parse(map['lastUpdated'] as String)
          : null,
    );
  }
}
