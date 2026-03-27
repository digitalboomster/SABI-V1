import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/debt_item.dart';

/// Debt Storage Service
/// Local-first storage for debt data using SharedPreferences
class DebtStorageService {
  static const String _debtsKey = 'debt_items';

  /// Save debts
  Future<void> saveDebts(List<DebtItem> debts) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = jsonEncode(debts.map((d) => d.toMap()).toList());
      await prefs.setString(_debtsKey, json);
    } catch (e) {
      throw Exception('Failed to save debts: $e');
    }
  }

  /// Get debts
  Future<List<DebtItem>> getDebts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_debtsKey);
      if (json == null) return [];

      final list = jsonDecode(json) as List;
      return list
          .map((d) => DebtItem.fromMap(d as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Clear all debt data
  Future<void> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_debtsKey);
    } catch (e) {
      // Ignore
    }
  }
}
