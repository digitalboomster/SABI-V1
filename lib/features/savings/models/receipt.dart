import 'package:cloud_firestore/cloud_firestore.dart';

/// Transaction Receipt Model
/// Rich metadata storage for every transaction
class Receipt {
  final String id;
  final String userId;
  final String transactionId;
  final String productId;
  final double amount;
  final String currency;
  final String type; // deposit, withdraw, transfer
  final String? merchant;
  final String? category;
  final String? intent;
  final String? emotionalTag;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;
  final String? imageUrl; // Receipt image if available
  final String? location; // Transaction location if available
  final DateTime createdAt;

  Receipt({
    required this.id,
    required this.userId,
    required this.transactionId,
    required this.productId,
    required this.amount,
    required this.currency,
    required this.type,
    this.merchant,
    this.category,
    this.intent,
    this.emotionalTag,
    required this.timestamp,
    this.metadata = const {},
    this.imageUrl,
    this.location,
    required this.createdAt,
  });

  Map<String, dynamic> toFirestoreMap() {
    return {
      'id': id,
      'userId': userId,
      'transactionId': transactionId,
      'productId': productId,
      'amount': amount,
      'currency': currency,
      'type': type,
      'merchant': merchant,
      'category': category,
      'intent': intent,
      'emotionalTag': emotionalTag,
      'timestamp': Timestamp.fromDate(timestamp),
      'metadata': metadata,
      'imageUrl': imageUrl,
      'location': location,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory Receipt.fromFirestore(Map<String, dynamic> data, String id) {
    return Receipt(
      id: id,
      userId: data['userId'] as String,
      transactionId: data['transactionId'] as String,
      productId: data['productId'] as String,
      amount: (data['amount'] as num).toDouble(),
      currency: data['currency'] as String,
      type: data['type'] as String,
      merchant: data['merchant'] as String?,
      category: data['category'] as String?,
      intent: data['intent'] as String?,
      emotionalTag: data['emotionalTag'] as String?,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      metadata: Map<String, dynamic>.from(data['metadata'] as Map? ?? {}),
      imageUrl: data['imageUrl'] as String?,
      location: data['location'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Receipt copyWith({
    String? id,
    String? userId,
    String? transactionId,
    String? productId,
    double? amount,
    String? currency,
    String? type,
    String? merchant,
    String? category,
    String? intent,
    String? emotionalTag,
    DateTime? timestamp,
    Map<String, dynamic>? metadata,
    String? imageUrl,
    String? location,
    DateTime? createdAt,
  }) {
    return Receipt(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      transactionId: transactionId ?? this.transactionId,
      productId: productId ?? this.productId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      type: type ?? this.type,
      merchant: merchant ?? this.merchant,
      category: category ?? this.category,
      intent: intent ?? this.intent,
      emotionalTag: emotionalTag ?? this.emotionalTag,
      timestamp: timestamp ?? this.timestamp,
      metadata: metadata ?? this.metadata,
      imageUrl: imageUrl ?? this.imageUrl,
      location: location ?? this.location,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

