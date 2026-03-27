import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/risk_question.dart';
import 'ai_risk_profiling_service.dart';
import '../../../core/services/backend_api_service.dart';

/// Service for AI Risk Profiling
/// Handles branching questions, sentiment analysis, and risk calculation
/// Now enhanced with AI for personalized recommendations
class RiskProfilingService {
  static final RiskProfilingService _instance = RiskProfilingService._internal();
  factory RiskProfilingService() => _instance;
  RiskProfilingService._internal();

  final Map<String, int> _answers = {};
  final List<String> _answerHistory = [];
  final Map<String, String> _questionAnswerMap = {}; // questionId -> answerId
  final List<String> _detectedBiases = [];
  final AIRiskProfilingService _aiService = AIRiskProfilingService();

  /// Get initial question set
  /// Uses industry-standard 0-100 point scoring system
  /// More flexible branching and realistic questions
  List<RiskQuestion> getInitialQuestions() {
    return [
      RiskQuestion(
        id: 'q1',
        question: 'How would you describe your investment experience?',
        type: RiskQuestionType.investmentExperience,
        answers: [
          RiskAnswer(
            id: 'a1_1',
            text: 'This is my first time investing',
            riskScore: 15, // Low risk tolerance for beginners
            nextQuestionId: 'q2',
          ),
          RiskAnswer(
            id: 'a1_2',
            text: 'I\'ve invested before, but I\'m still learning',
            riskScore: 45, // Moderate
            nextQuestionId: 'q3',
          ),
          RiskAnswer(
            id: 'a1_3',
            text: 'I\'m an experienced investor',
            riskScore: 70, // Higher tolerance
            nextQuestionId: 'q4',
          ),
          RiskAnswer(
            id: 'a1_4',
            text: 'I\'m a professional or very experienced investor',
            riskScore: 85, // Very high tolerance
            nextQuestionId: 'q4',
          ),
        ],
      ),
      RiskQuestion(
        id: 'q2',
        question: 'What would you do if your portfolio lost 20% in a month?',
        type: RiskQuestionType.lossAversion,
        answers: [
          RiskAnswer(
            id: 'a2_1',
            text: 'I would panic and sell everything',
            riskScore: 10, // Very low tolerance
            nextQuestionId: 'q5',
            metadata: {'bias': 'panic_selling', 'sentiment': 'fearful'},
          ),
          RiskAnswer(
            id: 'a2_2',
            text: 'I would be concerned but wait it out',
            riskScore: 40, // Moderate tolerance
            nextQuestionId: 'q5',
          ),
          RiskAnswer(
            id: 'a2_3',
            text: 'I would see it as a buying opportunity',
            riskScore: 75, // High tolerance
            nextQuestionId: 'q6',
          ),
          RiskAnswer(
            id: 'a2_4',
            text: 'I would increase my investment significantly',
            riskScore: 90, // Very high tolerance
            nextQuestionId: 'q7',
          ),
        ],
      ),
      RiskQuestion(
        id: 'q3',
        question: 'What\'s your primary investment goal?',
        type: RiskQuestionType.financialGoals,
        answers: [
          RiskAnswer(
            id: 'a3_1',
            text: 'Preserve my capital (safety first)',
            riskScore: 20, // Conservative
            nextQuestionId: 'q5',
          ),
          RiskAnswer(
            id: 'a3_2',
            text: 'Steady growth over time',
            riskScore: 50, // Moderate
            nextQuestionId: 'q6',
          ),
          RiskAnswer(
            id: 'a3_3',
            text: 'Maximize returns (I can handle volatility)',
            riskScore: 80, // Aggressive
            nextQuestionId: 'q7',
          ),
          RiskAnswer(
            id: 'a3_4',
            text: 'Beat the market consistently',
            riskScore: 90, // Very aggressive
            nextQuestionId: 'q7',
          ),
        ],
      ),
      RiskQuestion(
        id: 'q4',
        question: 'How comfortable are you with market volatility?',
        type: RiskQuestionType.marketVolatility,
        answers: [
          RiskAnswer(
            id: 'a4_1',
            text: 'Not comfortable at all',
            riskScore: 15, // Very low
            nextQuestionId: 'q5',
          ),
          RiskAnswer(
            id: 'a4_2',
            text: 'Somewhat comfortable',
            riskScore: 45, // Moderate
            nextQuestionId: 'q6',
          ),
          RiskAnswer(
            id: 'a4_3',
            text: 'Very comfortable - volatility means opportunity',
            riskScore: 80, // High
            nextQuestionId: 'q7',
          ),
          RiskAnswer(
            id: 'a4_4',
            text: 'I actively seek volatile investments',
            riskScore: 95, // Very high
            nextQuestionId: 'q7',
          ),
        ],
      ),
      RiskQuestion(
        id: 'q5',
        question: 'What\'s your investment time horizon?',
        type: RiskQuestionType.timeHorizon,
        answers: [
          RiskAnswer(
            id: 'a5_1',
            text: 'Less than 1 year',
            riskScore: 20, // Short term = lower risk tolerance
            nextQuestionId: null, // End of flow
          ),
          RiskAnswer(
            id: 'a5_2',
            text: '1-3 years',
            riskScore: 40, // Medium term
            nextQuestionId: null,
          ),
          RiskAnswer(
            id: 'a5_3',
            text: '3-5 years',
            riskScore: 60, // Longer term allows more risk
            nextQuestionId: null,
          ),
          RiskAnswer(
            id: 'a5_4',
            text: '5-10 years',
            riskScore: 75, // Long term
            nextQuestionId: null,
          ),
          RiskAnswer(
            id: 'a5_5',
            text: 'More than 10 years',
            riskScore: 85, // Very long term = can take more risk
            nextQuestionId: null,
          ),
        ],
      ),
      RiskQuestion(
        id: 'q6',
        question: 'How important is it to beat market returns?',
        type: RiskQuestionType.riskTolerance,
        answers: [
          RiskAnswer(
            id: 'a6_1',
            text: 'Not important - I prefer stability',
            riskScore: 25, // Conservative
            nextQuestionId: null,
          ),
          RiskAnswer(
            id: 'a6_2',
            text: 'Somewhat important',
            riskScore: 50, // Moderate
            nextQuestionId: null,
          ),
          RiskAnswer(
            id: 'a6_3',
            text: 'Very important - I want to outperform',
            riskScore: 75, // Aggressive
            nextQuestionId: null,
          ),
          RiskAnswer(
            id: 'a6_4',
            text: 'Critical - I need to significantly outperform',
            riskScore: 90, // Very aggressive
            nextQuestionId: null,
          ),
        ],
      ),
      RiskQuestion(
        id: 'q7',
        question: 'How would you react to a market crash (like 2008)?',
        type: RiskQuestionType.behavioralBias,
        answers: [
          RiskAnswer(
            id: 'a7_1',
            text: 'Sell everything to stop losses',
            riskScore: 10, // Very low tolerance
            nextQuestionId: null,
            metadata: {'bias': 'panic_selling', 'sentiment': 'fearful'},
          ),
          RiskAnswer(
            id: 'a7_2',
            text: 'Hold steady and wait for recovery',
            riskScore: 50, // Moderate resilience
            nextQuestionId: null,
          ),
          RiskAnswer(
            id: 'a7_3',
            text: 'Increase my investments (buy the dip)',
            riskScore: 85, // High risk tolerance
            nextQuestionId: null,
            metadata: {'sentiment': 'opportunistic'},
          ),
          RiskAnswer(
            id: 'a7_4',
            text: 'Significantly increase investments (major opportunity)',
            riskScore: 95, // Very high tolerance
            nextQuestionId: null,
            metadata: {'sentiment': 'very_opportunistic'},
          ),
        ],
      ),
    ];
  }

