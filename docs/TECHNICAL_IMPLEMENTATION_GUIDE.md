# Technical Implementation Guide: SABI Enhancements
## Detailed Technical Specifications for Priority Enhancements

---

## I. BEHAVIORAL INTERVENTION SYSTEM

### 1.1 Architecture Overview

```dart
// Core Service Structure
class BehavioralInterventionService {
  final FirestoreService _firestore;
  final AIPersonaService _aiPersona;
  final PortfolioService _portfolio;
  final StreamController<BehavioralEvent> _eventStream;
  
  // Monitor user actions and portfolio changes
  StreamSubscription<void> monitorUserBehavior(String userId);
  
  // Evaluate if intervention is needed
  Future<InterventionDecision> evaluateIntervention(
    BehavioralEvent event,
    UserProfile profile,
    PortfolioState portfolio
  );
  
  // Generate and deliver intervention
  Future<void> deliverIntervention(
    InterventionDecision decision,
    String userId
  );
}
```

### 1.2 Firestore Schema Extensions

```typescript
// behavioralEvents collection
{
  userId: string;
  timestamp: Timestamp;
  eventType: 'portfolio_drawdown' | 'panic_sell_attempt' | 'frequent_logins' | 'search_query';
  eventData: {
    portfolioValue?: number;
    drawdownPercentage?: number;
    attemptedAction?: string;
    searchTerms?: string[];
  };
  interventionTriggered: boolean;
  interventionType?: 'message' | 'cooling_off' | 'educational_content';
  userResponse?: 'accepted' | 'rejected' | 'modified';
  outcome?: {
    actionTaken: string;
    portfolioValueAfter: number;
    timestamp: Timestamp;
  };
}

// behavioralProfiles collection (extends riskProfiles)
{
  userId: string;
  riskTolerance: number; // 0-100
  lossAversionScore: number; // 0-100 (higher = more loss averse)
  overconfidenceScore: number; // 0-100 (higher = more overconfident)
  emotionalResilience: number; // 0-100
  historicalInterventions: Array<{
    date: Timestamp;
    type: string;
    effectiveness: number; // 0-100
  }>;
  lastUpdated: Timestamp;
}
```

### 1.3 Intervention Logic

```dart
class InterventionDecision {
  final bool shouldIntervene;
  final InterventionType type;
  final String rationale;
  final Map<String, dynamic> interventionData;
  
  InterventionDecision({
    required this.shouldIntervene,
    required this.type,
    required this.rationale,
    required this.interventionData,
  });
}

enum InterventionType {
  proactiveMessage,    // Send AI message before user acts
  coolingOffPeriod,    // Require 24-48hr wait before action
  educationalContent,  // Show relevant education
  riskReassessment,    // Suggest re-taking risk profile
}

// Example: Panic Sell Detection
Future<InterventionDecision> detectPanicSell(
  String userId,
  SellOrder order,
  PortfolioState portfolio,
) async {
  // Check if sell amount > 20% of portfolio
  if (order.amount > portfolio.totalValue * 0.20) {
    // Check if portfolio has dropped recently
    final recentDrawdown = await _calculateDrawdown(userId, days: 7);
    
    if (recentDrawdown > 0.10) { // 10% drop in 7 days
      return InterventionDecision(
        shouldIntervene: true,
        type: InterventionType.coolingOffPeriod,
        rationale: 'Large sell order during market downturn detected',
        interventionData: {
          'coolingOffHours': 48,
          'message': await _generateInterventionMessage(
            userId,
            persona: 'conservative', // Based on user profile
            context: 'panic_sell',
          ),
        },
      );
    }
  }
  
  return InterventionDecision(shouldIntervene: false, ...);
}
```

### 1.4 AI Message Generation

```dart
class InterventionMessageGenerator {
  final GroqAPIService _groq;
  
  Future<String> generateMessage({
    required String userId,
    required String persona,
    required String context,
    required Map<String, dynamic> portfolioData,
  }) async {
    final userProfile = await _getUserProfile(userId);
    final riskProfile = await _getRiskProfile(userId);
    
    final prompt = '''
You are ${persona} AI advisor for Savvy Bee Invest.
User context: ${context}
User risk profile: ${riskProfile.persona}
Portfolio drawdown: ${portfolioData['drawdown']}%

Generate an empathetic, educational message that:
1. Acknowledges their concern
2. Provides market context
3. Reminds them of their original goals
4. Offers reassurance based on their risk profile
5. Suggests alternative actions (if any)

Tone: ${_getPersonaTone(persona)}
Length: 2-3 sentences, maximum 150 words.
''';
    
    return await _groq.generateResponse(prompt);
  }
}
```

