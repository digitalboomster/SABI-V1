import 'package:flutter/foundation.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';
import '../models/goal.dart';

/// Life-to-Goal Translation Engine
/// Uses conversational AI to translate vague life goals into concrete financial targets
class LifeToGoalTranslationService {
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;

  /// Translate a life intention into a concrete goal
  /// Example: "I want to relocate" → Goal with estimated cost, timeline, phases
  Future<TranslatedGoal> translateIntention(String intention) async {
    try {
      final systemPrompt = '''You are a financial planning assistant for Savvy Bee Invest, a Nigerian investment platform.
Your role is to translate vague life intentions into concrete financial goals with:
- Estimated cost (in Nigerian Naira)
- Realistic timeline
- Required monthly contributions
- Phases/milestones if applicable

Be realistic and consider Nigerian context (inflation, currency, local costs).
Respond in JSON format:
{
  "title": "Clear goal title",
  "estimatedCost": 0.0,
  "timelineMonths": 0,
  "monthlyContribution": 0.0,
  "phases": ["phase1", "phase2"],
  "rationale": "Why this estimate"
}''';

      final userPrompt = '''User intention: "$intention"

Translate this into a concrete financial goal. Consider:
- Nigerian market context
- Inflation (assume 15-20% annually)
- Realistic timelines
- Breaking down into phases if it's a large goal

Provide a detailed breakdown.''';

      final response = await _aiService.generateResponse(
        useCase: AIUseCase.conversational,
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 300,
      );

      // Parse response (simplified - in production would use proper JSON parsing)
      return _parseTranslationResponse(response, intention);
    } catch (e) {
      debugPrint('⚠️ Failed to translate intention: $e');
      // Return default translation
      return TranslatedGoal(
        title: intention,
        estimatedCost: 0.0,
        timelineMonths: 12,
        monthlyContribution: 0.0,
        phases: [],
        rationale: 'Unable to generate detailed estimate. Please provide more details.',
      );
    }
  }

  /// Parse AI response into TranslatedGoal
  TranslatedGoal _parseTranslationResponse(String response, String originalIntention) {
    // Simplified parsing - in production would use proper JSON parsing
    // For MVP, extract key information from text response
    
    // Try to extract numbers
    final costMatch = RegExp(r'[₦]?([\d,]+)').firstMatch(response);
    final cost = costMatch != null
        ? double.tryParse(costMatch.group(1)?.replaceAll(',', '') ?? '0') ?? 0.0
        : 0.0;

    final monthsMatch = RegExp(r'(\d+)\s*(?:months?|years?)').firstMatch(response);
    final months = monthsMatch != null
        ? int.tryParse(monthsMatch.group(1) ?? '12') ?? 12
        : 12;

    final monthly = cost > 0 && months > 0 ? cost / months : 0.0;

    return TranslatedGoal(
      title: originalIntention,
      estimatedCost: cost > 0 ? cost : 100000.0, // Default if not found
      timelineMonths: months,
      monthlyContribution: monthly,
      phases: [],
      rationale: response,
    );
  }
}

/// Translated Goal
class TranslatedGoal {
  final String title;
  final double estimatedCost;
  final int timelineMonths;
  final double monthlyContribution;
  final List<String> phases;
  final String rationale;

  TranslatedGoal({
    required this.title,
    required this.estimatedCost,
    required this.timelineMonths,
    required this.monthlyContribution,
    required this.phases,
    required this.rationale,
  });
}
