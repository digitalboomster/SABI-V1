import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Base class for all savings products
/// Visual-first design: minimal text, maximum visual communication
abstract class SavingsProduct {
  final String id;
  final String userId;
  final SavingsProductType type;
  final double balance;
  final double interestRate;
  final DateTime createdAt;
  final DateTime? maturityDate;
  final SavingsProductStatus status;
  final Map<String, dynamic> metadata;

  SavingsProduct({
    required this.id,
    required this.userId,
    required this.type,
    required this.balance,
    this.interestRate = 0.0,
    required this.createdAt,
    this.maturityDate,
    this.status = SavingsProductStatus.active,
    this.metadata = const {},
  });

  /// Deposit money into this product
  Future<void> deposit(double amount);

  /// Withdraw money from this product
  Future<void> withdraw(double amount);

  /// Calculate interest/returns
  Future<double> calculateInterest();

  /// Get visual summary (for UI display)
  SavingsProductSummary getSummary();

  /// Convert to Firestore map
  Map<String, dynamic> toFirestoreMap();

  /// Create from Firestore data
  factory SavingsProduct.fromFirestore(Map<String, dynamic> data, String id) {
    final type = SavingsProductType.values.firstWhere(
      (e) => e.name == data['productType'],
      orElse: () => SavingsProductType.flexisave,
    );

    switch (type) {
      case SavingsProductType.flexisave:
        return FlexiSaveProduct.fromFirestore(data, id);
      case SavingsProductType.goalPot:
        return GoalPotProduct.fromFirestore(data, id);
      case SavingsProductType.vault:
        return VaultProduct.fromFirestore(data, id);
      case SavingsProductType.smartsave:
        return SmartSaveProduct.fromFirestore(data, id);
      case SavingsProductType.savvydollar:
        return SavvyDollarProduct.fromFirestore(data, id);
      case SavingsProductType.goldnest:
        return GoldNestProduct.fromFirestore(data, id);
      case SavingsProductType.groupGoal:
        return GroupGoalProduct.fromFirestore(data, id);
      case SavingsProductType.autoround:
        return AutoRoundProduct.fromFirestore(data, id);
      case SavingsProductType.challenge:
        return ChallengeSaveProduct.fromFirestore(data, id);
      case SavingsProductType.mudarabah:
        return MudarabahProduct.fromFirestore(data, id);
    }
  }
}

/// Savings Product Types (visual-first: each has unique color/icon)
enum SavingsProductType {
  flexisave,      // Blue - instant access
  goalPot,        // Green - goal tracking
  vault,          // Orange - locked savings
  smartsave,      // Purple - automated
  savvydollar,    // Emerald - USD savings
  goldnest,       // Gold - gold savings
  groupGoal,      // Purple - collaborative
  autoround,      // Teal - rounding
  challenge,      // Red - gamified
  mudarabah,      // Teal - ethical
}

/// Product Status
enum SavingsProductStatus {
  active,
  locked,
  matured,
  closed,
}

/// Visual Summary for UI (minimal text, maximum visual)
class SavingsProductSummary {
  final String productName;
  final SavingsProductType type; // Use type for icon lookup
  final Color color; // Product-specific color
  final double balance;
  final double? targetAmount;
  final double? progress; // 0.0 to 1.0 for goals
  final String? statusText; // Minimal, 1-2 words max
  final DateTime? nextActionDate;

  SavingsProductSummary({
    required this.productName,
    required this.type,
    required this.color,
    required this.balance,
    this.targetAmount,
    this.progress,
    this.statusText,
    this.nextActionDate,
  });
}

/// FlexiSave Product (Instant Access)
class FlexiSaveProduct extends SavingsProduct {
  FlexiSaveProduct({
    required super.id,
    required super.userId,
    required super.balance,
    super.interestRate = 0.03, // 3% APY
    required super.createdAt,
    super.metadata,
  }) : super(type: SavingsProductType.flexisave);

  @override
  Future<void> deposit(double amount) async {
    // Implementation in service
  }