  /// Record answer and detect biases
  void recordAnswer(String questionId, RiskAnswer answer) {
    _answers[questionId] = answer.riskScore;
    _questionAnswerMap[questionId] = answer.id;
    _answerHistory.add(answer.id);

    // Detect biases from answer metadata
    if (answer.metadata != null) {
      if (answer.metadata!['bias'] == 'panic_selling') {
        if (!_detectedBiases.contains('Loss Aversion')) {
          _detectedBiases.add('Loss Aversion');
        }
      }
      if (answer.metadata!['sentiment'] == 'fearful') {
        if (!_detectedBiases.contains('Present Bias')) {
          _detectedBiases.add('Present Bias');
        }
      }
    }
  }

  /// Get next question based on branching logic
  RiskQuestion? getNextQuestion(String currentQuestionId, String answerId, List<RiskQuestion> questions) {
    final currentQuestion = questions.firstWhere((q) => q.id == currentQuestionId);
    final answer = currentQuestion.answers.firstWhere((a) => a.id == answerId);

    if (answer.nextQuestionId == null) {
      return null; // End of flow
    }

    return questions.firstWhere((q) => q.id == answer.nextQuestionId);
  }

  /// Add detected biases (for conversational flow)
  void addDetectedBiases(List<String> biases) {
    for (final bias in biases) {
      if (!_detectedBiases.contains(bias)) {
        _detectedBiases.add(bias);
      }
    }
  }

