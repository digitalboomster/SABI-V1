import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Lightweight caching layer backed by Hive
/// Used for market data (quotes + history) and other offline-first needs
class CacheService {
  static final CacheService _instance = CacheService._internal();
  factory CacheService() => _instance;
  CacheService._internal();

  static const _marketBoxName = 'market_cache';
  static const _historyBoxName = 'history_cache';

  Box<dynamic>? _marketBox;
  Box<dynamic>? _historyBox;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    await Hive.initFlutter();
    _marketBox = await Hive.openBox<dynamic>(_marketBoxName);
    _historyBox = await Hive.openBox<dynamic>(_historyBoxName);
    _initialized = true;
  }

  Future<void> saveQuote(String symbol, Map<String, dynamic> json) async {
    if (!_initialized) return;
    final entry = CacheEntry(data: json);
    await _marketBox?.put(symbol, entry.toMap());
  }

  Future<CacheEntry?> getQuote(String symbol) async {
    if (!_initialized) return null;
    final raw = _marketBox?.get(symbol);
    if (raw == null) return null;
    return CacheEntry.fromRaw(raw);
  }

  Future<void> saveHistory(String key, List<Map<String, dynamic>> history) async {
    if (!_initialized) return;
    final entry = CacheEntry(data: history);
    await _historyBox?.put(key, entry.toMap());
  }

  Future<CacheEntry?> getHistory(String key) async {
    if (!_initialized) return null;
    final raw = _historyBox?.get(key);
    if (raw == null) return null;
    return CacheEntry.fromRaw(raw);
  }
}

class CacheEntry {
  final dynamic data;
  final DateTime timestamp;

  CacheEntry({
    required this.data,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'data': data,
        'timestamp': timestamp.toIso8601String(),
      };

  static CacheEntry? fromRaw(dynamic raw) {
    if (raw is! Map) return null;
    try {
      final map = Map<String, dynamic>.from(raw as Map);
      return CacheEntry(
        data: map['data'],
        timestamp: DateTime.tryParse(map['timestamp'] as String? ?? '') ?? DateTime.now(),
      );
    } catch (e) {
      debugPrint('CacheEntry parse error: $e');
      return null;
    }
  }
}

