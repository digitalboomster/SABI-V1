import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../../../core/services/openai_service.dart';
import '../../../core/services/ai_cache_service.dart';
import '../../../core/errors/app_exceptions.dart';

/// AI Risk Profiling Service
/// Enhances risk profiling with conversational AI that adapts to user responses
class AIRiskProfilingService {
  final OpenAIService _openAIService;
  final AICacheService _cacheService;

  AIRiskProfilingService({
    OpenAIService? openAIService,
    AICacheService? cacheService,
  })  : _openAIService = openAIService ?? OpenAIService(),
        _cacheService = cacheService ?? AICacheService();

  /// Generate next question for conversational flow
  /// Returns null if conversation should be completed
  Future<String?> generateNextQuestion({
    required List<Map<String, String>> conversationHistory,
    double? startingCapital,
  }) async {
    try {
      final capitalContext = startingCapital != null
          ? ' The user has selected a starting capital of ₦${startingCapital.toStringAsFixed(0)}. Consider this when framing questions - larger amounts may indicate more experience or risk tolerance, but don\'t assume. Use it as context, not a determinant.'
          : '';
      
      final systemPrompt = '''You are Bee, a friendly AI investment advisor for Savvy Bee Invest, serving Nigerian investors. Your goal is to assess investment risk tolerance through natural conversation.

Your approach:
- Ask one question at a time
- Keep questions conversational and friendly (1-2 sentences max)
- Cover: investment experience, financial goals, time horizon, risk tolerance, loss aversion
- Use Nigerian context when relevant
- Adapt based on previous answers$capitalContext
- After 5-7 questions, you should have enough information
- If the user asks questions or goes off-topic, answer helpfully but gently steer back to the assessment

Generate the next question to ask, or return "COMPLETE" if you have enough information.''';

      final conversationContext = conversationHistory
          .map((entry) => 'Q: ${entry['question']}\nA: ${entry['answer']}')
          .join('\n\n');

      final userPrompt = conversationContext.isEmpty
          ? 'Start the conversation with the first question about investment experience or financial goals.'
          : '''Previous conversation:
$conversationContext

Generate the next question to continue assessing risk tolerance, or return "COMPLETE" if you have enough information.''';

      final response = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 150,
      );

      final trimmed = response.trim();
      if (trimmed.toUpperCase().contains('COMPLETE') || trimmed.isEmpty) {
        return null;
      }

      return trimmed;
    } catch (e) {
      debugPrint('Error generating next question: $e');
      return null;
    }
  }

  /// Handle user questions flexibly and steer back to assessment
  Future<String?> handleUserQuestion({
    required String userQuestion,
    required List<Map<String, String>> conversationHistory,
    double? startingCapital,
  }) async {
    try {
      final capitalContext = startingCapital != null
          ? ' The user has a starting capital of ₦${startingCapital.toStringAsFixed(0)}.'
          : '';
      
      final systemPrompt = '''You are Bee, a friendly AI investment advisor for Savvy Bee Invest. The user is currently completing a risk assessment, but they've asked a question.

Your approach:
- Answer their question helpfully and briefly (2-3 sentences max)
- Acknowledge their question
- Gently steer the conversation back to the risk assessment
- Be friendly and conversational
- Use Nigerian context when relevant$capitalContext

Example steering phrases:
- "Great question! Now, to help me understand your risk profile better..."
- "I'd be happy to explain more about that after we complete your assessment. For now..."
- "That's an important consideration! Let me ask you this to tailor your portfolio..."''';

      final conversationContext = conversationHistory
          .map((entry) => 'Q: ${entry['question']}\nA: ${entry['answer']}')
          .join('\n\n');

      final userPrompt = '''The user asked: "$userQuestion"

${conversationContext.isNotEmpty ? 'Previous conversation:\n$conversationContext\n\n' : ''}Answer their question helpfully, then gently steer back to the risk assessment with a relevant question.''';

      final response = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.8,
        maxTokens: 200,
      );

      return response.trim();
    } catch (e) {
      debugPrint('Error handling user question: $e');
      // Fallback response
      return 'That\'s a great question! I\'d love to discuss that more after we complete your risk assessment. For now, let me ask you: ${conversationHistory.isEmpty ? "How would you describe your investment experience?" : "What's your primary investment goal?"}';
    }
  }

  /// Generate personalized follow-up question based on previous answers
  Future<String?> generateFollowUpQuestion({
    required RiskQuestion currentQuestion,
    required RiskAnswer selectedAnswer,
    required List<Map<String, String>> conversationHistory, // List of {question, answer}
  }) async {
    try {
      final systemPrompt = '''You are Bee, a friendly AI investment advisor for Savvy Bee Invest, serving Nigerian investors. Your goal is to assess investment risk tolerance through natural conversation.

Your approach:
- Ask clarifying questions when answers are ambiguous
- Detect inconsistencies in responses
- Personalize questions based on previous answers
- Keep questions concise and conversational (1-2 sentences max)
- Use Nigerian context when relevant

Generate a follow-up question ONLY if needed to clarify or dig deeper. If no follow-up is needed, return "NO_FOLLOWUP".''';

      final conversationContext = conversationHistory
          .map((entry) => 'Q: ${entry['question']}\nA: ${entry['answer']}')
          .join('\n\n');

      final userPrompt = '''Current question: "${currentQuestion.question}"
Selected answer: "${selectedAnswer.text}"

Previous conversation:
$conversationContext

Generate a personalized follow-up question that helps clarify the user's risk tolerance, or return "NO_FOLLOWUP" if no clarification is needed.''';

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.7,
        maxTokens: 150,
      );

      final response = aiResponse.trim();
      if (response.toUpperCase() == 'NO_FOLLOWUP' || response.isEmpty) {
        return null;
      }

      return response;
    } catch (e) {
      // If AI fails, return null (no follow-up question)
      return null;
    }
  }

  /// Generate personalized risk profile summary in natural language
  Future<String> generateRiskProfileSummary({
    required RiskProfile riskProfile,
    required List<Map<String, String>> conversationHistory,
  }) async {
    // Generate cache key
    final cacheKey = _cacheService.generateCacheKey(
      prompt: 'risk_profile_summary',
      context: {
        'riskCategory': riskProfile.riskCategory,
        'overallRiskScore': (riskProfile.overallRiskScore * 100).toStringAsFixed(0),
        'biasesCount': riskProfile.detectedBiases.length.toString(),
      },
    );

    // Check cache first
    final cached = await _cacheService.getCachedResponse(cacheKey);
    if (cached != null) {
      return cached;
    }

    try {
      final systemPrompt = '''You are Bee, a friendly AI investment advisor for Savvy Bee Invest, serving Nigerian investors. Your goal is to explain a user's risk profile in a clear, personalized, and encouraging way.

Your tone:
- Friendly and conversational
- Educational and reassuring
- Personalized based on their answers
- Use Nigerian context when relevant

Keep the summary to 3-4 sentences, max 200 words. Connect their answers to their risk profile category.''';

      final conversationContext = conversationHistory
          .map((entry) => 'Q: ${entry['question']}\nA: ${entry['answer']}')
          .join('\n\n');

      final biasesText = riskProfile.detectedBiases.isEmpty
          ? 'No significant behavioral biases detected.'
          : 'Detected biases: ${riskProfile.detectedBiases.join(', ')}';

      final userPrompt = '''Based on this conversation, generate a personalized summary of the user's risk profile:

Conversation:
$conversationContext

Risk Profile Results:
- Category: ${riskProfile.riskCategory}
- Risk Score: ${(riskProfile.overallRiskScore * 100).toStringAsFixed(0)}/100
- $biasesText

Generate a friendly summary that explains what their risk profile means for their investment journey at Savvy Bee Invest.''';

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.8, // Slightly higher for more personalized tone
        maxTokens: 300,
      );

      // Cache the response
      await _cacheService.cacheResponse(cacheKey, aiResponse);

      return aiResponse.trim();
    } catch (e) {
      // Fallback to static summary
      return _generateFallbackSummary(riskProfile);
    }
  }

  /// Analyze sentiment and detect biases from answer text
  Future<List<String>> detectBiasesFromAnswer({
    required String question,
    required String answer,
  }) async {
    try {
      final systemPrompt = '''You are a behavioral finance expert analyzing investor responses for Savvy Bee Invest. Your goal is to detect behavioral biases in investment-related answers.

Common biases to detect:
- Loss Aversion (fear of losses)
- Overconfidence (too much confidence in abilities)
- Present Bias (focusing on short-term over long-term)
- Herding Behavior (following the crowd)
- Confirmation Bias (seeking information that confirms beliefs)

Return ONLY the detected bias names (comma-separated), or "NONE" if no biases are detected.''';

      final userPrompt = '''Question: "$question"
Answer: "$answer"

Detect any behavioral biases in this answer. Return only the bias names (comma-separated) or "NONE".''';

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.6, // Lower for more consistent detection
        maxTokens: 100,
      );

      final response = aiResponse.trim().toUpperCase();
      if (response == 'NONE' || response.isEmpty) {
        return [];
      }

      // Parse comma-separated biases
      return response
          .split(',')
          .map((b) => b.trim())
          .where((b) => b.isNotEmpty)
          .toList();
    } catch (e) {
      // If AI fails, return empty list (biases will be detected by other methods)
      return [];
    }
  }

  /// Generate personalized recommendation based on risk profile
  Future<String> generatePersonalizedRecommendation({
    required RiskProfile riskProfile,
    required List<Map<String, String>> conversationHistory,
  }) async {
    try {
      final systemPrompt = '''You are Bee, a friendly AI investment advisor for Savvy Bee Invest, serving Nigerian investors. Your goal is to provide personalized investment recommendations based on a user's risk profile.

Your tone:
- Encouraging and supportive
- Educational about investment strategies
- Specific to their risk category
- Use Nigerian market context when relevant

Keep recommendations to 2-3 sentences, max 150 words.''';

      final biasesText = riskProfile.detectedBiases.isEmpty
          ? 'No significant behavioral biases.'
          : 'Detected biases: ${riskProfile.detectedBiases.join(', ')}.';

      final userPrompt = '''Generate a personalized investment recommendation for this user:

Risk Profile: ${riskProfile.riskCategory} (${(riskProfile.overallRiskScore * 100).toStringAsFixed(0)}/100)
$biasesText

Provide a recommendation that:
1. Acknowledges their risk profile
2. Suggests suitable investment approach
3. Addresses any detected biases
4. Is encouraging and forward-looking''';

      final aiResponse = await _openAIService.generateChatCompletion(
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.8,
        maxTokens: 250,
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('AI recommendation timed out');
        },
      );

      return aiResponse.trim();
    } catch (e) {
      // Fallback to static recommendation
      debugPrint('⚠️ AI recommendation failed, using fallback: $e');
      return riskProfile.personalizedRecommendation;
    }
  }

  // Fallback methods (static responses if AI fails)

  String _generateFallbackSummary(RiskProfile riskProfile) {
    return '''Based on your answers, you have a ${riskProfile.riskCategory.toLowerCase()} risk profile. This means you ${_getRiskProfileDescription(riskProfile.riskCategory)}. Your investment journey with Savvy Bee Invest will be tailored to match this profile, ensuring your portfolio aligns with your comfort level and long-term goals.''';
  }

  String _getRiskProfileDescription(String category) {
    switch (category.toLowerCase()) {
      case 'conservative':
        return 'prioritize capital preservation and prefer stable, predictable returns';
      case 'moderate':
        return 'seek a balanced approach with steady growth and manageable risk';
      case 'aggressive':
        return 'are comfortable with higher volatility in pursuit of greater returns';
      default:
        return 'have a balanced investment approach';
    }
  }
}

