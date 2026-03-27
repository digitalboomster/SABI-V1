import '../models/demo_scenario.dart';

/// Get all available demo scenarios
List<DemoScenario> getAllScenarios() {
  return [
    perfectUserJourneyScenario,
    crisisManagementScenario,
    taxOptimizationScenario,
    goalAchievementScenario,
  ];
}

/// Scenario 1: Perfect User Journey
/// New user onboarding with conservative risk profile, positive performance
final perfectUserJourneyScenario = DemoScenario(
  id: 'perfect_journey',
  name: 'Perfect User Journey',
  description:
      'New user completes onboarding, creates portfolio, and sees positive returns. '
      'All goals are on track. Ideal for demonstrating core features.',
  type: ScenarioType.perfectJourney,
  scenarioStartDate: DateTime.now().subtract(const Duration(days: 180)), // 6 months ago
  userData: {
    'name': 'Adebayo Okafor',
    'email': 'adebayo@example.com',
    'age': 28,
    'annualIncome': 3000000.0, // ₦3M
    'riskProfile': 'Conservative',
    'riskScore': 35,
    'residence': 'Lagos, Nigeria',
  },
  portfolioData: {
    'totalValue': 550000.0, // ₦550K
    'totalCost': 500000.0, // ₦500K initial investment
    'totalGainLoss': 50000.0, // ₦50K gain (10%)
    'totalGainLossPercent': 10.0,
    'holdings': [
      {
        'symbol': 'DANGCEM',
        'name': 'Dangote Cement',
        'type': 'Stock',
        'shares': 100,
        'currentPrice': 350.0,
        'purchasePrice': 320.0,
        'totalValue': 35000.0,
        'totalCost': 32000.0,
        'gainLoss': 3000.0,
        'gainLossPercent': 9.4,
        'allocation': 6.4,
      },
      {
        'symbol': 'GTCO',
        'name': 'Guaranty Trust Bank',
        'type': 'Stock',
        'shares': 200,
        'currentPrice': 28.5,
        'purchasePrice': 25.0,
        'totalValue': 5700.0,
        'totalCost': 5000.0,
        'gainLoss': 700.0,
        'gainLossPercent': 14.0,
        'allocation': 1.0,
      },
      {
        'symbol': 'FGN_BOND_2025',
        'name': 'FGN Bond 2025',
        'type': 'Bond',
        'shares': 1000,
        'currentPrice': 105.0,
        'purchasePrice': 100.0,
        'totalValue': 105000.0,
        'totalCost': 100000.0,
        'gainLoss': 5000.0,
        'gainLossPercent': 5.0,
        'allocation': 19.1,
      },
      {
        'symbol': 'MMF_001',
        'name': 'Money Market Fund',
        'type': 'Money Market',
        'shares': 1000,
        'currentPrice': 102.0,
        'purchasePrice': 100.0,
        'totalValue': 102000.0,
        'totalCost': 100000.0,
        'gainLoss': 2000.0,
        'gainLossPercent': 2.0,
        'allocation': 18.5,
      },
      {
        'symbol': 'VTI',
        'name': 'Vanguard Total Stock Market ETF',
        'type': 'ETF',
        'shares': 50,
        'currentPrice': 250.0,
        'purchasePrice': 230.0,
        'totalValue': 12500.0,
        'totalCost': 11500.0,
        'gainLoss': 1000.0,
        'gainLossPercent': 8.7,
        'allocation': 2.3,
      },
    ],
  },
  goalsData: {
    'goals': [
      {
        'id': 'goal_1',
        'name': 'Emergency Fund',
        'targetAmount': 500000.0,
        'currentAmount': 350000.0,
        'targetDate': DateTime.now().add(const Duration(days: 365)),
        'progress': 0.7,
        'isCompleted': false,
      },
      {
        'id': 'goal_2',
        'name': 'Property Down Payment',
        'targetAmount': 5000000.0,
        'currentAmount': 1200000.0,
        'targetDate': DateTime.now().add(const Duration(days: 1095)), // 3 years
        'progress': 0.24,
        'isCompleted': false,
      },
      {
        'id': 'goal_3',
        'name': 'Vacation Fund',
        'targetAmount': 500000.0,
        'currentAmount': 180000.0,
        'targetDate': DateTime.now().add(const Duration(days: 180)),
        'progress': 0.36,
        'isCompleted': false,
      },
    ],
  },
  savingsData: {
    'totalSavings': 530000.0,
    'products': [
      {
        'type': 'FlexiSave',
        'balance': 150000.0,
      },
      {
        'type': 'GoalPot',
        'balance': 350000.0,
      },
      {
        'type': 'Vault',
        'balance': 30000.0,
      },
    ],
  },
  marketData: {
    'ngxIndex': 52000.0,
    'usdNgn': 1450.0,
    'inflation': 22.0,
  },
  transactionHistory: {
    'transactions': [
      {
        'date': DateTime.now().subtract(const Duration(days: 150)),
        'type': 'buy',
        'symbol': 'DANGCEM',
        'shares': 100,
        'price': 320.0,
        'totalValue': 32000.0,
      },
      // ... more transactions
    ],
  },
);