---

## II. MULTI-DIMENSIONAL RISK SCORING

### 2.1 Risk Engine Architecture

```dart
class MultiDimensionalRiskEngine {
  // Calculate composite risk score
  Future<CompositeRiskScore> calculateRiskScore(String userId) async {
    final profile = await _getUserProfile(userId);
    final portfolio = await _getPortfolio(userId);
    final behavioralProfile = await _getBehavioralProfile(userId);
    
    return CompositeRiskScore(
      volatilityTolerance: await _calculateVolatilityTolerance(profile),
      lossCapacity: await _calculateLossCapacity(profile),
      emotionalResilience: behavioralProfile.emotionalResilience,
      timeHorizonRisk: await _calculateTimeHorizonRisk(profile),
      currencyRisk: await _calculateCurrencyRisk(portfolio),
      regulatoryRisk: await _calculateRegulatoryRisk(portfolio),
      counterpartyRisk: await _calculateCounterpartyRisk(portfolio),
      concentrationRisk: await _calculateConcentrationRisk(portfolio),
    );
  }
  
  // Calculate individual dimensions
  Future<double> _calculateVolatilityTolerance(UserProfile profile) async {
    // Based on: income stability, age, investment experience
    double score = 50.0; // Base score
    
    if (profile.incomeStability == 'stable') score += 10;
    if (profile.age < 30) score += 15; // Younger = more risk tolerant
    if (profile.investmentExperience == 'experienced') score += 10;
    
    return score.clamp(0.0, 100.0);
  }
  
  Future<double> _calculateCurrencyRisk(Portfolio portfolio) async {
    // Calculate NGN exposure vs. foreign currency
    final ngnExposure = portfolio.holdings
        .where((h) => h.currency == 'NGN')
        .fold(0.0, (sum, h) => sum + h.value);
    
    final totalValue = portfolio.totalValue;
    final ngnPercentage = ngnExposure / totalValue;
    
    // Higher NGN exposure = higher currency risk (devaluation)
    return (ngnPercentage * 100).clamp(0.0, 100.0);
  }
  
  Future<double> _calculateConcentrationRisk(Portfolio portfolio) async {
    // Herfindahl-Hirschman Index (HHI)
    double hhi = 0.0;
    
    for (var holding in portfolio.holdings) {
      final weight = holding.value / portfolio.totalValue;
      hhi += weight * weight;
    }
    
    // HHI ranges from 0 (perfectly diversified) to 1 (single holding)
    // Convert to 0-100 risk score
    return (hhi * 100).clamp(0.0, 100.0);
  }
}

class CompositeRiskScore {
  final double volatilityTolerance;      // 0-100
  final double lossCapacity;             // 0-100
  final double emotionalResilience;      // 0-100
  final double timeHorizonRisk;          // 0-100
  final double currencyRisk;             // 0-100
  final double regulatoryRisk;           // 0-100
  final double counterpartyRisk;         // 0-100
  final double concentrationRisk;        // 0-100
  
  // Weighted composite score
  double get compositeScore {
    return (
      volatilityTolerance * 0.20 +
      lossCapacity * 0.15 +
      emotionalResilience * 0.15 +
      timeHorizonRisk * 0.10 +
      currencyRisk * 0.15 +
      regulatoryRisk * 0.10 +
      counterpartyRisk * 0.10 +
      concentrationRisk * 0.05
    );
  }
  
  // Risk level classification
  String get riskLevel {
    if (compositeScore < 30) return 'Conservative';
    if (compositeScore < 60) return 'Moderate';
    if (compositeScore < 80) return 'Aggressive';
    return 'Very Aggressive';
  }
}
```

### 2.2 Firestore Schema

