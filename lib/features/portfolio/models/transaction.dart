import 'package:cloud_firestore/cloud_firestore.dart';

/// Transaction Model
/// Represents a buy or sell order in the trading simulator
class Transaction {
  final String id;
  final String userId;
  final TransactionType type;
  final String symbol;
  final String name;
  final int shares;
  final double price; // Execution price
  final double totalValue; // shares * price
  final DateTime timestamp;
  final TransactionStatus status;
  final String? errorMessage;

  Transaction({
    required this.id,
    required this.userId,
    required this.type,
    required this.symbol,
    required this.name,
    required this.shares,
    required this.price,
    required this.totalValue,
    required this.timestamp,
    this.status = TransactionStatus.completed,
    this.errorMessage,
  });

  Transaction copyWith({
    String? id,
    String? userId,
    TransactionType? type,
    String? symbol,
    String? name,
    int? shares,
    double? price,
    double? totalValue,
    DateTime? timestamp,
    TransactionStatus? status,
    String? errorMessage,
  }) {
    return Transaction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      symbol: symbol ?? this.symbol,
      name: name ?? this.name,
      shares: shares ?? this.shares,
      price: price ?? this.price,
      totalValue: totalValue ?? this.totalValue,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  factory Transaction.fromFirestore(Map<String, dynamic> data, String id) {
    return Transaction(
      id: id,
      userId: data['userId'] as String,
      type: TransactionType.values.firstWhere(
        (e) => e.toString().split('.').last == data['type'],
        orElse: () => TransactionType.buy,
      ),
      symbol: data['symbol'] as String,
      name: data['name'] as String? ?? data['symbol'] as String,
      shares: data['shares'] as int,
      price: (data['price'] as num).toDouble(),
      totalValue: (data['totalValue'] as num).toDouble(),
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      status: TransactionStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => TransactionStatus.completed,
      ),
      errorMessage: data['errorMessage'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'type': type.toString().split('.').last,
      'symbol': symbol,
      'name': name,
      'shares': shares,
      'price': price,
      'totalValue': totalValue,
      'timestamp': Timestamp.fromDate(timestamp),
      'status': status.toString().split('.').last,
      if (errorMessage != null) 'errorMessage': errorMessage,
    };
  }
}

enum TransactionType {
  buy,
  sell,
}

enum TransactionStatus {
  pending,
  processing, // For T+1 settlement
  completed,
  failed,
}

/// Trade Result Model
/// Result of executing a buy or sell order
class TradeResult {
  final bool success;
  final Transaction? transaction;
  final String? errorMessage;
  final double? newCashBalance;
  final double? newPortfolioValue;

  TradeResult({
    required this.success,
    this.transaction,
    this.errorMessage,
    this.newCashBalance,
    this.newPortfolioValue,
  });

  factory TradeResult.success({
    required Transaction transaction,
    required double newCashBalance,
    required double newPortfolioValue,
  }) {
    return TradeResult(
      success: true,
      transaction: transaction,
      newCashBalance: newCashBalance,
      newPortfolioValue: newPortfolioValue,
    );
  }

  factory TradeResult.failure(String errorMessage) {
    return TradeResult(
      success: false,
      errorMessage: errorMessage,
    );
  }
}