  /// Calculate risk profile from conversation history (for LLM conversational flow)
  Future<RiskProfile> calculateRiskProfileFromConversation({
    required List<Map<String, String>> conversationHistory,
    String? userId,
    double? startingCapital,
  }) async {
    if (conversationHistory.isEmpty) {
      throw Exception('No conversation history');
    }

    // Try backend API first
    try {
      return await _calculateRiskProfileFromConversationViaBackend(
        conversationHistory,
        userId ?? '',
        startingCapital,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ Backend risk profiling failed, using client-side fallback: $e');
      }
      // Fall back to client-side calculation from conversation
      return _calculateRiskProfileFromConversationClientSide(conversationHistory, startingCapital);
    }
  }

  /// Calculate risk profile from conversation using backend API
  Future<RiskProfile> _calculateRiskProfileFromConversationViaBackend(
    List<Map<String, String>> conversationHistory,
    String userId,
    double? startingCapital,
  ) async {
    final backendApi = BackendApiService();
    
    // Convert conversation history to messages format
    final messages = <Map<String, String>>[];
    final capitalContext = startingCapital != null
        ? ' The user has selected a starting capital of ₦${startingCapital.toStringAsFixed(0)}. Consider this when assessing risk tolerance - it may indicate experience level or investment capacity, but don\'t assume risk tolerance from capital alone.'
        : '';
    messages.add({
      'role': 'system',
      'content': 'You are an empathetic financial coach assessing user risk tolerance through conversation.$capitalContext',
    });
    
    for (final entry in conversationHistory) {
      messages.add({
        'role': 'user',
        'content': 'Q: ${entry['question']}\nA: ${entry['answer']}',
      });
    }
    
    // Call backend API
    final response = await backendApi.createRiskProfile(
      userId: userId,
      messages: messages,
    );
    
    // Parse backend response
    final riskPersona = response['risk_persona'] as String? ?? 'Moderate';
    final score = (response['score'] as int? ?? 50) / 100.0;
    final biases = (response['biases'] as Map<String, dynamic>? ?? {});
    final detectedBiasesList = <String>[];
    
    biases.forEach((key, value) {
      if (value == true) {
        detectedBiasesList.add(key);
      }
    });
    
    // Generate recommendation
    final recommendation = await _aiService.generatePersonalizedRecommendation(
      riskProfile: RiskProfile(
        overallRiskScore: score,
        dimensionScores: {},
        riskCategory: riskPersona,
        detectedBiases: detectedBiasesList,
        personalizedRecommendation: '',
      ),
      conversationHistory: conversationHistory,
    );
    
    return RiskProfile(
      userId: userId.isEmpty ? null : userId,
      overallRiskScore: score,
      dimensionScores: _estimateDimensionScoresFromConversation(conversationHistory),
      riskCategory: riskPersona,
      detectedBiases: detectedBiasesList.isNotEmpty ? detectedBiasesList : _detectedBiases,
      personalizedRecommendation: recommendation,
    );
  }

