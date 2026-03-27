/// Behavioral Intervention Models
/// Detects and prevents costly behavioral mistakes

enum InterventionTrigger {
  panicSellAttempt,
  portfolioDrawdown,
  frequentLogins,
  riskDrift,
  overconcentration,
  budgetViolation,
  debtTrigger, // Emotional debt triggers and borrowing patterns
}

enum InterventionType {
  proactiveMessage,
  coolingOffPeriod,
  educationalContent,
  riskReassessment,
}

class Intervention {
  final String id;
  final InterventionTrigger trigger;
  final InterventionType type;
  final String title;
  final String message;
  final String recommendation;
  final Map<String, dynamic>? data;
  final DateTime createdAt;
  final bool isDismissed;
  final bool isAcknowledged;

  const Intervention({
    required this.id,
    required this.trigger,
    required this.type,
    required this.title,
    required this.message,
    required this.recommendation,
    this.data,
    required this.createdAt,
    this.isDismissed = false,
    this.isAcknowledged = false,
  });

  Intervention copyWith({
    String? id,
    InterventionTrigger? trigger,
    InterventionType? type,
    String? title,
    String? message,
    String? recommendation,
    Map<String, dynamic>? data,
    DateTime? createdAt,
    bool? isDismissed,
    bool? isAcknowledged,
  }) {
    return Intervention(
      id: id ?? this.id,
      trigger: trigger ?? this.trigger,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      recommendation: recommendation ?? this.recommendation,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
      isDismissed: isDismissed ?? this.isDismissed,
      isAcknowledged: isAcknowledged ?? this.isAcknowledged,
    );
  }
}

