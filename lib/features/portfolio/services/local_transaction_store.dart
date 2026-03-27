import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction.dart';

/// Local-first transaction storage so Activity works even without Firestore.
class LocalTransactionStore {
  static const _prefsKey = 'local_transactions_v1';

  Future<List<Transaction>> list({int limit = 200}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      final txs = list.map(TransactionJson.fromJson).toList();
      txs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return txs.take(limit).toList();
    } catch (e) {
      debugPrint('LocalTransactionStore: parse failed: $e');
      return const [];
    }
  }

  Future<void> upsert(Transaction tx) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await list(limit: 1000);
    final next = existing.where((t) => t.id != tx.id).toList()..add(tx);
    next.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final payload = next.map(TransactionJson.toJson).toList();
    await prefs.setString(_prefsKey, jsonEncode(payload));
  }
}

/// JSON helpers (avoid Firestore Timestamp)
class TransactionJson {
  static Map<String, dynamic> toJson(Transaction t) => {
        'id': t.id,
        'userId': t.userId,
        'type': t.type.toString().split('.').last,
        'symbol': t.symbol,
        'name': t.name,
        'shares': t.shares,
        'price': t.price,
        'totalValue': t.totalValue,
        'timestamp': t.timestamp.toIso8601String(),
        'status': t.status.toString().split('.').last,
        'errorMessage': t.errorMessage,
      };

  static Transaction fromJson(Map<String, dynamic> json) => Transaction(
        id: json['id'] as String,
        userId: json['userId'] as String? ?? '',
        type: TransactionType.values.firstWhere(
          (e) => e.toString().split('.').last == (json['type'] as String? ?? 'buy'),
          orElse: () => TransactionType.buy,
        ),
        symbol: (json['symbol'] as String? ?? '').toUpperCase(),
        name: json['name'] as String? ?? (json['symbol'] as String? ?? ''),
        shares: (json['shares'] as num).toInt(),
        price: (json['price'] as num).toDouble(),
        totalValue: (json['totalValue'] as num).toDouble(),
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
        status: TransactionStatus.values.firstWhere(
          (e) => e.toString().split('.').last == (json['status'] as String? ?? 'completed'),
          orElse: () => TransactionStatus.completed,
        ),
        errorMessage: json['errorMessage'] as String?,
      );
}

