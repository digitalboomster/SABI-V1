/// Budget Archetype Model
/// Represents user's financial persona for budget customization
enum BudgetArchetype {
  fixedIncomePlanner,      // Salaried, predictable income
  variableIncomeOptimizer,  // Freelancer, irregular income
  obligationHeavySupporter, // High family/social obligations
  hybrid,                   // Mixed income sources
}

/// Budget Archetype Configuration
/// Default rules and settings for each archetype
class BudgetArchetypeConfig {
  final BudgetArchetype archetype;
  final double bufferPercentage;      // Emergency buffer as % of income
  final bool flexibleEnvelopes;        // Allow dynamic envelope adjustments
  final bool protectObligations;       // Lock obligation envelopes
  final double defaultSavingsRate;    // Default savings allocation
  final String description;
  final String icon;

  const BudgetArchetypeConfig({
    required this.archetype,
    required this.bufferPercentage,
    required this.flexibleEnvelopes,
    required this.protectObligations,
    required this.defaultSavingsRate,
    required this.description,
    required this.icon,
  });

  static BudgetArchetypeConfig getConfig(BudgetArchetype archetype) {
    switch (archetype) {
      case BudgetArchetype.fixedIncomePlanner:
        return const BudgetArchetypeConfig(
          archetype: BudgetArchetype.fixedIncomePlanner,
          bufferPercentage: 0.10, // 10% buffer
          flexibleEnvelopes: false,
          protectObligations: true,
          defaultSavingsRate: 0.20, // 20% savings
          description: 'Predictable income with stable expenses',
          icon: '💼',
        );
      case BudgetArchetype.variableIncomeOptimizer:
        return const BudgetArchetypeConfig(
          archetype: BudgetArchetype.variableIncomeOptimizer,
          bufferPercentage: 0.20, // 20% buffer (higher for volatility)
          flexibleEnvelopes: true,
          protectObligations: false,
          defaultSavingsRate: 0.15, // 15% savings (more conservative)
          description: 'Irregular income requiring flexible budgeting',
          icon: '📊',
        );
      case BudgetArchetype.obligationHeavySupporter:
        return const BudgetArchetypeConfig(
          archetype: BudgetArchetype.obligationHeavySupporter,
          bufferPercentage: 0.15, // 15% buffer
          flexibleEnvelopes: false,
          protectObligations: true,
          defaultSavingsRate: 0.10, // 10% savings (lower due to obligations)
          description: 'High family and social obligations',
          icon: '👨‍👩‍👧‍👦',
        );
      case BudgetArchetype.hybrid:
        return const BudgetArchetypeConfig(
          archetype: BudgetArchetype.hybrid,
          bufferPercentage: 0.12, // 12% buffer
          flexibleEnvelopes: true,
          protectObligations: true,
          defaultSavingsRate: 0.18, // 18% savings
          description: 'Mixed income sources with varied expenses',
          icon: '🔄',
        );
    }
  }
}