  /// Calculate risk profile from conversation (client-side fallback)
  RiskProfile _calculateRiskProfileFromConversationClientSide(
    List<Map<String, String>> conversationHistory,
    double? startingCapital,
  ) {
    double estimatedScore = 50.0;
    int aggressiveSignals = 0;
    int conservativeSignals = 0;
    int longHorizonSignals = 0;
    int shortHorizonSignals = 0;

    if (startingCapital != null) {
      if (startingCapital >= 1000000) {
        estimatedScore += 8;
        aggressiveSignals += 1;
      } else if (startingCapital >= 250000) {
        estimatedScore += 4;
      } else if (startingCapital <= 50000) {
        estimatedScore -= 5;
        conservativeSignals += 1;
      }
    }

    for (final entry in conversationHistory) {
      final answer = entry['answer']?.toLowerCase() ?? '';
      final question = entry['question']?.toLowerCase() ?? '';

      if (answer.contains('first time') ||
          answer.contains('beginner') ||
          answer.contains('capital preservation') ||
          answer.contains('safe') ||
          answer.contains('steady income')) {
        conservativeSignals += 2;
        estimatedScore -= 12;
      }

      if (answer.contains('experienced') ||
          answer.contains('professional') ||
          answer.contains('volatility') ||
          answer.contains('buy the dip') ||
          answer.contains('opportunity') ||
          answer.contains('maximize returns')) {
        aggressiveSignals += 2;
        estimatedScore += 15;
      }

      if (answer.contains('panic') ||
          answer.contains('sell everything') ||
          answer.contains('worried')) {
        conservativeSignals += 3;
        estimatedScore -= 18;
        if (!_detectedBiases.contains('Loss Aversion')) {
          _detectedBiases.add('Loss Aversion');
        }
      }

      if (answer.contains('long term') ||
          answer.contains('5 years') ||
          answer.contains('10 years') ||
          answer.contains('retirement')) {
        longHorizonSignals += 2;
        estimatedScore += 10;
      }

      if (answer.contains('short term') ||
          answer.contains('less than 1 year') ||
          answer.contains('quick returns')) {
        shortHorizonSignals += 2;
        estimatedScore -= 10;
      }

      if (question.contains('time horizon')) {
        if (answer.contains('less than') || answer.contains('1 year')) {
          shortHorizonSignals += 2;
          estimatedScore -= 8;
        } else if (answer.contains('5') || answer.contains('10') || answer.contains('long')) {
          longHorizonSignals += 2;
          estimatedScore += 8;
        }
      }
    }

    estimatedScore += (aggressiveSignals * 4);
    estimatedScore -= (conservativeSignals * 4);
    estimatedScore = estimatedScore.clamp(0.0, 100.0) / 100.0;

    String category;
    if (estimatedScore < 0.25) {
      category = 'CapitalPreserver';
    } else if (estimatedScore < 0.5) {
      category = 'Conservative';
    } else if (estimatedScore < 0.7) {
      category = 'Moderate';
    } else if (estimatedScore < 0.85) {
      category = 'Growth';
    } else {
      category = 'HighGrowth';
    }

    return RiskProfile(
      overallRiskScore: estimatedScore,
      dimensionScores: _estimateDimensionScoresFromConversation(
        conversationHistory,
        longHorizonSignals: longHorizonSignals,
        shortHorizonSignals: shortHorizonSignals,
      ),
      riskCategory: category,
      detectedBiases: _detectedBiases,
      personalizedRecommendation: _generateFallbackRecommendation(category),
    );
  }