```typescript
// riskProfiles collection (enhanced)
{
  userId: string;
  persona: 'Conservative' | 'Moderate' | 'Aggressive' | 'Ethical';
  compositeScore: number; // 0-100
  
  // Multi-dimensional scores
  dimensions: {
    volatilityTolerance: number;
    lossCapacity: number;
    emotionalResilience: number;
    timeHorizonRisk: number;
    currencyRisk: number;
    regulatoryRisk: number;
    counterpartyRisk: number;
    concentrationRisk: number;
  };
  
  // Risk drift tracking
  driftHistory: Array<{
    date: Timestamp;
    compositeScore: number;
    portfolioValue: number;
    trigger: string; // 'market_change' | 'user_action' | 'scheduled_review'
  }>;
  
  lastUpdated: Timestamp;
  nextReviewDate: Timestamp;
}
```

---

## III. STRESS TESTING ENGINE

### 3.1 Stress Test Implementation

```dart
class StressTestEngine {
  final MarketDataService _marketData;
  final PortfolioService _portfolio;
  
  Future<StressTestResult> runStressTest({
    required String userId,
    required StressTestScenario scenario,
  }) async {
    final portfolio = await _portfolio.getPortfolio(userId);
    final currentValue = portfolio.totalValue;
    
    // Apply scenario shocks to holdings
    final shockedHoldings = await _applyScenarioShocks(
      portfolio.holdings,
      scenario,
    );
    
    // Calculate new portfolio value
    final shockedValue = shockedHoldings.fold(
      0.0,
      (sum, h) => sum + h.value,
    );
    
    // Calculate recovery time (Monte Carlo simulation)
    final recoveryTime = await _simulateRecovery(
      shockedValue,
      portfolio,
      scenario,
    );
    
    // Generate recommendations
    final recommendations = await _generateRecommendations(
      portfolio,
      shockedValue,
      scenario,
    );
    
    return StressTestResult(
      scenario: scenario,
      initialValue: currentValue,
      shockedValue: shockedValue,
      lossPercentage: ((currentValue - shockedValue) / currentValue) * 100,
      recoveryTimeMonths: recoveryTime,
      recommendations: recommendations,
      confidenceScore: await _calculateConfidenceScore(scenario),
    );
  }
  
  Future<List<Holding>> _applyScenarioShocks(
    List<Holding> holdings,
    StressTestScenario scenario,
  ) async {
    return holdings.map((holding) {
      double shockMultiplier = 1.0;
      
      switch (scenario.type) {
        case StressTestType.marketCrash:
          // 2008-style: equities -50%, bonds -10%, cash unchanged
          if (holding.type == 'equity') shockMultiplier = 0.5;
          if (holding.type == 'bond') shockMultiplier = 0.9;
          break;
          
        case StressTestType.currencyDevaluation:
          // NGN devalues 30%
          if (holding.currency == 'NGN') shockMultiplier = 0.7;
          break;
          
        case StressTestType.inflationSpike:
          // Real returns = nominal - inflation
          // If inflation spikes to 25%, adjust real returns
          shockMultiplier = 0.75; // Approximate
          break;
          
        case StressTestType.regulatoryChange:
          // Specific instruments affected
          if (scenario.affectedInstruments.contains(holding.instrumentId)) {
            shockMultiplier = 0.8; // 20% impact
          }
          break;
      }
      
      return holding.copyWith(
        value: holding.value * shockMultiplier,
      );
    }).toList();
  }
  
  Future<int> _simulateRecovery(
    double shockedValue,
    Portfolio portfolio,
    StressTestScenario scenario,
  ) async {
    // Monte Carlo simulation: 1000 iterations
    final simulations = <int>[];
    
    for (int i = 0; i < 1000; i++) {
      final monthsToRecover = await _simulateSingleRecovery(
        shockedValue,
        portfolio,
        scenario,
      );
      simulations.add(monthsToRecover);
    }
    
    // Return median recovery time
    simulations.sort();
    return simulations[simulations.length ~/ 2];
  }
}

enum StressTestType {
  marketCrash,
  currencyDevaluation,
  inflationSpike,
  regulatoryChange,
  personalCrisis,
}

class StressTestScenario {
  final StressTestType type;
  final String name;
  final String description;
  final Map<String, dynamic> parameters;
  final List<String>? affectedInstruments;
}
```

### 3.2 Firestore Schema

