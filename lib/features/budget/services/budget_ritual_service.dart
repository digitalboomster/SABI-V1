import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/budget_ritual.dart';
import '../services/budget_storage_service.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';

/// Budget Ritual Service
/// Manages scheduled check-ins and AI-generated reflections
class BudgetRitualService {
  final BudgetStorageService _budgetStorage = BudgetStorageService();
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;
  static const String _ritualsKey = 'budget_rituals';

  /// Get all active rituals
  Future<List<BudgetRitual>> getRituals() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ritualsJson = prefs.getString(_ritualsKey);
      if (ritualsJson == null) return [];

      final List<dynamic> ritualsList = jsonDecode(ritualsJson);
      return ritualsList
          .map((r) => BudgetRitual.fromMap(r as Map<String, dynamic>))
          .where((r) => r.isActive)
          .toList();
    } catch (e) {
      debugPrint('Error getting rituals: $e');
      return [];
    }
  }

  /// Create a new ritual
  Future<BudgetRitual> createRitual({
    required BudgetRitualType type,
    required int scheduledDay,
  }) async {
    final ritual = BudgetRitual(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      scheduledDay: scheduledDay,
      createdAt: DateTime.now(),
    );

    final rituals = await getRituals();
    rituals.add(ritual);
    await _saveRituals(rituals);

    return ritual;
  }

  /// Complete a ritual check-in
  Future<RitualCheckInResult> completeCheckIn(BudgetRitual ritual) async {
    try {
      // Get budget context for AI
      final envelopes = await _budgetStorage.getEnvelopes();
      final obligations = await _budgetStorage.getObligations();

      // Generate AI summary and insights
      final prompt = _buildCheckInPrompt(
        ritual: ritual,
        envelopeCount: envelopes.length,
        obligationCount: obligations.length,
      );

      final aiResponse = await _aiService.generateResponse(
        useCase: AIUseCase.conversational,
        systemPrompt: 'You are a helpful budget coach providing weekly/monthly reflections. Be encouraging, specific, and actionable.',
        userMessage: prompt,
        temperature: 0.7,
        maxTokens: 500,
      );

      // Parse AI response (simple extraction)
      final insights = _extractInsights(aiResponse);
      final suggestions = _extractSuggestions(aiResponse);

      final result = RitualCheckInResult(
        summary: aiResponse,
        insights: insights,
        suggestions: suggestions,
        completedAt: DateTime.now(),
      );

      // Update ritual with completion
      final rituals = await getRituals();
      final index = rituals.indexWhere((r) => r.id == ritual.id);
      if (index != -1) {
        final updatedHistory = List<DateTime>.from(ritual.completionHistory)
          ..add(DateTime.now());
        rituals[index] = ritual.copyWith(completionHistory: updatedHistory);
        await _saveRituals(rituals);
      }

      return result;
    } catch (e) {
      debugPrint('Error completing check-in: $e');
      // Return fallback result
      return RitualCheckInResult(
        summary: 'Check-in completed. Keep up the good work!',
        insights: [],
        suggestions: [],
        completedAt: DateTime.now(),
      );
    }
  }

  /// Build prompt for AI check-in
  String _buildCheckInPrompt({
    required BudgetRitual ritual,
    required int envelopeCount,
    required int obligationCount,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('Generate a ${ritual.type.name} budget check-in reflection:');
    buffer.writeln('\nContext:');
    buffer.writeln('- Ritual type: ${ritual.type.name}');
    buffer.writeln('- Completion streak: ${ritual.completionStreak}');
    buffer.writeln('- Active envelopes: $envelopeCount');
    buffer.writeln('- Obligations: $obligationCount');
    buffer.writeln('\nProvide:');
    buffer.writeln('1. A brief summary of progress');
    buffer.writeln('2. 2-3 specific insights about spending patterns');
    buffer.writeln('3. 2-3 actionable suggestions for improvement');
    buffer.writeln('\nBe encouraging and specific.');
    return buffer.toString();
  }

  /// Extract insights from AI response
  List<String> _extractInsights(String response) {
    // Simple extraction - look for numbered lists or bullet points
    final lines = response.split('\n');
    final insights = <String>[];
    
    for (final line in lines) {
      if (line.trim().startsWith(RegExp(r'[0-9]+\.|[-•]'))) {
        final insight = line.trim().replaceFirst(RegExp(r'^[0-9]+\.\s*|^[-•]\s*'), '');
        if (insight.isNotEmpty && insights.length < 3) {
          insights.add(insight);
        }
      }
    }
    
    return insights;
  }

  /// Extract suggestions from AI response
  List<String> _extractSuggestions(String response) {
    // Similar to insights extraction
    return _extractInsights(response);
  }

  /// Save rituals to local storage
  Future<void> _saveRituals(List<BudgetRitual> rituals) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ritualsJson = jsonEncode(rituals.map((r) => r.toMap()).toList());
      await prefs.setString(_ritualsKey, ritualsJson);
    } catch (e) {
      debugPrint('Error saving rituals: $e');
    }
  }

  /// Delete a ritual
  Future<void> deleteRitual(String ritualId) async {
    final rituals = await getRituals();
    rituals.removeWhere((r) => r.id == ritualId);
    await _saveRituals(rituals);
  }

  /// Get rituals that are due
  Future<List<BudgetRitual>> getDueRituals() async {
    final rituals = await getRituals();
    return rituals.where((r) => r.isDue).toList();
  }
}