/// Scenario 2: Crisis Management
/// Market downturn, portfolio rebalancing, behavioral interventions
final crisisManagementScenario = DemoScenario(
  id: 'crisis_management',
  name: 'Crisis Management',
  description:
      'Experienced user faces market downturn. Portfolio rebalancing triggered. '
      'Behavioral interventions prevent panic selling. Recovery path shown.',
  type: ScenarioType.crisisManagement,
  scenarioStartDate: DateTime.now().subtract(const Duration(days: 365)), // 1 year ago
  userData: {
    'name': 'Chinwe Nwosu',
    'email': 'chinwe@example.com',
    'age': 42,
    'annualIncome': 8000000.0, // ₦8M
    'riskProfile': 'Moderate',
    'riskScore': 65,
    'residence': 'Abuja, Nigeria',
  },
  portfolioData: {
    'totalValue': 8500000.0, // ₦8.5M
    'totalCost': 10000000.0, // ₦10M initial
    'totalGainLoss': -1500000.0, // -₦1.5M loss (-15%)
    'totalGainLossPercent': -15.0,
    'holdings': [
      {
        'symbol': 'MTNN',
        'name': 'MTN Nigeria',
        'type': 'Stock',
        'shares': 5000,
        'currentPrice': 180.0,
        'purchasePrice': 220.0,
        'totalValue': 900000.0,
        'totalCost': 1100000.0,
        'gainLoss': -200000.0,
        'gainLossPercent': -18.2,
        'allocation': 10.6,
      },
      // ... more holdings with losses
    ],
  },
  goalsData: {
    'goals': [
      {
        'id': 'goal_1',
        'name': 'Retirement Fund',
        'targetAmount': 50000000.0,
        'currentAmount': 8500000.0,
        'targetDate': DateTime.now().add(const Duration(days: 5475)), // 15 years
        'progress': 0.17,
        'isCompleted': false,
      },
    ],
  },
  savingsData: {
    'totalSavings': 2000000.0,
  },
  marketData: {
    'ngxIndex': 45000.0, // Down from 52000
    'usdNgn': 1500.0,
    'inflation': 25.0,
    'marketCondition': 'Bear Market',
  },
);

