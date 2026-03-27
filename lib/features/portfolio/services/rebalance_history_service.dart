import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/rebalance_event.dart';

/// Rebalance History Service
/// Manages rebalance event storage and retrieval (local-first with Firestore sync)
class RebalanceHistoryService {
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;
  static const String _localStorageKey = 'rebalance_history';

  FirebaseFirestore get _firebaseFirestore {
    try {
      _firestore ??= FirebaseFirestore.instance;
      return _firestore!;
    } catch (e) {
      throw Exception('Firebase is not initialized. Please restart the app.');
    }
  }

  FirebaseAuth get _firebaseAuth {
    try {
      _auth ??= FirebaseAuth.instance;
      return _auth!;
    } catch (e) {
      throw Exception('Firebase is not initialized. Please restart the app.');
    }
  }

  String get _userId => _firebaseAuth.currentUser?.uid ?? '';

  CollectionReference get _rebalanceCollection {
    if (_userId.isEmpty) {
      throw Exception('User must be authenticated to save rebalance history');
    }
    return _firebaseFirestore
        .collection('users')
        .doc(_userId)
        .collection('rebalance_events');
  }

  /// Save rebalance event (local-first, then sync to Firestore)
  Future<void> saveRebalanceEvent(RebalanceEvent event) async {
    try {
      // Save locally first
      await _saveLocally(event);

      // Sync to Firestore (non-blocking)
      try {
        await _rebalanceCollection.doc(event.id).set(event.toMap());
      } catch (e) {
        debugPrint('⚠️ Failed to sync rebalance event to Firestore: $e');
        // Continue - local storage is primary
      }
    } catch (e) {
      debugPrint('❌ Failed to save rebalance event: $e');
      rethrow;
    }
  }

  /// Get rebalance history (local-first, fallback to Firestore)
  Future<List<RebalanceEvent>> getRebalanceHistory({
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
  }) async {
    try {
      // Try local first
      final localEvents = await _loadLocally();
      if (localEvents.isNotEmpty) {
        var filtered = localEvents;

        // Apply date filters
        if (startDate != null) {
          filtered = filtered
              .where((e) => e.timestamp.isAfter(startDate) || e.timestamp.isAtSameMomentAs(startDate))
              .toList();
        }
        if (endDate != null) {
          filtered = filtered
              .where((e) => e.timestamp.isBefore(endDate) || e.timestamp.isAtSameMomentAs(endDate))
              .toList();
        }

        // Sort by timestamp (newest first)
        filtered.sort((a, b) => b.timestamp.compareTo(a.timestamp));

        // Apply limit
        if (limit != null && limit > 0) {
          filtered = filtered.take(limit).toList();
        }

        return filtered;
      }

      // Fallback to Firestore
      Query query = _rebalanceCollection.orderBy('timestamp', descending: true);

      if (startDate != null) {
        query = query.where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }

      if (endDate != null) {
        query = query.where('timestamp',
            isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      if (limit != null && limit > 0) {
        query = query.limit(limit);
      }

      final snapshot = await query.get();
      final events = snapshot.docs
          .map((doc) => RebalanceEvent.fromMap(
              doc.data() as Map<String, dynamic>))
          .toList();

      // Cache locally
      if (events.isNotEmpty) {
        await _saveAllLocally(events);
      }

      return events;
    } catch (e) {
      debugPrint('⚠️ Failed to load rebalance history: $e');
      // Return empty list on error
      return [];
    }
  }

  /// Save event locally
  Future<void> _saveLocally(RebalanceEvent event) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final events = await _loadLocally();
      events.insert(0, event); // Add to beginning (newest first)

      // Keep only last 50 events locally
      final trimmed = events.take(50).toList();

      final json = jsonEncode(trimmed.map((e) => e.toMap()).toList());
      await prefs.setString(_localStorageKey, json);
    } catch (e) {
      debugPrint('⚠️ Failed to save rebalance event locally: $e');
    }
  }

  /// Save all events locally
  Future<void> _saveAllLocally(List<RebalanceEvent> events) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = jsonEncode(events.map((e) => e.toMap()).toList());
      await prefs.setString(_localStorageKey, json);
    } catch (e) {
      debugPrint('⚠️ Failed to save rebalance events locally: $e');
    }
  }

  /// Load events from local storage
  Future<List<RebalanceEvent>> _loadLocally() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_localStorageKey);
      if (json == null) return [];

      final list = jsonDecode(json) as List;
      return list
          .map((e) => RebalanceEvent.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('⚠️ Failed to load rebalance events locally: $e');
      return [];
    }
  }

  /// Clear all rebalance history
  Future<void> clearHistory() async {
    try {
      // Clear local
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_localStorageKey);

      // Clear Firestore
      if (_userId.isNotEmpty) {
        final snapshot = await _rebalanceCollection.get();
        final batch = _firebaseFirestore.batch();
        for (final doc in snapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    } catch (e) {
      debugPrint('⚠️ Failed to clear rebalance history: $e');
    }
  }
}
