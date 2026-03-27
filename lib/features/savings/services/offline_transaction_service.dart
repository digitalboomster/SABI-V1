import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../../core/interfaces/savings_repository.dart';

/// Offline Transaction Service
/// Queues transactions when offline and reconciles when back online
class OfflineTransactionService {
  final ISavingsRepository _repository;
  final Connectivity _connectivity = Connectivity();
  static const String _queueKey = 'offline_transaction_queue';

  OfflineTransactionService(this._repository);

  /// Check if device is online
  Future<bool> isOnline() async {
    final result = await _connectivity.checkConnectivity();
    return result != ConnectivityResult.none;
  }

  /// Queue transaction for later processing
  Future<void> queueTransaction(QueuedTransaction transaction) async {
    final prefs = await SharedPreferences.getInstance();
    final queue = await getQueuedTransactions();
    queue.add(transaction);
    
    final json = queue.map((t) => t.toJson()).toList();
    await prefs.setString(_queueKey, jsonEncode(json));
    
    debugPrint('Transaction queued: ${transaction.id}');
  }

  /// Get all queued transactions
  Future<List<QueuedTransaction>> getQueuedTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_queueKey);
    
    if (jsonString == null) return [];
    
    try {
      final json = jsonDecode(jsonString) as List;
      return json.map((j) => QueuedTransaction.fromJson(j)).toList();
    } catch (e) {
      debugPrint('Error reading queued transactions: $e');
      return [];
    }
  }

  /// Process queued transactions when back online
  Future<void> processQueuedTransactions() async {
    if (!await isOnline()) {
      debugPrint('Still offline, cannot process queue');
      return;
    }

    final queue = await getQueuedTransactions();
    if (queue.isEmpty) return;

    debugPrint('Processing ${queue.length} queued transactions...');

    final processed = <String>[];
    
    for (final transaction in queue) {
      try {
        switch (transaction.type) {
          case 'deposit':
            await _repository.depositToProduct(
              transaction.productId,
              transaction.amount,
              intent: transaction.intent,
              emotionalTag: transaction.emotionalTag,
              category: transaction.category,
            );
            break;
          case 'withdraw':
            await _repository.withdrawFromProduct(
              transaction.productId,
              transaction.amount,
              intent: transaction.intent,
            );
            break;
          case 'transfer':
            await _repository.transferBetweenProducts(
              transaction.productId,
              transaction.targetProductId!,
              transaction.amount,
            );
            break;
        }
        
        processed.add(transaction.id);
        debugPrint('Processed transaction: ${transaction.id}');
      } catch (e) {
        debugPrint('Error processing transaction ${transaction.id}: $e');
        // Keep failed transactions in queue for retry
      }
    }

    // Remove processed transactions from queue
    if (processed.isNotEmpty) {
      final remaining = queue.where((t) => !processed.contains(t.id)).toList();
      final prefs = await SharedPreferences.getInstance();
      
      if (remaining.isEmpty) {
        await prefs.remove(_queueKey);
      } else {
        final json = remaining.map((t) => t.toJson()).toList();
        await prefs.setString(_queueKey, jsonEncode(json));
      }
    }
  }

  /// Remove transaction from queue
  Future<void> removeQueuedTransaction(String transactionId) async {
    final queue = await getQueuedTransactions();
    final remaining = queue.where((t) => t.id != transactionId).toList();
    
    final prefs = await SharedPreferences.getInstance();
    if (remaining.isEmpty) {
      await prefs.remove(_queueKey);
    } else {
      final json = remaining.map((t) => t.toJson()).toList();
      await prefs.setString(_queueKey, jsonEncode(json));
    }
  }

  /// Clear all queued transactions
  Future<void> clearQueue() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_queueKey);
  }
}

class QueuedTransaction {
  final String id;
  final String type; // deposit, withdraw, transfer
  final String productId;
  final String? targetProductId; // For transfers
  final double amount;
  final String? intent;
  final String? emotionalTag;
  final String? category;
  final DateTime queuedAt;

  QueuedTransaction({
    required this.id,
    required this.type,
    required this.productId,
    this.targetProductId,
    required this.amount,
    this.intent,
    this.emotionalTag,
    this.category,
    required this.queuedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'productId': productId,
      'targetProductId': targetProductId,
      'amount': amount,
      'intent': intent,
      'emotionalTag': emotionalTag,
      'category': category,
      'queuedAt': queuedAt.toIso8601String(),
    };
  }

  factory QueuedTransaction.fromJson(Map<String, dynamic> json) {
    return QueuedTransaction(
      id: json['id'] as String,
      type: json['type'] as String,
      productId: json['productId'] as String,
      targetProductId: json['targetProductId'] as String?,
      amount: (json['amount'] as num).toDouble(),
      intent: json['intent'] as String?,
      emotionalTag: json['emotionalTag'] as String?,
      category: json['category'] as String?,
      queuedAt: DateTime.parse(json['queuedAt'] as String),
    );
  }
}