  /// Estimate dimension scores from conversation
  Map<RiskQuestionType, double> _estimateDimensionScoresFromConversation(
    List<Map<String, String>> conversationHistory, {
    int longHorizonSignals = 0,
    int shortHorizonSignals = 0,
  }) {
    double? experienceScore;
    double? toleranceScore;
    double? goalScore;
    double? biasScore;

    for (final entry in conversationHistory) {
      final answer = entry['answer']?.toLowerCase() ?? '';

      if (experienceScore == null) {
        if (answer.contains('first time') || answer.contains('beginner')) {
          experienceScore = 0.2;
        } else if (answer.contains('professional') || answer.contains('very experienced')) {
          experienceScore = 0.9;
        } else if (answer.contains('experienced')) {
          experienceScore = 0.75;
        }
      }

      if (toleranceScore == null) {
        if (answer.contains('volatility') ||
            answer.contains('buy the dip') ||
            answer.contains('opportunity')) {
          toleranceScore = 0.85;
        } else if (answer.contains('safe') || answer.contains('preserve')) {
          toleranceScore = 0.3;
        }
      }

      if (goalScore == null) {
        if (answer.contains('maximize') || answer.contains('beat the market')) {
          goalScore = 0.8;
        } else if (answer.contains('steady') || answer.contains('income') || answer.contains('safety')) {
          goalScore = 0.35;
        }
      }

      if (answer.contains('panic') || answer.contains('sell everything')) {
        biasScore = 0.2;
      } else if (answer.contains('stay invested') || answer.contains('wait it out')) {
        biasScore = 0.7;
      }
    }

    final horizonScore = longHorizonSignals > shortHorizonSignals
        ? 0.75
        : shortHorizonSignals > longHorizonSignals
            ? 0.35
            : 0.5;

    return {
      RiskQuestionType.investmentExperience: experienceScore ?? 0.5,
      RiskQuestionType.riskTolerance: toleranceScore ?? 0.5,
      RiskQuestionType.timeHorizon: horizonScore,
      RiskQuestionType.financialGoals: goalScore ?? 0.5,
      RiskQuestionType.lossAversion: biasScore ?? 0.5,
      RiskQuestionType.marketVolatility: toleranceScore ?? 0.5,
      RiskQuestionType.investmentKnowledge: experienceScore ?? 0.5,
      RiskQuestionType.behavioralBias: biasScore ?? 0.5,
    };
  }

  String _generateFallbackRecommendation(String category) {
    switch (category) {
      case 'CapitalPreserver':
        return 'You prefer capital preservation and predictable income. We recommend high-grade fixed income, money-market instruments, and small tactical equity exposure for inflation protection.';
      case 'Conservative':
        return 'Based on your responses, a conservative portfolio focusing on capital preservation and stable returns would be most suitable. We recommend a balanced mix of bonds, money market funds, and low-volatility equities.';
      case 'Moderate':
        return 'Your risk profile suggests a moderate approach with balanced growth and stability. We recommend a diversified portfolio with a mix of equities, bonds, and alternative investments.';
      case 'Growth':
        return 'Your risk tolerance indicates you\'re comfortable with higher volatility for greater returns. We recommend a growth-oriented portfolio with significant equity exposure and alternative investments.';
      case 'HighGrowth':
        return 'Your high risk tolerance suggests you can handle significant volatility. We recommend an aggressive growth portfolio with high equity allocation and exposure to emerging markets and alternative assets.';
      default:
        return 'We recommend a balanced portfolio tailored to your risk profile and investment goals.';
    }
  }

