import 'package:flutter/foundation.dart';
import '../models/budget_envelope.dart';
import '../services/budget_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Dynamic Envelope Service
/// Tracks spending velocity and warns about acceleration
class DynamicEnvelopeService {
  final BudgetStorageService _budgetStorage = BudgetStorageService();

  /// Track spending velocity for an envelope
  Future<void> recordSpending({
    required String envelopeId,
    required double amount,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'envelope_spending_$envelopeId';
      
      // Get spending history
      final historyJson = prefs.getString(key);
      final history = historyJson != null
          ? (jsonDecode(historyJson) as List).map((e) => SpendingRecord.fromMap(e as Map<String, dynamic>)).toList()
          : <SpendingRecord>[];

      // Add new record
      history.add(SpendingRecord(
        amount: amount,
        timestamp: DateTime.now(),
      ));

      // Keep only last 30 days
      final cutoff = DateTime.now().subtract(const Duration(days: 30));
      history.removeWhere((r) => r.timestamp.isBefore(cutoff));

      // Save
      await prefs.setString(key, jsonEncode(history.map((r) => r.toMap()).toList()));
    } catch (e) {
      debugPrint('⚠️ Failed to record spending: $e');
    }
  }

  /// Calculate spending velocity for an envelope
  Future<SpendingVelocity> calculateVelocity(String envelopeId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'envelope_spending_$envelopeId';
      
      final historyJson = prefs.getString(key);
      if (historyJson == null) {
        return SpendingVelocity(
          envelopeId: envelopeId,
          currentRate: 0.0,
          averageRate: 0.0,
          acceleration: 0.0,
          isAccelerating: false,
        );
      }

      final history = (jsonDecode(historyJson) as List)
          .map((e) => SpendingRecord.fromMap(e as Map<String, dynamic>))
          .toList();

      if (history.isEmpty) {
        return SpendingVelocity(
          envelopeId: envelopeId,
          currentRate: 0.0,
          averageRate: 0.0,
          acceleration: 0.0,
          isAccelerating: false,
        );
      }

      // Calculate current rate (last 7 days)
      final recent = history.where((r) => 
        r.timestamp.isAfter(DateTime.now().subtract(const Duration(days: 7)))
      ).toList();
      final currentRate = recent.fold<double>(0.0, (sum, r) => sum + r.amount) / 7;

      // Calculate average rate (last 30 days)
      final averageRate = history.fold<double>(0.0, (sum, r) => sum + r.amount) / 30;

      // Calculate acceleration
      final acceleration = averageRate > 0 ? (currentRate / averageRate) : 0.0;
      final isAccelerating = acceleration > 1.5; // 150% of normal rate

      return SpendingVelocity(
        envelopeId: envelopeId,
        currentRate: currentRate,
        averageRate: averageRate,
        acceleration: acceleration,
        isAccelerating: isAccelerating,
      );
    } catch (e) {
      debugPrint('⚠️ Failed to calculate velocity: $e');
      return SpendingVelocity(
        envelopeId: envelopeId,
        currentRate: 0.0,
        averageRate: 0.0,
        acceleration: 0.0,
        isAccelerating: false,
      );
    }
  }

  /// Get velocity warnings for all envelopes
  Future<List<VelocityWarning>> getWarnings() async {
    try {
      final envelopes = await _budgetStorage.getEnvelopes();
      final warnings = <VelocityWarning>[];

      for (final envelope in envelopes) {
        final velocity = await calculateVelocity(envelope.id);
        if (velocity.isAccelerating) {
          warnings.add(VelocityWarning(
            envelope: envelope,
            velocity: velocity,
            message: 'Spending in ${envelope.name} is ${((velocity.acceleration - 1) * 100).toStringAsFixed(0)}% faster than normal. Consider increasing allocation or reducing spending.',
          ));
        }
      }

      return warnings;
    } catch (e) {
      debugPrint('⚠️ Failed to get warnings: $e');
      return [];
    }
  }
}

/// Spending Record
class SpendingRecord {
  final double amount;
  final DateTime timestamp;

  SpendingRecord({
    required this.amount,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'amount': amount,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory SpendingRecord.fromMap(Map<String, dynamic> map) {
    return SpendingRecord(
      amount: (map['amount'] as num).toDouble(),
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }
}

/// Spending Velocity
class SpendingVelocity {
  final String envelopeId;
  final double currentRate; // Daily spending rate (last 7 days)
  final double averageRate; // Daily spending rate (last 30 days)
  final double acceleration; // currentRate / averageRate
  final bool isAccelerating;

  SpendingVelocity({
    required this.envelopeId,
    required this.currentRate,
    required this.averageRate,
    required this.acceleration,
    required this.isAccelerating,
  });
}

/// Velocity Warning
class VelocityWarning {
  final BudgetEnvelope envelope;
  final SpendingVelocity velocity;
  final String message;

  VelocityWarning({
    required this.envelope,
    required this.velocity,
    required this.message,
  });
}
