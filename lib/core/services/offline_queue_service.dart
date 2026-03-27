import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../errors/app_exceptions.dart';

/// Offline queue operation
class QueuedOperation {
  final String id;
  final String type;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final int retryCount;

  QueuedOperation({
    required this.id,
    required this.type,
    required this.data,
    DateTime? createdAt,
    this.retryCount = 0,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'data': data,
        'createdAt': createdAt.toIso8601String(),
        'retryCount': retryCount,
      };

  factory QueuedOperation.fromJson(Map<String, dynamic> json) =>
      QueuedOperation(
        id: json['id'] as String,
        type: json['type'] as String,
        data: json['data'] as Map<String, dynamic>,
        createdAt: DateTime.parse(json['createdAt'] as String),
        retryCount: json['retryCount'] as int? ?? 0,
      );
}

/// Offline Queue Service - Manages operations when offline
class OfflineQueueService {
  static const String _queueKey = 'offline_queue';
  static const int _maxRetries = 3;

  /// Queue an operation for later execution
  Future<void> queueOperation({
    required String type,
    required Map<String, dynamic> data,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queueJson = prefs.getStringList(_queueKey) ?? [];

      final operation = QueuedOperation(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: type,
        data: data,
      );

      queueJson.add(jsonEncode(operation.toJson()));
      await prefs.setStringList(_queueKey, queueJson);
    } catch (e) {
      throw AppError('Failed to queue operation: ${e.toString()}');
    }
  }

  /// Get all queued operations
  Future<List<QueuedOperation>> getQueuedOperations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queueJson = prefs.getStringList(_queueKey) ?? [];

      return queueJson
          .map((json) => QueuedOperation.fromJson(jsonDecode(json)))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Remove operation from queue
  Future<void> removeOperation(String operationId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queueJson = prefs.getStringList(_queueKey) ?? [];

      queueJson.removeWhere((json) {
        final operation = QueuedOperation.fromJson(jsonDecode(json));
        return operation.id == operationId;
      });

      await prefs.setStringList(_queueKey, queueJson);
    } catch (e) {
      // Ignore errors when removing
    }
  }

  /// Increment retry count for an operation
  Future<void> incrementRetryCount(String operationId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queueJson = prefs.getStringList(_queueKey) ?? [];
      final updatedQueue = <String>[];

      for (final json in queueJson) {
        final operation = QueuedOperation.fromJson(jsonDecode(json));
        if (operation.id == operationId) {
          if (operation.retryCount < _maxRetries) {
            final updatedOperation = QueuedOperation(
              id: operation.id,
              type: operation.type,
              data: operation.data,
              createdAt: operation.createdAt,
              retryCount: operation.retryCount + 1,
            );
            updatedQueue.add(jsonEncode(updatedOperation.toJson()));
          }
          // If max retries reached, don't add it back (drops operation)
        } else {
          updatedQueue.add(json);
        }
      }

      await prefs.setStringList(_queueKey, updatedQueue);
    } catch (e) {
      // Ignore errors
    }
  }

  /// Clear all queued operations
  Future<void> clearQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_queueKey);
    } catch (e) {
      // Ignore errors
    }
  }

  /// Process queued operations (call when back online)
  Future<void> processQueue(
    Future<void> Function(QueuedOperation) processor,
  ) async {
    final operations = await getQueuedOperations();

    for (final operation in operations) {
      try {
        await processor(operation);
        await removeOperation(operation.id);
      } catch (e) {
        // Increment retry count or drop if max retries reached
        await incrementRetryCount(operation.id);
      }
    }
  }

  /// Get queue size
  Future<int> getQueueSize() async {
    final operations = await getQueuedOperations();
    return operations.length;
  }
}

