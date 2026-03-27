import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PriceAlert {
  final String symbol;
  final double targetPrice;
  final bool isAbove; // true => alert when price >= target, false => <=
  final DateTime createdAt;

  PriceAlert({
    required this.symbol,
    required this.targetPrice,
    required this.isAbove,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'targetPrice': targetPrice,
        'isAbove': isAbove,
        'createdAt': createdAt.toIso8601String(),
      };

  static PriceAlert fromJson(Map<String, dynamic> json) => PriceAlert(
        symbol: (json['symbol'] as String).toUpperCase(),
        targetPrice: (json['targetPrice'] as num).toDouble(),
        isAbove: json['isAbove'] as bool? ?? true,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Local-only price alerts (MVP).
/// A background notifier can be added later; for now we store and surface them.
class PriceAlertService {
  static const _prefsKey = 'price_alerts_v1';

  String normalizeSymbol(String symbol) => symbol.trim().toUpperCase();

  Future<List<PriceAlert>> list() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      return list.map(PriceAlert.fromJson).toList();
    } catch (e) {
      debugPrint('PriceAlertService: failed to parse alerts: $e');
      return const [];
    }
  }

  Future<void> _save(List<PriceAlert> alerts) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = alerts.map((a) => a.toJson()).toList();
    await prefs.setString(_prefsKey, jsonEncode(payload));
  }

  Future<void> upsert(PriceAlert alert) async {
    final all = (await list()).toList();
    final sym = normalizeSymbol(alert.symbol);
    all.removeWhere((a) => normalizeSymbol(a.symbol) == sym);
    all.add(alert);
    await _save(all);
  }

  Future<void> remove(String symbol) async {
    final all = (await list()).toList();
    final sym = normalizeSymbol(symbol);
    all.removeWhere((a) => normalizeSymbol(a.symbol) == sym);
    await _save(all);
  }

  Future<PriceAlert?> getFor(String symbol) async {
    final sym = normalizeSymbol(symbol);
    final all = await list();
    for (final a in all) {
      if (normalizeSymbol(a.symbol) == sym) return a;
    }
    return null;
  }
}

