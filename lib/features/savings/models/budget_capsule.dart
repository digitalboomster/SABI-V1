import 'package:cloud_firestore/cloud_firestore.dart';

/// Budget Capsule Model
/// Themed locked savings with Nahl as guardian
class BudgetCapsule {
  final String id;
  final String userId;
  final String name;
  final String theme;
  final String emoji;
  final double targetAmount;
  final double currentAmount;
  final DateTime lockDate;
  final DateTime unlockDate;
  final bool isLocked;
  final String? guardianMessage; // Nahl's playful message
  final DateTime createdAt;
  final DateTime? lastUpdated;

  BudgetCapsule({
    required this.id,
    required this.userId,
    required this.name,
    required this.theme,
    required this.emoji,
    required this.targetAmount,
    required this.currentAmount,
    required this.lockDate,
    required this.unlockDate,
    required this.isLocked,
    this.guardianMessage,
    required this.createdAt,
    this.lastUpdated,
  });

  double get progress => currentAmount / targetAmount;
  bool get isComplete => currentAmount >= targetAmount;
  int get daysRemaining => unlockDate.difference(DateTime.now()).inDays;

  Map<String, dynamic> toFirestoreMap() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'theme': theme,
      'emoji': emoji,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'lockDate': Timestamp.fromDate(lockDate),
      'unlockDate': Timestamp.fromDate(unlockDate),
      'isLocked': isLocked,
      'guardianMessage': guardianMessage,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastUpdated': lastUpdated != null ? Timestamp.fromDate(lastUpdated!) : null,
    };
  }

  factory BudgetCapsule.fromFirestore(Map<String, dynamic> data, String id) {
    return BudgetCapsule(
      id: id,
      userId: data['userId'] as String,
      name: data['name'] as String,
      theme: data['theme'] as String,
      emoji: data['emoji'] as String,
      targetAmount: (data['targetAmount'] as num).toDouble(),
      currentAmount: (data['currentAmount'] as num).toDouble(),
      lockDate: (data['lockDate'] as Timestamp).toDate(),
      unlockDate: (data['unlockDate'] as Timestamp).toDate(),
      isLocked: data['isLocked'] as bool? ?? true,
      guardianMessage: data['guardianMessage'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      lastUpdated: data['lastUpdated'] != null
          ? (data['lastUpdated'] as Timestamp).toDate()
          : null,
    );
  }

  BudgetCapsule copyWith({
    String? id,
    String? userId,
    String? name,
    String? theme,
    String? emoji,
    double? targetAmount,
    double? currentAmount,
    DateTime? lockDate,
    DateTime? unlockDate,
    bool? isLocked,
    String? guardianMessage,
    DateTime? createdAt,
    DateTime? lastUpdated,
  }) {
    return BudgetCapsule(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      theme: theme ?? this.theme,
      emoji: emoji ?? this.emoji,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      lockDate: lockDate ?? this.lockDate,
      unlockDate: unlockDate ?? this.unlockDate,
      isLocked: isLocked ?? this.isLocked,
      guardianMessage: guardianMessage ?? this.guardianMessage,
      createdAt: createdAt ?? this.createdAt,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

/// Predefined capsule themes
class CapsuleThemes {
  static const List<CapsuleTheme> all = [
    CapsuleTheme(
      name: 'Vacation',
      emoji: '✈️',
      color: 0xFF4A90E2,
      messages: [
        'Your vacation fund is safe with me! 🐝',
        'Every naira brings you closer to paradise!',
        'I\'m guarding your travel dreams!',
      ],
    ),
    CapsuleTheme(
      name: 'Emergency',
      emoji: '🆘',
      color: 0xFFE74C3C,
      messages: [
        'Your safety net is locked and secure!',
        'I\'m protecting your emergency fund!',
        'This is your financial shield!',
      ],
    ),
    CapsuleTheme(
      name: 'Gadget',
      emoji: '📱',
      color: 0xFF9B59B6,
      messages: [
        'Your new gadget is waiting!',
        'I\'m saving for your tech dreams!',
        'Almost there! Keep going!',
      ],
    ),
    CapsuleTheme(
      name: 'Wedding',
      emoji: '💍',
      color: 0xFFFF69B4,
      messages: [
        'Your special day fund is protected!',
        'Love is worth saving for!',
        'I\'m guarding your wedding dreams!',
      ],
    ),
    CapsuleTheme(
      name: 'Education',
      emoji: '🎓',
      color: 0xFF3498DB,
      messages: [
        'Your future is locked in!',
        'Knowledge is the best investment!',
        'I\'m saving for your education!',
      ],
    ),
  ];
}

class CapsuleTheme {
  final String name;
  final String emoji;
  final int color;
  final List<String> messages;

  const CapsuleTheme({
    required this.name,
    required this.emoji,
    required this.color,
    required this.messages,
  });
}