  @override
  Future<void> withdraw(double amount) async {
    // Implementation in service
  }

  @override
  Future<double> calculateInterest() async {
    return balance * (interestRate / 365) * 30; // Monthly interest
  }

  @override
  SavingsProductSummary getSummary() {
    return SavingsProductSummary(
      productName: 'FlexiSave',
      type: SavingsProductType.flexisave,
      color: const Color(0xFF4A90E2), // Blue
      balance: balance,
      statusText: 'Instant',
    );
  }

  @override
  Map<String, dynamic> toFirestoreMap() {
    return {
      'userId': userId,
      'productType': type.name,
      'productId': id,
      'balance': balance,
      'currency': 'NGN',
      'interestRate': interestRate,
      'status': status.name,
      'metadata': metadata,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastUpdated': Timestamp.now(),
    };
  }

  factory FlexiSaveProduct.fromFirestore(Map<String, dynamic> data, String id) {
    return FlexiSaveProduct(
      id: id,
      userId: data['userId'] as String,
      balance: (data['balance'] as num).toDouble(),
      interestRate: (data['interestRate'] as num?)?.toDouble() ?? 0.03,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      metadata: Map<String, dynamic>.from(data['metadata'] as Map? ?? {}),
    );
  }
}

/// Goal Pot Product (extends existing Goal model)
class GoalPotProduct extends SavingsProduct {
  final double targetAmount;
  final DateTime targetDate;
  final String goalName;

  GoalPotProduct({
    required super.id,
    required super.userId,
    required super.balance,
    required this.targetAmount,
    required this.targetDate,
    required this.goalName,
    super.interestRate = 0.0,
    required super.createdAt,
    super.metadata,
  }) : super(type: SavingsProductType.goalPot);

  double get progress => targetAmount > 0 ? (balance / targetAmount).clamp(0.0, 1.0) : 0.0;

  @override
  Future<void> deposit(double amount) async {
    // Implementation in service
  }

  @override
  Future<void> withdraw(double amount) async {
    // Implementation in service
  }

  @override
  Future<double> calculateInterest() async => 0.0;

  @override
  SavingsProductSummary getSummary() {
    return SavingsProductSummary(
      productName: goalName,
      type: SavingsProductType.goalPot,
      color: const Color(0xFF50C878), // Green
      balance: balance,
      targetAmount: targetAmount,
      progress: progress,
      statusText: '${(progress * 100).toStringAsFixed(0)}%',
    );
  }

  @override
  Map<String, dynamic> toFirestoreMap() {
    return {
      'userId': userId,
      'productType': type.name,
      'productId': id,
      'balance': balance,
      'currency': 'NGN',
      'interestRate': interestRate,
      'status': status.name,
      'metadata': {
        ...metadata,
        'targetAmount': targetAmount,
        'targetDate': Timestamp.fromDate(targetDate),
        'goalName': goalName,
      },
      'createdAt': Timestamp.fromDate(createdAt),
      'lastUpdated': Timestamp.now(),
    };
  }