```typescript
// stressTests collection
{
  userId: string;
  portfolioId: string;
  scenario: {
    type: string;
    name: string;
    parameters: object;
  };
  results: {
    initialValue: number;
    shockedValue: number;
    lossPercentage: number;
    recoveryTimeMonths: number;
    confidenceScore: number;
  };
  recommendations: Array<{
    action: string;
    rationale: string;
    priority: 'high' | 'medium' | 'low';
  }>;
  timestamp: Timestamp;
}
```

---

## IV. EXPLAINABLE AI (XAI) SYSTEM

### 4.1 Explanation Generator

```dart
class XAIExplanationService {
  final PortfolioConstructionEngine _portfolioEngine;
  final AIService _ai;
  
  Future<PortfolioExplanation> explainPortfolio({
    required String userId,
    required Portfolio portfolio,
  }) async {
    final riskProfile = await _getRiskProfile(userId);
    final constructionData = await _portfolioEngine.getConstructionData(userId);
    
    return PortfolioExplanation(
      whyThisPortfolio: await _explainWhyThisPortfolio(
        portfolio,
        riskProfile,
        constructionData,
      ),
      instrumentRationale: await _explainInstruments(portfolio),
      riskReturnTradeoff: await _explainRiskReturn(portfolio),
      alternatives: await _generateAlternatives(portfolio, riskProfile),
      modelTransparency: await _explainModel(constructionData),
      dataSources: await _getDataSources(),
      confidenceScore: await _calculateConfidence(portfolio, riskProfile),
    );
  }
  
  Future<String> _explainWhyThisPortfolio(
    Portfolio portfolio,
    RiskProfile riskProfile,
    ConstructionData data,
  ) async {
    final prompt = '''
Explain why this portfolio was recommended for a ${riskProfile.persona} investor.

Portfolio allocation:
${portfolio.holdings.map((h) => '${h.name}: ${h.allocation}%').join('\n')}

Risk-return optimization:
- Target return: ${data.targetReturn}%
- Target volatility: ${data.targetVolatility}%
- Sharpe ratio: ${data.sharpeRatio}

Nigerian market considerations:
- Local bias: ${data.nigerianBias}%
- Tax optimization: ${data.taxOptimized ? 'Yes' : 'No'}
- Shariah compliance: ${data.shariahCompliant ? 'Yes' : 'No'}

Generate a clear, concise explanation (3-4 sentences) that a non-expert can understand.
''';
    
    return await _ai.generateResponse(prompt);
  }
  
  Future<ModelTransparency> _explainModel(ConstructionData data) async {
    return ModelTransparency(
      algorithm: data.algorithm, // 'Markowitz', 'Black-Litterman', etc.
      optimizationMethod: data.optimizationMethod,
      constraints: data.constraints,
      assumptions: data.assumptions,
      modelVersion: data.modelVersion,
      trainingData: data.trainingDataDescription,
      performanceMetrics: data.performanceMetrics,
    );
  }
}
```

### 4.2 Firestore Schema

```typescript
// portfolioExplanations collection
{
  userId: string;
  portfolioId: string;
  explanation: {
    whyThisPortfolio: string; // AI-generated text
    instrumentRationale: Array<{
      instrumentId: string;
      rationale: string;
      allocationReason: string;
    }>;
    riskReturnTradeoff: {
      expectedReturn: number;
      expectedVolatility: number;
      sharpeRatio: number;
      explanation: string;
    };
    alternatives: Array<{
      name: string;
      allocation: object;
      tradeoffs: string;
    }>;
    modelTransparency: {
      algorithm: string;
      version: string;
      assumptions: Array<string>;
    };
    dataSources: Array<{
      name: string;
      type: string;
      lastUpdated: Timestamp;
    }>;
    confidenceScore: number; // 0-100
  };
  timestamp: Timestamp;
}
```

---

## V. TAX OPTIMIZATION ENGINE

### 5.1 Nigerian Tax Rules Engine

