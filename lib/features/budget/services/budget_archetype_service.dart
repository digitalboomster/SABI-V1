import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/budget_archetype.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';

/// Budget Archetype Service
/// AI-powered classification of user's financial persona
class BudgetArchetypeService {
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;
  static const String _archetypeKey = 'budget_archetype';

  /// Classify user's budget archetype using AI
  /// Analyzes income patterns, obligations, and user responses
  Future<BudgetArchetype> classifyArchetype({
    required List<String> responses, // User's answers to archetype questions
    List<Map<String, dynamic>>? transactionHistory, // Optional transaction analysis
    int? obligationCount,
    double? monthlyIncome,
  }) async {
    try {
      // Build classification prompt
      final prompt = _buildClassificationPrompt(
        responses: responses,
        transactionHistory: transactionHistory,
        obligationCount: obligationCount,
        monthlyIncome: monthlyIncome,
      );

      // Get AI classification
      final aiResponse = await _aiService.generateResponse(
        useCase: AIUseCase.fastAnalysis,
        systemPrompt: 'You are a financial AI classifying users into budget archetypes. Respond with ONLY one word: fixedIncomePlanner, variableIncomeOptimizer, obligationHeavySupporter, or hybrid.',
        userMessage: prompt,
        temperature: 0.3,
        maxTokens: 20,
      );

      // Parse AI response
      final archetypeString = aiResponse.trim().toLowerCase();
      BudgetArchetype? archetype;

      if (archetypeString.contains('fixed') || archetypeString.contains('planner')) {
        archetype = BudgetArchetype.fixedIncomePlanner;
      } else if (archetypeString.contains('variable') || archetypeString.contains('optimizer')) {
        archetype = BudgetArchetype.variableIncomeOptimizer;
      } else if (archetypeString.contains('obligation') || archetypeString.contains('supporter')) {
        archetype = BudgetArchetype.obligationHeavySupporter;
      } else {
        archetype = BudgetArchetype.hybrid;
      }

      // Save archetype
      await saveArchetype(archetype);

      return archetype;
    } catch (e) {
      debugPrint('Error classifying archetype: $e');
      // Fallback to hybrid if AI fails
      final fallback = BudgetArchetype.hybrid;
      await saveArchetype(fallback);
      return fallback;
    }
  }

  /// Build classification prompt for AI
  String _buildClassificationPrompt({
    required List<String> responses,
    List<Map<String, dynamic>>? transactionHistory,
    int? obligationCount,
    double? monthlyIncome,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('Classify this user into a budget archetype based on:');
    buffer.writeln('\nUser Responses:');
    for (int i = 0; i < responses.length; i++) {
      buffer.writeln('Q${i + 1}: ${responses[i]}');
    }

    if (obligationCount != null) {
      buffer.writeln('\nObligations: $obligationCount recurring obligations');
    }

    if (monthlyIncome != null) {
      buffer.writeln('\nMonthly Income: ₦${monthlyIncome.toStringAsFixed(0)}');
    }

    if (transactionHistory != null && transactionHistory.isNotEmpty) {
      buffer.writeln('\nTransaction Patterns:');
      buffer.writeln('- Total transactions: ${transactionHistory.length}');
      // Analyze income regularity
      final incomeTransactions = transactionHistory
          .where((t) => (t['type'] == 'credit' || t['type'] == 'deposit'))
          .toList();
      if (incomeTransactions.length >= 3) {
        buffer.writeln('- Income appears ${_analyzeRegularity(incomeTransactions)}');
      }
    }

    buffer.writeln('\nRespond with: fixedIncomePlanner, variableIncomeOptimizer, obligationHeavySupporter, or hybrid');
    return buffer.toString();
  }

  /// Analyze income regularity from transactions
  String _analyzeRegularity(List<Map<String, dynamic>> transactions) {
    // Simple heuristic: check if amounts are similar and dates are regular
    if (transactions.length < 3) return 'irregular';
    
    final amounts = transactions.map((t) => (t['amount'] as num).toDouble()).toList();
    final avgAmount = amounts.reduce((a, b) => a + b) / amounts.length;
    final variance = amounts.map((a) => (a - avgAmount).abs()).reduce((a, b) => a + b) / amounts.length;
    
    // If variance is less than 20% of average, consider it regular
    if (variance / avgAmount < 0.2) {
      return 'regular';
    }
    return 'irregular';
  }

  /// Save archetype to local storage
  Future<void> saveArchetype(BudgetArchetype archetype) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_archetypeKey, archetype.name);
    } catch (e) {
      debugPrint('Error saving archetype: $e');
    }
  }

  /// Get saved archetype
  Future<BudgetArchetype?> getSavedArchetype() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final archetypeString = prefs.getString(_archetypeKey);
      if (archetypeString == null) return null;
      
      return BudgetArchetype.values.firstWhere(
        (a) => a.name == archetypeString,
        orElse: () => BudgetArchetype.hybrid,
      );
    } catch (e) {
      debugPrint('Error getting saved archetype: $e');
      return null;
    }
  }

  /// Clear saved archetype (for testing/reset)
  Future<void> clearArchetype() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_archetypeKey);
    } catch (e) {
      debugPrint('Error clearing archetype: $e');
    }
  }
}