  /// Calculate multi-dimensional risk profile (now AI-enhanced via backend)
  Future<RiskProfile> calculateRiskProfile({String? userId}) async {
    if (_answers.isEmpty) {
      throw Exception('No answers recorded');
    }

    // Try backend API first
    try {
      return await _calculateRiskProfileViaBackend(userId ?? '');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ Backend risk profiling failed, using client-side fallback: $e');
      }
      // Fall back to client-side calculation
      return _calculateRiskProfileClientSide();
    }
  }

  /// Calculate risk profile using backend API
  Future<RiskProfile> _calculateRiskProfileViaBackend(String userId) async {
    final backendApi = BackendApiService();
    final questions = getInitialQuestions();
    
    // Convert answers to message format for backend
    final messages = <Map<String, String>>[];
    
    // Add system message
    messages.add({
      'role': 'system',
      'content': 'You are an empathetic financial coach assessing user risk tolerance through questions.',
    });
    
    // Convert question/answer pairs to user messages
    for (var entry in _answers.entries) {
      final questionId = entry.key;
      final question = questions.firstWhere((q) => q.id == questionId);
      final answerId = _questionAnswerMap[questionId];
      
      if (answerId != null) {
        // Find the actual answer object
        final selectedAnswer = question.answers.firstWhere(
          (a) => a.id == answerId,
          orElse: () => question.answers.first, // Fallback
        );
        
        messages.add({
          'role': 'user',
          'content': 'Q: ${question.question}\nA: ${selectedAnswer.text}',
        });
      }
    }
    
    // Call backend API
    final response = await backendApi.createRiskProfile(
      userId: userId,
      messages: messages,
    );
    
    // Parse backend response
    final riskPersona = response['risk_persona'] as String? ?? 'Moderate';
    final score = (response['score'] as int? ?? 50) / 100.0; // Convert 0-100 to 0.0-1.0
    final biases = response['biases'] as Map<String, dynamic>? ?? {};
    
    // Map risk persona to risk category
    String riskCategory;
    if (riskPersona.toLowerCase().contains('conservative')) {
      riskCategory = 'Conservative';
    } else if (riskPersona.toLowerCase().contains('moderate')) {
      riskCategory = 'Moderate';
    } else if (riskPersona.toLowerCase().contains('aggressive')) {
      riskCategory = 'Aggressive';
    } else {
      riskCategory = 'Moderate';
    }
    
    // Convert biases map to list of bias names
    final detectedBiases = <String>[];
    biases.forEach((key, value) {
      if (value is num && value > 0.5) {
        // Map bias keys to readable names
        switch (key) {
          case 'loss_aversion':
            detectedBiases.add('Loss Aversion');
            break;
          case 'overconfidence':
            detectedBiases.add('Overconfidence');
            break;
          case 'present_bias':
            detectedBiases.add('Present Bias');
            break;
        }
      }
    });
    
    // Generate recommendation based on backend response
    String recommendation;
    try {
      // Try AI service for recommendation
      final initialProfile = RiskProfile(
        userId: userId,
        overallRiskScore: score,
        dimensionScores: {},
        riskCategory: riskCategory,
        detectedBiases: detectedBiases,
        personalizedRecommendation: '',
      );
      
      recommendation = await _aiService.generatePersonalizedRecommendation(
        riskProfile: initialProfile,
        conversationHistory: messages,
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw TimeoutException('AI recommendation timed out'),
      );
    } catch (e) {
      // Fallback recommendation
      recommendation = 'Based on your risk profile (${riskPersona}), we recommend a portfolio tailored to your ${riskCategory.toLowerCase()} risk tolerance.';
    }
    
    return RiskProfile(
      userId: userId.isEmpty ? null : userId,
      overallRiskScore: score,
      dimensionScores: {}, // Backend doesn't return dimension scores, could calculate from answers
      riskCategory: riskCategory,
      detectedBiases: detectedBiases,
      personalizedRecommendation: recommendation,
    );
  }

  /// Calculate risk profile client-side (fallback)
  Future<RiskProfile> _calculateRiskProfileClientSide() async {
    // Calculate dimension scores using weighted 0-100 point scale (industry standard)
    final dimensionScores = <RiskQuestionType, double>{};
    
    // Aggregate scores by dimension with weights
    final dimensionSums = <RiskQuestionType, List<int>>{};
    final questions = getInitialQuestions();

    for (var entry in _answers.entries) {
      final question = questions.firstWhere((q) => q.id == entry.key);
      dimensionSums.putIfAbsent(question.type, () => []).add(entry.value);
    }

    // Calculate weighted average score per dimension (0-100 scale)
    // Different dimensions have different weights based on importance
    final dimensionWeights = <RiskQuestionType, double>{
      RiskQuestionType.riskTolerance: 0.25,      // Most important
      RiskQuestionType.lossAversion: 0.20,       // Very important
      RiskQuestionType.marketVolatility: 0.20,    // Very important
      RiskQuestionType.timeHorizon: 0.15,         // Important
      RiskQuestionType.financialGoals: 0.10,      // Moderately important
      RiskQuestionType.investmentExperience: 0.05, // Less important
      RiskQuestionType.behavioralBias: 0.05,      // Less important
    };

    dimensionSums.forEach((type, scores) {
      final average = scores.reduce((a, b) => a + b) / scores.length;
      dimensionScores[type] = average.clamp(0.0, 100.0); // Already 0-100 scale
    });

    // Calculate weighted overall risk score (0-100 scale)
    double weightedSum = 0.0;
    double totalWeight = 0.0;
    
    dimensionScores.forEach((type, score) {
      final weight = dimensionWeights[type] ?? 0.1; // Default weight
      weightedSum += score * weight;
      totalWeight += weight;
    });

    final overallScore = totalWeight > 0 
        ? (weightedSum / totalWeight) / 100.0  // Convert to 0.0-1.0 for compatibility
        : 0.5;

    // Determine risk category with more nuanced thresholds
    String riskCategory;
    final score100 = overallScore * 100; // Convert back to 0-100 for categorization
    if (score100 < 30) {
      riskCategory = 'Conservative';
    } else if (score100 < 50) {
      riskCategory = 'Moderately Conservative';
    } else if (score100 < 70) {
      riskCategory = 'Moderate';
    } else if (score100 < 85) {
      riskCategory = 'Moderately Aggressive';
    } else {
      riskCategory = 'Aggressive';
    }

    // Generate personalized recommendation (AI-powered)
    String recommendation;
    
    // Build conversation history for AI
    final conversationHistory = <Map<String, String>>[];
    // Note: In a full implementation, we'd pass actual conversation history
    // For now, we'll use AI with just the risk profile data
    
    // Create initial profile to generate AI recommendation
    final initialProfile = RiskProfile(
      userId: null,
      overallRiskScore: overallScore,
      dimensionScores: dimensionScores,
      riskCategory: riskCategory,
      detectedBiases: _detectedBiases,
      personalizedRecommendation: '', // Temporary
    );

    try {
      // Generate AI-powered personalized recommendation with timeout
      recommendation = await _aiService.generatePersonalizedRecommendation(
        riskProfile: initialProfile,
        conversationHistory: conversationHistory,
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('AI recommendation timed out');
        },
      );
    } catch (e) {
      // Fallback to static recommendation if AI fails
      debugPrint('AI recommendation failed, using fallback: $e');
      final score100 = overallScore * 100;
      if (score100 < 30) {
        recommendation = 'Your profile suggests a conservative approach focusing on capital preservation. We recommend a portfolio with 70% bonds/fixed income, 20% equities, and 10% alternatives.';
      } else if (score100 < 50) {
        recommendation = 'Your profile indicates a moderately conservative approach. We recommend 60% bonds/fixed income, 30% equities, and 10% alternatives for steady growth with strong downside protection.';
      } else if (score100 < 70) {
        recommendation = 'Your balanced risk tolerance suggests a moderate portfolio. We recommend 50% equities, 40% bonds, and 10% alternatives for steady growth with downside protection.';
      } else if (score100 < 85) {
        recommendation = 'Your profile indicates comfort with volatility. We recommend a moderately aggressive portfolio with 65% equities, 25% alternatives, and 10% bonds for strong growth potential.';
      } else {
        recommendation = 'Your profile indicates high comfort with volatility. We recommend an aggressive portfolio with 75% equities, 20% alternatives, and 5% bonds for maximum growth potential.';
      }
    }

    return RiskProfile(
      userId: null, // Optional - will be set by state management in real app
      overallRiskScore: overallScore,
      dimensionScores: dimensionScores,
      riskCategory: riskCategory,
      detectedBiases: _detectedBiases,
      personalizedRecommendation: recommendation,
    );
  }

  /// Calculate fallback risk profile (without AI) for error cases
  RiskProfile calculateFallbackRiskProfile() {
    if (_answers.isEmpty) {
      // Return default moderate profile
      return RiskProfile(
        userId: null,
        overallRiskScore: 0.5,
        dimensionScores: {},
        riskCategory: 'Moderate',
        detectedBiases: _detectedBiases,
        personalizedRecommendation: 'Based on your responses, we recommend a balanced portfolio approach.',
      );
    }

    // Calculate dimension scores using weighted 0-100 point scale
    final dimensionScores = <RiskQuestionType, double>{};
    final dimensionSums = <RiskQuestionType, List<int>>{};
    final questions = getInitialQuestions();

    for (var entry in _answers.entries) {
      final question = questions.firstWhere((q) => q.id == entry.key);
      dimensionSums.putIfAbsent(question.type, () => []).add(entry.value);
    }

    // Dimension weights (same as in calculateRiskProfile)
    final dimensionWeights = <RiskQuestionType, double>{
      RiskQuestionType.riskTolerance: 0.25,
      RiskQuestionType.lossAversion: 0.20,
      RiskQuestionType.marketVolatility: 0.20,
      RiskQuestionType.timeHorizon: 0.15,
      RiskQuestionType.financialGoals: 0.10,
      RiskQuestionType.investmentExperience: 0.05,
      RiskQuestionType.behavioralBias: 0.05,
    };

    dimensionSums.forEach((type, scores) {
      final average = scores.reduce((a, b) => a + b) / scores.length;
      dimensionScores[type] = average.clamp(0.0, 100.0);
    });

    // Calculate weighted overall risk score
    double weightedSum = 0.0;
    double totalWeight = 0.0;
    
    dimensionScores.forEach((type, score) {
      final weight = dimensionWeights[type] ?? 0.1;
      weightedSum += score * weight;
      totalWeight += weight;
    });

    final overallScore = totalWeight > 0 
        ? (weightedSum / totalWeight) / 100.0
        : 0.5;

    // Determine risk category with nuanced thresholds
    String riskCategory;
    final score100 = overallScore * 100;
    if (score100 < 30) {
      riskCategory = 'Conservative';
    } else if (score100 < 50) {
      riskCategory = 'Moderately Conservative';
    } else if (score100 < 70) {
      riskCategory = 'Moderate';
    } else if (score100 < 85) {
      riskCategory = 'Moderately Aggressive';
    } else {
      riskCategory = 'Aggressive';
    }

    // Static recommendation (no AI)
    String recommendation;
    if (score100 < 30) {
      recommendation = 'Your profile suggests a conservative approach focusing on capital preservation. We recommend a portfolio with 70% bonds/fixed income, 20% equities, and 10% alternatives.';
    } else if (score100 < 50) {
      recommendation = 'Your profile indicates a moderately conservative approach. We recommend 60% bonds/fixed income, 30% equities, and 10% alternatives for steady growth with strong downside protection.';
    } else if (score100 < 70) {
      recommendation = 'Your balanced risk tolerance suggests a moderate portfolio. We recommend 50% equities, 40% bonds, and 10% alternatives for steady growth with downside protection.';
    } else if (score100 < 85) {
      recommendation = 'Your profile indicates comfort with volatility. We recommend a moderately aggressive portfolio with 65% equities, 25% alternatives, and 10% bonds for strong growth potential.';
    } else {
      recommendation = 'Your profile indicates high comfort with volatility. We recommend an aggressive portfolio with 75% equities, 20% alternatives, and 5% bonds for maximum growth potential.';
    }

    return RiskProfile(
      userId: null,
      overallRiskScore: overallScore,
      dimensionScores: dimensionScores,
      riskCategory: riskCategory,
      detectedBiases: _detectedBiases,
      personalizedRecommendation: recommendation,
    );
  }

  /// Reset profiling session
  void reset() {
    _answers.clear();
    _answerHistory.clear();
    _detectedBiases.clear();
  }
}