```dart
class NigerianTaxOptimizationEngine {
  final TaxRulesService _taxRules;
  
  Future<TaxAnalysis> analyzeTaxImplications({
    required Portfolio portfolio,
    required UserProfile profile,
  }) async {
    // Calculate current tax liability
    final currentTax = await _calculateCurrentTax(portfolio, profile);
    
    // Identify optimization opportunities
    final opportunities = await _identifyOpportunities(portfolio, profile);
    
    // Generate recommendations
    final recommendations = await _generateRecommendations(
      portfolio,
      profile,
      opportunities,
    );
    
    // Calculate potential savings
    final potentialSavings = await _calculateSavings(
      currentTax,
      recommendations,
    );
    
    return TaxAnalysis(
      currentTaxLiability: currentTax,
      potentialSavings: potentialSavings,
      opportunities: opportunities,
      recommendations: recommendations,
      afterTaxReturns: await _calculateAfterTaxReturns(portfolio, profile),
    );
  }
  
  Future<double> _calculateCurrentTax(
    Portfolio portfolio,
    UserProfile profile,
  ) async {
    double totalTax = 0.0;
    
    for (var holding in portfolio.holdings) {
      // Capital gains tax (10% on gains > ₦100,000)
      if (holding.unrealizedGains > 100000) {
        totalTax += holding.unrealizedGains * 0.10;
      }
      
      // Dividend withholding tax (10%)
      if (holding.dividends > 0) {
        totalTax += holding.dividends * 0.10;
      }
      
      // Interest income tax (based on tax bracket)
      if (holding.interestIncome > 0) {
        final taxRate = await _getTaxRate(profile.taxBracket);
        totalTax += holding.interestIncome * taxRate;
      }
    }
    
    return totalTax;
  }
  
  Future<List<TaxOpportunity>> _identifyOpportunities(
    Portfolio portfolio,
    UserProfile profile,
  ) async {
    final opportunities = <TaxOpportunity>[];
    
    // Tax-loss harvesting
    final lossHoldings = portfolio.holdings
        .where((h) => h.unrealizedLosses > 0)
        .toList();
    
    if (lossHoldings.isNotEmpty) {
      opportunities.add(TaxOpportunity(
        type: TaxOpportunityType.taxLossHarvesting,
        description: 'Sell losing positions to offset gains',
        potentialSavings: lossHoldings.fold(
          0.0,
          (sum, h) => sum + h.unrealizedLosses * 0.10,
        ),
        action: 'Sell ${lossHoldings.length} positions with losses',
      ));
    }
    
    // Pension contribution optimization
    if (profile.age < 50 && profile.annualIncome > 0) {
      final maxPensionContribution = profile.annualIncome * 0.08; // 8% limit
      opportunities.add(TaxOpportunity(
        type: TaxOpportunityType.pensionContribution,
        description: 'Increase pension contributions for tax deduction',
        potentialSavings: maxPensionContribution * await _getTaxRate(profile.taxBracket),
        action: 'Contribute up to ₦${maxPensionContribution.toStringAsFixed(0)} to pension',
      ));
    }
    
    return opportunities;
  }
}

enum TaxOpportunityType {
  taxLossHarvesting,
  pensionContribution,
  taxEfficientRebalancing,
  dividendTiming,
}
```

### 5.2 Firestore Schema

```typescript
// taxAnalyses collection
{
  userId: string;
  portfolioId: string;
  analysis: {
    currentTaxLiability: number;
    potentialSavings: number;
    afterTaxReturns: number;
    opportunities: Array<{
      type: string;
      description: string;
      potentialSavings: number;
      action: string;
    }>;
  };
  timestamp: Timestamp;
  nextReviewDate: Timestamp;
}
```

---

## VI. PREDICTIVE ALERTS SYSTEM

### 6.1 Alert Engine