/// Scenario 3: Tax Optimization
/// High-income user with tax optimization opportunities
final taxOptimizationScenario = DemoScenario(
  id: 'tax_optimization',
  name: 'Tax Optimization',
  description:
      'High-income user (₦5M/year) with aggressive portfolio. '
      'Tax-loss harvesting opportunities. Pension contribution optimization. '
      'Demonstrates ₦500K/year tax savings.',
  type: ScenarioType.taxOptimization,
  scenarioStartDate: DateTime.now().subtract(const Duration(days: 90)), // 3 months ago
  userData: {
    'name': 'Emeka Okonkwo',
    'email': 'emeka@example.com',
    'age': 38,
    'annualIncome': 5000000.0, // ₦5M
    'riskProfile': 'Aggressive',
    'riskScore': 80,
    'residence': 'Lagos, Nigeria',
  },
  portfolioData: {
    'totalValue': 15000000.0, // ₦15M
    'totalCost': 12000000.0,
    'totalGainLoss': 3000000.0, // ₦3M gain
    'totalGainLossPercent': 25.0,
    'holdings': [
      {
        'symbol': 'DANGCEM',
        'name': 'Dangote Cement',
        'type': 'Stock',
        'shares': 2000,
        'currentPrice': 350.0,
        'purchasePrice': 280.0,
        'totalValue': 700000.0,
        'totalCost': 560000.0,
        'gainLoss': 140000.0,
        'gainLossPercent': 25.0,
        'allocation': 4.7,
      },
      // Holdings with losses for tax-loss harvesting
      {
        'symbol': 'GTCO',
        'name': 'Guaranty Trust Bank',
        'type': 'Stock',
        'shares': 5000,
        'currentPrice': 25.0,
        'purchasePrice': 30.0,
        'totalValue': 125000.0,
        'totalCost': 150000.0,
        'gainLoss': -25000.0, // Loss for harvesting
        'gainLossPercent': -16.7,
        'allocation': 0.8,
      },
    ],
  },
  goalsData: {
    'goals': [],
  },
  savingsData: {
    'totalSavings': 5000000.0,
  },
  marketData: {
    'ngxIndex': 52000.0,
    'usdNgn': 1450.0,
    'inflation': 22.0,
  },
);

/// Scenario 4: Goal Achievement
/// Multiple goals, one completed, others on track
final goalAchievementScenario = DemoScenario(
  id: 'goal_achievement',
  name: 'Goal Achievement',
  description:
      'User with multiple goals. One goal completed (Emergency Fund). '
      'Others on track. Celebration moments. Progress visualization.',
  type: ScenarioType.goalAchievement,
  scenarioStartDate: DateTime.now().subtract(const Duration(days: 730)), // 2 years ago
  userData: {
    'name': 'Folake Adeyemi',
    'email': 'folake@example.com',
    'age': 32,
    'annualIncome': 4500000.0, // ₦4.5M
    'riskProfile': 'Moderate',
    'riskScore': 55,
    'residence': 'Lagos, Nigeria',
  },
  portfolioData: {
    'totalValue': 3000000.0,
    'totalCost': 2500000.0,
    'totalGainLoss': 500000.0,
    'totalGainLossPercent': 20.0,
  },
  goalsData: {
    'goals': [
      {
        'id': 'goal_1',
        'name': 'Emergency Fund',
        'targetAmount': 1000000.0,
        'currentAmount': 1000000.0, // Completed!
        'targetDate': DateTime.now().subtract(const Duration(days: 30)),
        'progress': 1.0,
        'isCompleted': true,
        'completedDate': DateTime.now().subtract(const Duration(days: 30)),
      },
      {
        'id': 'goal_2',
        'name': 'Property Purchase',
        'targetAmount': 10000000.0,
        'currentAmount': 3500000.0,
        'targetDate': DateTime.now().add(const Duration(days: 1095)), // 3 years
        'progress': 0.35,
        'isCompleted': false,
      },
      {
        'id': 'goal_3',
        'name': 'Education Fund',
        'targetAmount': 2000000.0,
        'currentAmount': 800000.0,
        'targetDate': DateTime.now().add(const Duration(days: 730)), // 2 years
        'progress': 0.4,
        'isCompleted': false,
      },
    ],
  },
  savingsData: {
    'totalSavings': 5300000.0,
  },
  marketData: {
    'ngxIndex': 52000.0,
    'usdNgn': 1450.0,
    'inflation': 22.0,
  },
);
