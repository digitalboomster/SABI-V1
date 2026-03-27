/// Tax Analysis Model
/// Represents a comprehensive tax analysis for a portfolio
class TaxAnalysis {
  final double currentTaxLiability;
  final double potentialSavings;
  final double afterTaxReturns;
  final List<TaxOpportunity> opportunities;
  final List<TaxRecommendation> recommendations;
  final DateTime timestamp;

  const TaxAnalysis({
    required this.currentTaxLiability,
    required this.potentialSavings,
    required this.afterTaxReturns,
    required this.opportunities,
    required this.recommendations,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'currentTaxLiability': currentTaxLiability,
      'potentialSavings': potentialSavings,
      'afterTaxReturns': afterTaxReturns,
      'opportunities': opportunities.map((o) => o.toJson()).toList(),
      'recommendations': recommendations.map((r) => r.toJson()).toList(),
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory TaxAnalysis.fromJson(Map<String, dynamic> json) {
    return TaxAnalysis(
      currentTaxLiability: (json['currentTaxLiability'] ?? 0.0).toDouble(),
      potentialSavings: (json['potentialSavings'] ?? 0.0).toDouble(),
      afterTaxReturns: (json['afterTaxReturns'] ?? 0.0).toDouble(),
      opportunities: (json['opportunities'] as List<dynamic>?)
              ?.map((o) => TaxOpportunity.fromJson(o))
              .toList() ??
          [],
      recommendations: (json['recommendations'] as List<dynamic>?)
              ?.map((r) => TaxRecommendation.fromJson(r))
              .toList() ??
          [],
      timestamp: DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
    );
  }
}

/// Tax Opportunity Model
/// Represents a specific tax optimization opportunity
class TaxOpportunity {
  final TaxOpportunityType type;
  final String description;
  final double potentialSavings;
  final String action;
  final String? rationale;

  const TaxOpportunity({
    required this.type,
    required this.description,
    required this.potentialSavings,
    required this.action,
    this.rationale,
  });

  Map<String, dynamic> toJson() {
    return {
      'type': type.toString().split('.').last,
      'description': description,
      'potentialSavings': potentialSavings,
      'action': action,
      'rationale': rationale,
    };
  }

  factory TaxOpportunity.fromJson(Map<String, dynamic> json) {
    return TaxOpportunity(
      type: TaxOpportunityType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
        orElse: () => TaxOpportunityType.taxLossHarvesting,
      ),
      description: json['description'] ?? '',
      potentialSavings: (json['potentialSavings'] ?? 0.0).toDouble(),
      action: json['action'] ?? '',
      rationale: json['rationale'],
    );
  }
}

/// Tax Recommendation Model
/// Represents a specific tax optimization recommendation
class TaxRecommendation {
  final String title;
  final String description;
  final double estimatedSavings;
  final String action;
  final TaxRecommendationPriority priority;
  final DateTime? deadline;

  const TaxRecommendation({
    required this.title,
    required this.description,
    required this.estimatedSavings,
    required this.action,
    required this.priority,
    this.deadline,
  });

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'estimatedSavings': estimatedSavings,
      'action': action,
      'priority': priority.toString().split('.').last,
      'deadline': deadline?.toIso8601String(),
    };
  }

  factory TaxRecommendation.fromJson(Map<String, dynamic> json) {
    return TaxRecommendation(
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      estimatedSavings: (json['estimatedSavings'] ?? 0.0).toDouble(),
      action: json['action'] ?? '',
      priority: TaxRecommendationPriority.values.firstWhere(
        (e) => e.toString().split('.').last == json['priority'],
        orElse: () => TaxRecommendationPriority.medium,
      ),
      deadline: json['deadline'] != null ? DateTime.parse(json['deadline']) : null,
    );
  }
}

enum TaxOpportunityType {
  taxLossHarvesting,
  pensionContribution,
  taxEfficientRebalancing,
  dividendTiming,
  capitalGainsOptimization,
}

enum TaxRecommendationPriority {
  high,
  medium,
  low,
}