  factory GoalPotProduct.fromFirestore(Map<String, dynamic> data, String id) {
    final meta = Map<String, dynamic>.from(data['metadata'] as Map? ?? {});
    return GoalPotProduct(
      id: id,
      userId: data['userId'] as String,
      balance: (data['balance'] as num).toDouble(),
      targetAmount: (meta['targetAmount'] as num?)?.toDouble() ?? 0.0,
      targetDate: (meta['targetDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      goalName: meta['goalName'] as String? ?? 'Goal',
      interestRate: (data['interestRate'] as num?)?.toDouble() ?? 0.0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      metadata: meta,
    );
  }
}

/// Vault Product (Locked Savings)
class VaultProduct extends SavingsProduct {
  final int lockDurationDays;
  final double earlyBreakPenalty; // Percentage

  VaultProduct({
    required super.id,
    required super.userId,
    required super.balance,
    required this.lockDurationDays,
    this.earlyBreakPenalty = 0.02, // 2%
    super.interestRate,
    required super.createdAt,
    super.maturityDate,
    super.metadata,
  }) : super(
          type: SavingsProductType.vault,
          status: maturityDate != null && DateTime.now().isBefore(maturityDate!)
              ? SavingsProductStatus.locked
              : SavingsProductStatus.active,
        );

  double get calculatedInterestRate {
    // Higher yield for longer lock periods
    if (lockDurationDays >= 360) return 0.12; // 12% APY
    if (lockDurationDays >= 180) return 0.10; // 10% APY
    if (lockDurationDays >= 90) return 0.08;  // 8% APY
    if (lockDurationDays >= 60) return 0.06;  // 6% APY
    return 0.05; // 5% APY for 30 days
  }

  @override
  Future<void> deposit(double amount) async {
    // Implementation in service
  }

  @override
  Future<void> withdraw(double amount) async {
    // Implementation in service - check lock status
  }

  @override
  Future<double> calculateInterest() async {
    final rate = calculatedInterestRate;
    return balance * (rate / 365) * lockDurationDays;
  }

  @override
  SavingsProductSummary getSummary() {
    return SavingsProductSummary(
      productName: 'Vault',
      type: SavingsProductType.vault,
      color: const Color(0xFFFFB347), // Orange
      balance: balance,
      statusText: status == SavingsProductStatus.locked ? 'Locked' : 'Active',
      nextActionDate: maturityDate,
    );
  }

  @override
  Map<String, dynamic> toFirestoreMap() {
    return {
      'userId': userId,
      'productType': type.name,
      'productId': id,
      'balance': balance,
      'currency': 'NGN',
      'interestRate': calculatedInterestRate,
      'status': status.name,
      'metadata': {
        ...metadata,
        'lockDurationDays': lockDurationDays,
        'earlyBreakPenalty': earlyBreakPenalty,
      },
      'createdAt': Timestamp.fromDate(createdAt),
      'maturityDate': maturityDate != null ? Timestamp.fromDate(maturityDate!) : null,
      'lastUpdated': Timestamp.now(),
    };
  }

  factory VaultProduct.fromFirestore(Map<String, dynamic> data, String id) {
    final meta = Map<String, dynamic>.from(data['metadata'] as Map? ?? {});
    final interestRateValue = (data['interestRate'] as num?)?.toDouble();
    return VaultProduct(
      id: id,
      userId: data['userId'] as String,
      balance: (data['balance'] as num).toDouble(),
      lockDurationDays: meta['lockDurationDays'] as int? ?? 30,
      earlyBreakPenalty: (meta['earlyBreakPenalty'] as num?)?.toDouble() ?? 0.02,
      interestRate: interestRateValue ?? 0.0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      maturityDate: (data['maturityDate'] as Timestamp?)?.toDate(),
      metadata: meta,
    );
  }
}

/// Additional savings product classes
/// These products have basic implementations with full Firestore support
/// Advanced business logic (automation, FX rates, gold prices) can be added incrementally
class SmartSaveProduct extends SavingsProduct {
  SmartSaveProduct({required super.id, required super.userId, required super.balance, required super.createdAt, super.metadata})
      : super(type: SavingsProductType.smartsave, interestRate: 0.0);
  @override Future<void> deposit(double amount) async {}
  @override Future<void> withdraw(double amount) async {}
  @override Future<double> calculateInterest() async => 0.0;
  @override SavingsProductSummary getSummary() => SavingsProductSummary(productName: 'SmartSave', type: SavingsProductType.smartsave, color: const Color(0xFF9B59B6), balance: balance);
  @override Map<String, dynamic> toFirestoreMap() => {'userId': userId, 'productType': type.name, 'productId': id, 'balance': balance, 'currency': 'NGN', 'status': status.name, 'metadata': metadata, 'createdAt': Timestamp.fromDate(createdAt), 'lastUpdated': Timestamp.now()};
  factory SmartSaveProduct.fromFirestore(Map<String, dynamic> data, String id) => SmartSaveProduct(id: id, userId: data['userId'] as String, balance: (data['balance'] as num).toDouble(), createdAt: (data['createdAt'] as Timestamp).toDate(), metadata: Map<String, dynamic>.from(data['metadata'] as Map? ?? {}));
}

class SavvyDollarProduct extends SavingsProduct {
  SavvyDollarProduct({required super.id, required super.userId, required super.balance, required super.createdAt, super.metadata})
      : super(type: SavingsProductType.savvydollar, interestRate: 0.0);
  @override Future<void> deposit(double amount) async {}
  @override Future<void> withdraw(double amount) async {}
  @override Future<double> calculateInterest() async => 0.0;
  @override SavingsProductSummary getSummary() => SavingsProductSummary(productName: 'SavvyDollar', type: SavingsProductType.savvydollar, color: const Color(0xFF2ECC71), balance: balance);
  @override Map<String, dynamic> toFirestoreMap() => {'userId': userId, 'productType': type.name, 'productId': id, 'balance': balance, 'currency': 'USD', 'status': status.name, 'metadata': metadata, 'createdAt': Timestamp.fromDate(createdAt), 'lastUpdated': Timestamp.now()};
  factory SavvyDollarProduct.fromFirestore(Map<String, dynamic> data, String id) => SavvyDollarProduct(id: id, userId: data['userId'] as String, balance: (data['balance'] as num).toDouble(), createdAt: (data['createdAt'] as Timestamp).toDate(), metadata: Map<String, dynamic>.from(data['metadata'] as Map? ?? {}));
}

class GoldNestProduct extends SavingsProduct {
  GoldNestProduct({required super.id, required super.userId, required super.balance, required super.createdAt, super.metadata})
      : super(type: SavingsProductType.goldnest, interestRate: 0.0);
  @override Future<void> deposit(double amount) async {}
  @override Future<void> withdraw(double amount) async {}
  @override Future<double> calculateInterest() async => 0.0;
  @override SavingsProductSummary getSummary() => SavingsProductSummary(productName: 'GoldNest', type: SavingsProductType.goldnest, color: const Color(0xFFFFD700), balance: balance);
  @override Map<String, dynamic> toFirestoreMap() => {'userId': userId, 'productType': type.name, 'productId': id, 'balance': balance, 'currency': 'XAU', 'status': status.name, 'metadata': metadata, 'createdAt': Timestamp.fromDate(createdAt), 'lastUpdated': Timestamp.now()};
  factory GoldNestProduct.fromFirestore(Map<String, dynamic> data, String id) => GoldNestProduct(id: id, userId: data['userId'] as String, balance: (data['balance'] as num).toDouble(), createdAt: (data['createdAt'] as Timestamp).toDate(), metadata: Map<String, dynamic>.from(data['metadata'] as Map? ?? {}));
}

class GroupGoalProduct extends SavingsProduct {
  GroupGoalProduct({required super.id, required super.userId, required super.balance, required super.createdAt, super.metadata})
      : super(type: SavingsProductType.groupGoal, interestRate: 0.0);
  @override Future<void> deposit(double amount) async {}
  @override Future<void> withdraw(double amount) async {}
  @override Future<double> calculateInterest() async => 0.0;
  @override SavingsProductSummary getSummary() => SavingsProductSummary(productName: 'Group Goal', type: SavingsProductType.groupGoal, color: const Color(0xFF9B59B6), balance: balance);
  @override Map<String, dynamic> toFirestoreMap() => {'userId': userId, 'productType': type.name, 'productId': id, 'balance': balance, 'currency': 'NGN', 'status': status.name, 'metadata': metadata, 'createdAt': Timestamp.fromDate(createdAt), 'lastUpdated': Timestamp.now()};
  factory GroupGoalProduct.fromFirestore(Map<String, dynamic> data, String id) => GroupGoalProduct(id: id, userId: data['userId'] as String, balance: (data['balance'] as num).toDouble(), createdAt: (data['createdAt'] as Timestamp).toDate(), metadata: Map<String, dynamic>.from(data['metadata'] as Map? ?? {}));
}

class AutoRoundProduct extends SavingsProduct {
  AutoRoundProduct({required super.id, required super.userId, required super.balance, required super.createdAt, super.metadata})
      : super(type: SavingsProductType.autoround, interestRate: 0.0);
  @override Future<void> deposit(double amount) async {}
  @override Future<void> withdraw(double amount) async {}
  @override Future<double> calculateInterest() async => 0.0;
  @override SavingsProductSummary getSummary() => SavingsProductSummary(productName: 'AutoRound', type: SavingsProductType.autoround, color: const Color(0xFF16A085), balance: balance);
  @override Map<String, dynamic> toFirestoreMap() => {'userId': userId, 'productType': type.name, 'productId': id, 'balance': balance, 'currency': 'NGN', 'status': status.name, 'metadata': metadata, 'createdAt': Timestamp.fromDate(createdAt), 'lastUpdated': Timestamp.now()};
  factory AutoRoundProduct.fromFirestore(Map<String, dynamic> data, String id) => AutoRoundProduct(id: id, userId: data['userId'] as String, balance: (data['balance'] as num).toDouble(), createdAt: (data['createdAt'] as Timestamp).toDate(), metadata: Map<String, dynamic>.from(data['metadata'] as Map? ?? {}));
}

class ChallengeSaveProduct extends SavingsProduct {
  ChallengeSaveProduct({required super.id, required super.userId, required super.balance, required super.createdAt, super.metadata})
      : super(type: SavingsProductType.challenge, interestRate: 0.0);
  @override Future<void> deposit(double amount) async {}
  @override Future<void> withdraw(double amount) async {}
  @override Future<double> calculateInterest() async => 0.0;
  @override SavingsProductSummary getSummary() => SavingsProductSummary(productName: 'Challenge', type: SavingsProductType.challenge, balance: balance, color: const Color(0xFFE74C3C));
  @override Map<String, dynamic> toFirestoreMap() => {'userId': userId, 'productType': type.name, 'productId': id, 'balance': balance, 'currency': 'NGN', 'status': status.name, 'metadata': metadata, 'createdAt': Timestamp.fromDate(createdAt), 'lastUpdated': Timestamp.now()};
  factory ChallengeSaveProduct.fromFirestore(Map<String, dynamic> data, String id) => ChallengeSaveProduct(id: id, userId: data['userId'] as String, balance: (data['balance'] as num).toDouble(), createdAt: (data['createdAt'] as Timestamp).toDate(), metadata: Map<String, dynamic>.from(data['metadata'] as Map? ?? {}));
}

class MudarabahProduct extends SavingsProduct {
  MudarabahProduct({required super.id, required super.userId, required super.balance, required super.createdAt, super.metadata})
      : super(type: SavingsProductType.mudarabah, interestRate: 0.0);
  @override Future<void> deposit(double amount) async {}
  @override Future<void> withdraw(double amount) async {}
  @override Future<double> calculateInterest() async => 0.0;
  @override SavingsProductSummary getSummary() => SavingsProductSummary(productName: 'Mudarabah', type: SavingsProductType.mudarabah, color: const Color(0xFF16A085), balance: balance);
  @override Map<String, dynamic> toFirestoreMap() => {'userId': userId, 'productType': type.name, 'productId': id, 'balance': balance, 'currency': 'NGN', 'status': status.name, 'metadata': metadata, 'createdAt': Timestamp.fromDate(createdAt), 'lastUpdated': Timestamp.now()};
  factory MudarabahProduct.fromFirestore(Map<String, dynamic> data, String id) => MudarabahProduct(id: id, userId: data['userId'] as String, balance: (data['balance'] as num).toDouble(), createdAt: (data['createdAt'] as Timestamp).toDate(), metadata: Map<String, dynamic>.from(data['metadata'] as Map? ?? {}));
}

