import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../config/demo_flags.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Watchlist service (Stocks/ETFs)
/// - Uses SharedPreferences as primary persistence (offline + simple)
/// - Optionally syncs to Firestore when authenticated
class WatchlistService {
  static const _prefsKey = 'watchlist_symbols_v1';
  static const _firestoreField = 'symbols';

  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  WatchlistService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = kOfflineDemoMvp ? null : (auth ?? FirebaseAuth.instance),
        _firestore = kOfflineDemoMvp ? null : (firestore ?? FirebaseFirestore.instance);

  String normalizeSymbol(String symbol) => symbol.trim().toUpperCase();

  Future<Set<String>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final list = (jsonDecode(raw) as List).cast<String>();
      return list.map(normalizeSymbol).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> _saveLocal(Set<String> symbols) async {
    final prefs = await SharedPreferences.getInstance();
    final list = symbols.map(normalizeSymbol).toList()..sort();
    await prefs.setString(_prefsKey, jsonEncode(list));
  }

  Future<void> _bestEffortSyncToFirestore(Set<String> symbols) async {
    if (kOfflineDemoMvp) return;
    final auth = _auth;
    final firestore = _firestore;
    if (auth == null || firestore == null) return;
    final uid = auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    try {
      await firestore.collection('users').doc(uid).set(
        {
          'watchlist': {
            _firestoreField: symbols.toList(),
            'updatedAt': FieldValue.serverTimestamp(),
          },
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('WatchlistService: Firestore sync failed: $e');
    }
  }

  Future<bool> isWatched(String symbol) async {
    final all = await getAll();
    return all.contains(normalizeSymbol(symbol));
  }

  /// Toggle and return updated set.
  Future<Set<String>> toggle(String symbol) async {
    final s = normalizeSymbol(symbol);
    final all = await getAll();
    if (all.contains(s)) {
      all.remove(s);
    } else {
      all.add(s);
    }
    await _saveLocal(all);
    await _bestEffortSyncToFirestore(all);
    return all;
  }
}

