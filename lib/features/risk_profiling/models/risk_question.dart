/// Risk profiling question model
class RiskQuestion {
  final String id;
  final String question;
  final List<RiskAnswer> answers;
  final String? followUpQuestionId; // For branching logic
  final RiskQuestionType type;

  const RiskQuestion({
    required this.id,
    required this.question,
    required this.answers,
    this.followUpQuestionId,
    required this.type,
  });
}

/// Answer option for risk questions
class RiskAnswer {
  final String id;
  final String text;
  final int riskScore; // 0-100 point scale (industry standard)
  final String? nextQuestionId; // For branching
  final Map<String, dynamic>? metadata; // For sentiment/bias detection

  const RiskAnswer({
    required this.id,
    required this.text,
    required this.riskScore,
    this.nextQuestionId,
    this.metadata,
  });
}

/// Question types for different assessment dimensions
enum RiskQuestionType {
  investmentExperience,
  riskTolerance,
  timeHorizon,
  financialGoals,
  lossAversion,
  marketVolatility,
  investmentKnowledge,
  behavioralBias,
}

/// Multi-dimensional risk profile result
class RiskProfile {
  final String? userId; // Optional for demo mode
  final double overallRiskScore; // 0.0 to 1.0
  final Map<RiskQuestionType, double> dimensionScores;
  final String riskCategory; // Conservative, Moderate, Aggressive
  final List<String> detectedBiases;
  final String personalizedRecommendation;

  const RiskProfile({
    this.userId,
    required this.overallRiskScore,
    required this.dimensionScores,
    required this.riskCategory,
    required this.detectedBiases,
    required this.personalizedRecommendation,
  });
}

