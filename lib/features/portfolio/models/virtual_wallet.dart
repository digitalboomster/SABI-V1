import 'package:cloud_firestore/cloud_firestore.dart';

/// Virtual Wallet Model
/// Tracks virtual capital for Investopedia-style simulator
class VirtualWallet {
  final String userId;
  final double availableCash; // Cash available for trading
  final double investedAmount; // Total value of positions
  final double totalValue; // availableCash + investedAmount
  final DateTime lastUpdated;
  final DateTime createdAt;

  VirtualWallet({
    required this.userId,
    required this.availableCash,
    required this.investedAmount,
    required this.totalValue,
    required this.lastUpdated,
    required this.createdAt,
  });

  /// Create initial wallet with starting capital
  factory VirtualWallet.initial(String userId, {double startingCapital = 100000}) {
    final now = DateTime.now();
    return VirtualWallet(
      userId: userId,
      availableCash: startingCapital,
      investedAmount: 0.0,
      totalValue: startingCapital,
      lastUpdated: now,
      createdAt: now,
    );
  }

  /// Create from Firestore data or local cache
  factory VirtualWallet.fromMap(Map<String, dynamic> map) {
    // Handle both Firestore Timestamps and ISO string dates
    DateTime parseDate(dynamic dateValue) {
      if (dateValue is Timestamp) {
        return dateValue.toDate();
      } else if (dateValue is String) {
        return DateTime.parse(dateValue);
      } else if (dateValue is Map && dateValue['_seconds'] != null) {
        // Firestore Timestamp format from JSON
        final seconds = dateValue['_seconds'] as int;
        return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
      }
      return DateTime.now();
    }

    return VirtualWallet(
      userId: map['userId'] as String,
      availableCash: (map['availableCash'] as num).toDouble(),
      investedAmount: (map['investedAmount'] as num).toDouble(),
      totalValue: (map['totalValue'] as num).toDouble(),
      lastUpdated: parseDate(map['lastUpdated']),
      createdAt: parseDate(map['createdAt']),
    );
  }

  /// Convert to Firestore map (for Firestore)
  Map<String, dynamic> toFirestoreMap() {
    return {
      'userId': userId,
      'availableCash': availableCash,
      'investedAmount': investedAmount,
      'totalValue': totalValue,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Convert to JSON map (for local storage)
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'availableCash': availableCash,
      'investedAmount': investedAmount,
      'totalValue': totalValue,
      'lastUpdated': lastUpdated.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Copy with updated values
  VirtualWallet copyWith({
    String? userId,
    double? availableCash,
    double? investedAmount,
    double? totalValue,
    DateTime? lastUpdated,
    DateTime? createdAt,
  }) {
    return VirtualWallet(
      userId: userId ?? this.userId,
      availableCash: availableCash ?? this.availableCash,
      investedAmount: investedAmount ?? this.investedAmount,
      totalValue: totalValue ?? this.totalValue,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