```dart
class PredictiveAlertsService {
  final PortfolioService _portfolio;
  final MarketDataService _marketData;
  final AIService _ai;
  
  Stream<Alert> monitorPortfolio(String userId) async* {
    // Check for alerts every hour
    await for (final _ in Stream.periodic(Duration(hours: 1))) {
      final alerts = await _checkForAlerts(userId);
      for (final alert in alerts) {
        yield alert;
      }
    }
  }
  
  Future<List<Alert>> _checkForAlerts(String userId) async {
    final alerts = <Alert>[];
    final portfolio = await _portfolio.getPortfolio(userId);
    final goals = await _getGoals(userId);
    
    // Portfolio drift prediction
    final driftAlert = await _checkPortfolioDrift(portfolio);
    if (driftAlert != null) alerts.add(driftAlert);
    
    // Goal shortfall prediction
    for (final goal in goals) {
      final shortfallAlert = await _checkGoalShortfall(goal, portfolio);
      if (shortfallAlert != null) alerts.add(shortfallAlert);
    }
    
    // Tax optimization opportunity
    final taxAlert = await _checkTaxOpportunity(userId);
    if (taxAlert != null) alerts.add(taxAlert);
    
    // Market regime change
    final regimeAlert = await _checkMarketRegime(portfolio);
    if (regimeAlert != null) alerts.add(regimeAlert);
    
    return alerts;
  }
  
  Future<Alert?> _checkPortfolioDrift(Portfolio portfolio) async {
    // Predict drift using time-series forecasting
    final currentDrift = await _calculateDrift(portfolio);
    final predictedDrift = await _forecastDrift(portfolio, days: 14);
    
    if (predictedDrift > 0.05) { // 5% threshold
      return Alert(
        type: AlertType.portfolioDrift,
        severity: AlertSeverity.medium,
        title: 'Portfolio Drift Warning',
        message: await _generateDriftMessage(portfolio, predictedDrift),
        recommendedActions: await _generateDriftActions(portfolio),
        predictedDate: DateTime.now().add(Duration(days: 14)),
      );
    }
    
    return null;
  }
  
  Future<Alert?> _checkGoalShortfall(Goal goal, Portfolio portfolio) async {
    // Project goal progress using Monte Carlo
    final projection = await _projectGoalProgress(goal, portfolio, months: 6);
    
    if (projection.expectedShortfall > goal.targetAmount * 0.10) {
      return Alert(
        type: AlertType.goalShortfall,
        severity: AlertSeverity.high,
        title: 'Goal Shortfall Risk',
        message: await _generateShortfallMessage(goal, projection),
        recommendedActions: await _generateShortfallActions(goal, projection),
        predictedDate: DateTime.now().add(Duration(days: 180)),
      );
    }
    
    return null;
  }
}
```

### 6.2 Firestore Schema

```typescript
// alerts collection
{
  userId: string;
  type: 'portfolio_drift' | 'goal_shortfall' | 'tax_opportunity' | 'market_regime';
  severity: 'low' | 'medium' | 'high' | 'critical';
  title: string;
  message: string;
  recommendedActions: Array<string>;
  predictedDate: Timestamp;
  status: 'active' | 'acknowledged' | 'resolved' | 'dismissed';
  timestamp: Timestamp;
}
```

---

## VII. DEMO MODE IMPLEMENTATION

### 7.1 Demo Service

```dart
class DemoModeService {
  final FirestoreService _firestore;
  
  Future<void> loadDemoScenario(String scenarioId) async {
    final scenario = await _getScenario(scenarioId);
    
    // Load pre-seeded data
    await _loadUserData(scenario.userData);
    await _loadPortfolioData(scenario.portfolioData);
    await _loadMarketData(scenario.marketData);
    await _loadAIData(scenario.aiData);
    
    // Set time travel date (if applicable)
    if (scenario.timeTravelDate != null) {
      await _setTimeTravelDate(scenario.timeTravelDate);
    }
  }
  
  Future<void> _setTimeTravelDate(DateTime date) async {
    // Override market data service to return historical data
    // Override portfolio calculations to use historical values
    // This allows "time travel" in demos
  }
}

class DemoScenario {
  final String id;
  final String name;
  final String description;
  final Map<String, dynamic> userData;
  final Map<String, dynamic> portfolioData;
  final Map<String, dynamic> marketData;
  final Map<String, dynamic> aiData;
  final DateTime? timeTravelDate;
}
```

### 7.2 Pre-Baked Scenarios

```dart
final demoScenarios = {
  'perfect_journey': DemoScenario(
    id: 'perfect_journey',
    name: 'Perfect User Journey',
    description: 'Onboarding → Risk Profiling → Portfolio → Growth',
    userData: {
      'name': 'Adebayo Okafor',
      'age': 32,
      'income': 5000000, // ₦5M annually
      'riskProfile': 'Moderate',
    },
    portfolioData: {
      'initialValue': 2000000, // ₦2M
      'currentValue': 2500000, // ₦2.5M (6 months later)
      'holdings': [...],
    },
    marketData: {
      'timeRange': '2024-01-01 to 2024-06-30',
      'marketPerformance': 'bull_market',
    },
    timeTravelDate: DateTime(2024, 6, 30),
  ),
  
  'crisis_management': DemoScenario(
    id: 'crisis_management',
    name: 'Crisis Management',
    description: 'Market crash → AI intervention → Recovery',
    // ... scenario data
  ),
};
```

