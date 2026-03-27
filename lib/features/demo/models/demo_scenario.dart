/// Demo Scenario Model
/// Represents a pre-configured scenario for demo/presentation purposes
class DemoScenario {
  final String id;
  final String name;
  final String description;
  final ScenarioType type;
  final Map<String, dynamic> userData;
  final Map<String, dynamic> portfolioData;
  final Map<String, dynamic> goalsData;
  final Map<String, dynamic> savingsData;
  final Map<String, dynamic> marketData;
  final DateTime scenarioStartDate;
  final DateTime? currentDate; // For time travel
  final Map<String, dynamic>? transactionHistory;

  const DemoScenario({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.userData,
    required this.portfolioData,
    required this.goalsData,
    required this.savingsData,
    required this.marketData,
    required this.scenarioStartDate,
    this.currentDate,
    this.transactionHistory,
  });

  /// Get current date in scenario (for time travel)
  DateTime get effectiveDate => currentDate ?? DateTime.now();

  /// Get days elapsed since scenario start
  int get daysElapsed => effectiveDate.difference(scenarioStartDate).inDays;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type.toString().split('.').last,
      'userData': userData,
      'portfolioData': portfolioData,
      'goalsData': goalsData,
      'savingsData': savingsData,
      'marketData': marketData,
      'scenarioStartDate': scenarioStartDate.toIso8601String(),
      'currentDate': currentDate?.toIso8601String(),
      'transactionHistory': transactionHistory,
    };
  }

  factory DemoScenario.fromJson(Map<String, dynamic> json) {
    return DemoScenario(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      type: ScenarioType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
        orElse: () => ScenarioType.perfectJourney,
      ),
      userData: json['userData'] ?? {},
      portfolioData: json['portfolioData'] ?? {},
      goalsData: json['goalsData'] ?? {},
      savingsData: json['savingsData'] ?? {},
      marketData: json['marketData'] ?? {},
      scenarioStartDate: DateTime.parse(json['scenarioStartDate'] ?? DateTime.now().toIso8601String()),
      currentDate: json['currentDate'] != null ? DateTime.parse(json['currentDate']) : null,
      transactionHistory: json['transactionHistory'],
    );
  }

  DemoScenario copyWith({
    String? id,
    String? name,
    String? description,
    ScenarioType? type,
    Map<String, dynamic>? userData,
    Map<String, dynamic>? portfolioData,
    Map<String, dynamic>? goalsData,
    Map<String, dynamic>? savingsData,
    Map<String, dynamic>? marketData,
    DateTime? scenarioStartDate,
    DateTime? currentDate,
    Map<String, dynamic>? transactionHistory,
  }) {
    return DemoScenario(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      userData: userData ?? this.userData,
      portfolioData: portfolioData ?? this.portfolioData,
      goalsData: goalsData ?? this.goalsData,
      savingsData: savingsData ?? this.savingsData,
      marketData: marketData ?? this.marketData,
      scenarioStartDate: scenarioStartDate ?? this.scenarioStartDate,
      currentDate: currentDate ?? this.currentDate,
      transactionHistory: transactionHistory ?? this.transactionHistory,
    );
  }
}

enum ScenarioType {
  perfectJourney,
  crisisManagement,
  taxOptimization,
  goalAchievement,
}
