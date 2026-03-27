import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/budget_envelope.dart';
import '../models/budget_obligation.dart';

/// Budget Storage Service
/// Local-first storage for budget data using SharedPreferences
class BudgetStorageService {
  static const String _envelopesKey = 'budget_envelopes';
  static const String _obligationsKey = 'budget_obligations';

  /// Save envelopes
  Future<void> saveEnvelopes(List<BudgetEnvelope> envelopes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = jsonEncode(envelopes.map((e) => e.toMap()).toList());
      await prefs.setString(_envelopesKey, json);
    } catch (e) {
      throw Exception('Failed to save envelopes: $e');
    }
  }

  /// Get envelopes
  Future<List<BudgetEnvelope>> getEnvelopes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_envelopesKey);
      if (json == null) return [];

      final list = jsonDecode(json) as List;
      return list
          .map((e) => BudgetEnvelope.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Save obligations
  Future<void> saveObligations(List<BudgetObligation> obligations) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = jsonEncode(obligations.map((o) => o.toMap()).toList());
      await prefs.setString(_obligationsKey, json);
    } catch (e) {
      throw Exception('Failed to save obligations: $e');
    }
  }

  /// Get obligations
  Future<List<BudgetObligation>> getObligations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_obligationsKey);
      if (json == null) return [];

      final list = jsonDecode(json) as List;
      return list
          .map((o) => BudgetObligation.fromMap(o as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Clear all budget data
  Future<void> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_envelopesKey);
      await prefs.remove(_obligationsKey);
    } catch (e) {
      // Ignore
    }
  }
}