---

## VIII. FIREBASE CLOUD FUNCTIONS

### 8.1 Scheduled Functions

```typescript
// functions/src/scheduled/healthScoreRecalculation.ts
export const recalculateHealthScores = functions.pubsub
  .schedule('every 24 hours')
  .onRun(async (context) => {
    const users = await admin.firestore().collection('users').get();
    
    for (const userDoc of users.docs) {
      const userId = userDoc.id;
      const portfolio = await getPortfolio(userId);
      const goals = await getGoals(userId);
      
      const healthScore = await calculateHealthScore(portfolio, goals);
      
      await admin.firestore()
        .collection('healthScores')
        .doc(userId)
        .set({
          score: healthScore.score,
          metrics: healthScore.metrics,
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
        });
    }
  });

// functions/src/scheduled/rebalancingCheck.ts
export const checkRebalancing = functions.pubsub
  .schedule('every 6 hours')
  .onRun(async (context) => {
    const portfolios = await admin.firestore()
      .collection('portfolios')
      .where('autoRebalance', '==', true)
      .get();
    
    for (const portfolioDoc of portfolios.docs) {
      const portfolio = portfolioDoc.data();
      const drift = await calculateDrift(portfolio);
      
      if (drift > 0.05) { // 5% threshold
        await triggerRebalancing(portfolioDoc.id, drift);
      }
    }
  });
```

---

## IX. SECURITY IMPLEMENTATIONS

### 9.1 API Security

```dart
class SecureAPIService {
  final FirebaseAppCheck _appCheck;
  final FirebaseAuth _auth;
  
  Future<Map<String, dynamic>> makeSecureRequest(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    // Verify App Check token
    final appCheckToken = await _appCheck.getToken();
    if (appCheckToken == null) {
      throw SecurityException('App Check verification failed');
    }
    
    // Get auth token
    final user = _auth.currentUser;
    if (user == null) {
      throw AuthException('User not authenticated');
    }
    final idToken = await user.getIdToken();
    
    // Sign request
    final signature = await _signRequest(endpoint, data, idToken);
    
    // Make request with headers
    final response = await http.post(
      Uri.parse(endpoint),
      headers: {
        'Authorization': 'Bearer $idToken',
        'X-App-Check-Token': appCheckToken,
        'X-Request-Signature': signature,
      },
      body: jsonEncode(data),
    );
    
    return jsonDecode(response.body);
  }
}
```

---

## X. PERFORMANCE OPTIMIZATIONS

### 10.1 Caching Strategy

```dart
class CacheService {
  final HiveInterface _hive;
  
  Future<T?> getCached<T>(String key, {Duration? ttl}) async {
    final box = await _hive.openBox('cache');
    final cached = box.get(key);
    
    if (cached == null) return null;
    
    final cacheEntry = CacheEntry<T>.fromJson(cached);
    
    if (ttl != null && 
        DateTime.now().difference(cacheEntry.timestamp) > ttl) {
      await box.delete(key);
      return null;
    }
    
    return cacheEntry.data;
  }
  
  Future<void> setCached<T>(String key, T data) async {
    final box = await _hive.openBox('cache');
    await box.put(key, CacheEntry(
      data: data,
      timestamp: DateTime.now(),
    ).toJson());
  }
}

// Usage in services
class PortfolioService {
  final CacheService _cache;
  
  Future<Portfolio> getPortfolio(String userId) async {
    // Try cache first
    final cached = await _cache.getCached<Portfolio>(
      'portfolio_$userId',
      ttl: Duration(minutes: 5),
    );
    
    if (cached != null) return cached;
    
    // Fetch from Firestore
    final portfolio = await _fetchFromFirestore(userId);
    
    // Cache it
    await _cache.setCached('portfolio_$userId', portfolio);
    
    return portfolio;
  }
}
```

---

This technical guide provides detailed implementation specifications for the priority enhancements. Each section includes:

1. **Architecture**: Service structure and responsibilities
2. **Data Models**: Firestore schema extensions
3. **Algorithms**: Core logic implementations
4. **Integration Points**: How components interact

Use this as a reference when implementing the enhancements outlined in the Expert Recommendations document.

