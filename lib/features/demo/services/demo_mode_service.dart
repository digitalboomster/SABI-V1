import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/demo_scenario.dart';
import '../data/scenarios.dart' show getAllScenarios;

/// Demo Mode Service
/// Manages demo scenarios for presentations and testing
class DemoModeService {
  static const String _demoModeKey = 'demo_mode_enabled';
  static const String _currentScenarioKey = 'current_scenario_id';
  static const String _scenarioDateKey = 'scenario_current_date';

  /// Check if demo mode is enabled
  Future<bool> isDemoModeEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_demoModeKey) ?? false;
    } catch (e) {
      debugPrint('Error checking demo mode: $e');
      return false;
    }
  }

  /// Enable demo mode
  Future<void> enableDemoMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_demoModeKey, true);
    } catch (e) {
      debugPrint('Error enabling demo mode: $e');
      rethrow;
    }
  }

  /// Disable demo mode
  Future<void> disableDemoMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_demoModeKey, false);
      await prefs.remove(_currentScenarioKey);
      await prefs.remove(_scenarioDateKey);
    } catch (e) {
      debugPrint('Error disabling demo mode: $e');
      rethrow;
    }
  }

  /// Get current scenario
  Future<DemoScenario?> getCurrentScenario() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final scenarioId = prefs.getString(_currentScenarioKey);
      if (scenarioId == null) return null;

      // Load scenario from scenarios data
      final allScenarios = getAvailableScenarios();
      return allScenarios.firstWhere(
        (s) => s.id == scenarioId,
        orElse: () => allScenarios.first,
      );
    } catch (e) {
      debugPrint('Error getting current scenario: $e');
      return null;
    }
  }

  /// Set current scenario
  Future<void> setCurrentScenario(String scenarioId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_currentScenarioKey, scenarioId);
    } catch (e) {
      debugPrint('Error setting current scenario: $e');
      rethrow;
    }
  }

  /// Get all available scenarios
  List<DemoScenario> getAvailableScenarios() {
    return getAllScenarios();
  }

  /// Load scenario data
  /// Returns scenario data ready to be loaded into the app
  Future<Map<String, dynamic>> loadScenarioData(String scenarioId) async {
    final allScenarios = getAvailableScenarios();
    final scenario = allScenarios.firstWhere(
      (s) => s.id == scenarioId,
      orElse: () => allScenarios.first,
    );

    return {
      'user': scenario.userData,
      'portfolio': scenario.portfolioData,
      'goals': scenario.goalsData,
      'savings': scenario.savingsData,
      'market': scenario.marketData,
      'transactions': scenario.transactionHistory ?? {},
    };
  }

  /// Time travel - set current date in scenario
  Future<void> setScenarioDate(DateTime date) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_scenarioDateKey, date.toIso8601String());
    } catch (e) {
      debugPrint('Error setting scenario date: $e');
      rethrow;
    }
  }

  /// Get current scenario date
  Future<DateTime?> getScenarioDate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dateString = prefs.getString(_scenarioDateKey);
      if (dateString == null) return null;
      return DateTime.parse(dateString);
    } catch (e) {
      debugPrint('Error getting scenario date: $e');
      return null;
    }
  }

  /// Reset scenario to start
  Future<void> resetScenario() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_scenarioDateKey);
      // Reload scenario data
      final scenarioId = prefs.getString(_currentScenarioKey);
      if (scenarioId != null) {
        await loadScenarioData(scenarioId);
      }
    } catch (e) {
      debugPrint('Error resetting scenario: $e');
      rethrow;
    }
  }

  /// Get scenario progress (days elapsed)
  Future<int> getScenarioProgress() async {
    try {
      final scenario = await getCurrentScenario();
      if (scenario == null) return 0;

      final currentDate = await getScenarioDate();
      final effectiveDate = currentDate ?? DateTime.now();
      return effectiveDate.difference(scenario.scenarioStartDate).inDays;
    } catch (e) {
      debugPrint('Error getting scenario progress: $e');
      return 0;
    }
  }
}
