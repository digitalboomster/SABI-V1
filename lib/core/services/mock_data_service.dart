import 'package:flutter/foundation.dart';
import 'dart:math' as math;
import '../../features/portfolio/models/portfolio_holding.dart' as holdings;
import '../../features/portfolio/models/portfolio_allocation.dart';
import '../../features/risk_profiling/models/risk_question.dart';
import '../../core/providers/savings_provider.dart';
import '../../core/di/service_locator.dart';
import '../../features/portfolio/repositories/firestore_portfolio_repository.dart';
import 'asset_data_service.dart';

/// Mock Data Service for Presentation/Demo Mode
/// Provides consistent mock data throughout the app
class MockDataService {
  static final MockDataService _instance = MockDataService._internal();
  factory MockDataService() => _instance;
  MockDataService._internal();

  final _random = math.Random(42); // Fixed seed for consistency
  final _assetDataService = AssetDataService();

  /// Calculate realistic current price and gain/loss for a holding
  /// Simulates holding purchased 6 months ago with realistic performance
  holdings.PortfolioHolding _createHoldingWithPerformance({
    required String symbol,
    required String name,
    required String type,
    required int shares,
    required double purchasePrice,
    required double allocation,
  }) {
    // Generate price history from 6 months ago to now
    // This simulates the purchase happening 6 months ago
    final purchaseDate = DateTime.now().subtract(const Duration(days: 180));
    final history = _assetDataService.generatePriceHistory(
      symbol: symbol,
      days: 180, // 6 months
      startDate: purchaseDate,
    );
    
    // Current price is the last price in history
    final currentPrice = history.isNotEmpty 
        ? history.last.price 
        : _assetDataService.getBasePrice(symbol);
    
    // For bonds and cash, keep price stable (minimal change)
    final metadata = _assetDataService.getAssetMetadata(symbol);
    final isStable = metadata?.type == 'Bond' || metadata?.type == 'Cash';
    final finalCurrentPrice = isStable 
        ? purchasePrice * (1.0 + (_random.nextDouble() * 0.02 - 0.01)) // ±1% for stability
        : currentPrice;
    
    // Calculate gain/loss
    final gainLoss = _assetDataService.calculateGainLoss(
      purchasePrice: purchasePrice,
      currentPrice: finalCurrentPrice,
      shares: shares,
    );
    
    final gainLossPercent = _assetDataService.calculateGainLossPercent(
      purchasePrice: purchasePrice,
      currentPrice: finalCurrentPrice,
    );
    
    return holdings.PortfolioHolding(
      symbol: symbol,
      name: name,
      type: type,
      shares: shares,
      currentPrice: finalCurrentPrice,
      purchasePrice: purchasePrice,
      totalValue: finalCurrentPrice * shares,
      totalCost: purchasePrice * shares,
      gainLoss: gainLoss,
      gainLossPercent: gainLossPercent,
      allocation: allocation,
    );
  }

  /// Persona model for demo portfolios
  static const _personas = <_MockPersona>[
    _MockPersona(
      id: 'safe_steady',
      name: 'Safe & Steady',
      riskCategory: 'Conservative',
      tagline: 'Calm portfolio built for steady income.',
      expectedReturn: 0.07,
      expectedVol: 0.08,
      perf1Y3Y5Y: [0.05, 0.12, 0.22],
    ),
    _MockPersona(
      id: 'balanced_core',
      name: 'Balanced Core',
      riskCategory: 'Moderate',
      tagline: 'Balanced growth and stability.',
      expectedReturn: 0.10,
      expectedVol: 0.14,
      perf1Y3Y5Y: [0.08, 0.18, 0.36],
    ),
    _MockPersona(
      id: 'tech_growth',
      name: 'Tech Growth',
      riskCategory: 'Aggressive',
      tagline: 'Brave, growth-tilted with tech/EM.',
      expectedReturn: 0.14,
      expectedVol: 0.22,
      perf1Y3Y5Y: [0.15, 0.32, 0.60],
    ),
  ];

  _MockPersona get defaultPersona => _personas[1]; // Balanced Core

  _MockPersona personaById(String id) =>
      _personas.firstWhere((p) => p.id == id, orElse: () => defaultPersona);

  PersonaProfile getPersonaProfile(String id) {
    final p = personaById(id);
    final rec = _buildRecommendationForRisk(
      RiskProfile(
        overallRiskScore: 0.6,
        riskCategory: p.riskCategory,
        dimensionScores: const {},
        detectedBiases: const [],
        personalizedRecommendation: 'Demo persona',
      ),
    );
    return PersonaProfile(
      id: p.id,
      name: p.name,
      tagline: p.tagline,
      riskCategory: p.riskCategory,
      expectedReturn: p.expectedReturn,
      expectedVol: p.expectedVol,
      perf1Y3Y5Y: p.perf1Y3Y5Y,
      recommendation: rec,
    );
  }

  /// Seed all mock data for presentation
  Future<void> seedAllMockData({String userId = 'demo-user'}) async {
    debugPrint('🎬 Seeding all mock data for presentation...');
    
    try {
      // 1. Seed Portfolio
      await _seedPortfolio(userId);
      
      // 2. Seed Savings only if repository is empty (web mock is pre-seeded).
      final savingsRepo = ServiceLocator().savingsRepository;
      final existingProducts = await savingsRepo.getAllProducts();
      if (existingProducts.isEmpty) {
        final savingsProvider = SavingsProvider();
        if (savingsProvider.currentProducts.isEmpty) {
          await savingsProvider.seedDemoData(userId: userId);
        }
      }
      
      // 3. Seed Goals
      await _seedGoals(userId);
      
      // 4. Seed Transactions
      await _seedTransactions(userId);
      
      debugPrint('✅ All mock data seeded successfully');
    } catch (e) {
      debugPrint('❌ Error seeding mock data: $e');
      rethrow;
    }
  }

  /// Build a mock recommendation based on risk profile category
  PortfolioRecommendation _buildRecommendationForRisk(RiskProfile riskProfile) {
    final category = riskProfile.riskCategory.toLowerCase();

    if (category.contains('conservative')) {
      return PortfolioRecommendation(
        riskCategory: 'Conservative',
        rationale: 'Capital preservation with steady income using high-quality bonds and defensive equities.',
        expectedReturn: 0.07,
        expectedVolatility: 0.08,
        allocations: [
          PortfolioAllocation(
            assetClass: 'Investment Grade Bonds',
            percentage: 45,
            description: 'Short-to-intermediate duration sovereigns and IG corporates.',
            icon: 'bond',
            holdings: [
              holdings.PortfolioHolding(
                symbol: 'NIGBOND10Y',
                name: 'Nigeria Sovereign 10Y',
                type: 'Bond',
                shares: 10,
                currentPrice: 1000,
                purchasePrice: 1000,
                totalValue: 10000,
                totalCost: 10000,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 45,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Global Equities',
            percentage: 25,
            description: 'Defensive global ETFs tilted to dividends and low volatility.',
            icon: 'stocks',
            holdings: [
              _createHoldingWithPerformance(
                symbol: 'VIG',
                name: 'Vanguard Dividend Appreciation',
                type: 'ETF',
                shares: 8,
                purchasePrice: 170,
                allocation: 15,
              ),
              _createHoldingWithPerformance(
                symbol: 'SPLV',
                name: 'Invesco S&P 500 Low Volatility',
                type: 'ETF',
                shares: 12,
                purchasePrice: 65,
                allocation: 10,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Local Equities',
            percentage: 10,
            description: 'Nigerian large caps with stable cash flows.',
            icon: 'stocks',
            holdings: [
              _createHoldingWithPerformance(
                symbol: 'MTNN',
                name: 'MTN Nigeria',
                type: 'Stock',
                shares: 20,
                purchasePrice: 240,
                allocation: 6,
              ),
              _createHoldingWithPerformance(
                symbol: 'GTCO',
                name: 'GTCO Holdings',
                type: 'Stock',
                shares: 40,
                purchasePrice: 38,
                allocation: 4,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Real Assets',
            percentage: 15,
            description: 'REITs and infrastructure for inflation hedge.',
            icon: 'real_estate',
            holdings: [
              _createHoldingWithPerformance(
                symbol: 'VNQ',
                name: 'Vanguard Real Estate ETF',
                type: 'ETF',
                shares: 10,
                purchasePrice: 85,
                allocation: 9,
              ),
              _createHoldingWithPerformance(
                symbol: 'IFRA',
                name: 'iShares US Infrastructure',
                type: 'ETF',
                shares: 12,
                purchasePrice: 36,
                allocation: 6,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Cash & T-Bills',
            percentage: 5,
            description: 'T-bills/treasuries for liquidity.',
            icon: 'cash',
            holdings: [
              _createHoldingWithPerformance(
                symbol: 'TBILL-91D',
                name: '91-Day T-Bill',
                type: 'Cash',
                shares: 1,
                purchasePrice: 100000,
                allocation: 5,
              ),
            ],
          ),
        ],
      );
    }

    if (category.contains('aggressive')) {
      return PortfolioRecommendation(
        riskCategory: 'Aggressive',
        rationale: 'Growth-focused with higher equity and emerging markets tilt, plus alternatives for convexity.',
        expectedReturn: 0.14,
        expectedVolatility: 0.22,
        allocations: [
          PortfolioAllocation(
            assetClass: 'Global Equities',
            percentage: 45,
            description: 'Broad global exposure with factor tilts (quality, momentum).',
            icon: 'stocks',
            holdings: [
              _createHoldingWithPerformance(
                symbol: 'VT',
                name: 'Vanguard Total World Stock',
                type: 'ETF',
                shares: 20,
                purchasePrice: 110,
                allocation: 20,
              ),
              _createHoldingWithPerformance(
                symbol: 'QQQ',
                name: 'Invesco QQQ',
                type: 'ETF',
                shares: 8,
                purchasePrice: 430,
                allocation: 15,
              ),
              _createHoldingWithPerformance(
                symbol: 'IWD',
                name: 'iShares Russell 1000 Value',
                type: 'ETF',
                shares: 10,
                purchasePrice: 175,
                allocation: 10,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Emerging Markets',
            percentage: 15,
            description: 'EM blend with Nigeria/Frontier tilt.',
            icon: 'em',
            holdings: [
              _createHoldingWithPerformance(
                symbol: 'EEM',
                name: 'iShares MSCI Emerging Markets',
                type: 'ETF',
                shares: 15,
                purchasePrice: 40,
                allocation: 9,
              ),
              _createHoldingWithPerformance(
                symbol: 'NSE30',
                name: 'Nigerian Stock Exchange 30',
                type: 'ETF',
                shares: 30,
                purchasePrice: 25,
                allocation: 6,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Thematic / Tech',
            percentage: 10,
            description: 'AI, cloud, and cybersecurity thematic exposure.',
            icon: 'ai',
            holdings: [
              _createHoldingWithPerformance(
                symbol: 'CIBR',
                name: 'First Trust Cybersecurity',
                type: 'ETF',
                shares: 10,
                purchasePrice: 50,
                allocation: 5,
              ),
              _createHoldingWithPerformance(
                symbol: 'BOTZ',
                name: 'Global X Robotics & AI',
                type: 'ETF',
                shares: 12,
                purchasePrice: 30,
                allocation: 5,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Fixed Income (Stability Sleeve)',
            percentage: 15,
            description: 'Short-duration IG bonds for ballast.',
            icon: 'bond',
            holdings: [
              _createHoldingWithPerformance(
                symbol: 'IGSB',
                name: 'iShares 1-5 Year IG Corporate Bond',
                type: 'ETF',
                shares: 15,
                purchasePrice: 52,
                allocation: 10,
              ),
              _createHoldingWithPerformance(
                symbol: 'SHY',
                name: 'iShares 1-3 Year Treasury',
                type: 'ETF',
                shares: 10,
                purchasePrice: 83,
                allocation: 5,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Alternatives',
            percentage: 15,
            description: 'Hedge/inflation sleeve: gold, commodities, and managed futures.',
            icon: 'alt',
            holdings: [
              _createHoldingWithPerformance(
                symbol: 'GLD',
                name: 'SPDR Gold Shares',
                type: 'ETF',
                shares: 6,
                purchasePrice: 190,
                allocation: 6,
              ),
              _createHoldingWithPerformance(
                symbol: 'DBC',
                name: 'Invesco DB Commodity Index',
                type: 'ETF',
                shares: 12,
                purchasePrice: 25,
                allocation: 4,
              ),
              _createHoldingWithPerformance(
                symbol: 'KMLM',
                name: 'KFA Mount Lucas Managed Futures',
                type: 'ETF',
                shares: 8,
                purchasePrice: 34,
                allocation: 5,
              ),
            ],
          ),
        ],
      );
    }

    // Default: Moderate (balanced)
    return PortfolioRecommendation(
      riskCategory: 'Moderate',
      rationale: 'Balanced blend of global equities, local exposure, and income for smoother ride.',
      expectedReturn: 0.10,
      expectedVolatility: 0.14,
      allocations: [
        PortfolioAllocation(
          assetClass: 'Global Equities',
          percentage: 35,
          description: 'Core world equity exposure with factor balance.',
          icon: 'stocks',
          holdings: [
            _createHoldingWithPerformance(
              symbol: 'VT',
              name: 'Vanguard Total World Stock',
              type: 'ETF',
              shares: 18,
              purchasePrice: 110,
              allocation: 20,
            ),
            _createHoldingWithPerformance(
              symbol: 'IWD',
              name: 'iShares Russell 1000 Value',
              type: 'ETF',
              shares: 8,
              purchasePrice: 175,
              allocation: 10,
            ),
            _createHoldingWithPerformance(
              symbol: 'IWP',
              name: 'iShares Russell 2000 Growth',
              type: 'ETF',
              shares: 6,
              purchasePrice: 110,
              allocation: 5,
            ),
          ],
        ),
        PortfolioAllocation(
          assetClass: 'Local Equities',
          percentage: 15,
          description: 'Nigerian large/mid caps for home-market capture.',
          icon: 'stocks',
          holdings: [
            _createHoldingWithPerformance(
              symbol: 'MTNN',
              name: 'MTN Nigeria',
              type: 'Stock',
              shares: 16,
              purchasePrice: 240,
              allocation: 9,
            ),
            _createHoldingWithPerformance(
              symbol: 'GTCO',
              name: 'GTCO Holdings',
              type: 'Stock',
              shares: 30,
              purchasePrice: 38,
              allocation: 6,
            ),
          ],
        ),
        PortfolioAllocation(
          assetClass: 'Fixed Income',
          percentage: 25,
          description: 'Blend of sovereign and IG corporate bonds for stability.',
          icon: 'bond',
          holdings: [
            _createHoldingWithPerformance(
              symbol: 'NIGBOND5Y',
              name: 'Nigeria Sovereign 5Y',
              type: 'Bond',
              shares: 12,
              purchasePrice: 1000,
              allocation: 15,
            ),
            _createHoldingWithPerformance(
              symbol: 'LQD',
              name: 'iShares iBoxx IG Corporate Bond',
              type: 'ETF',
              shares: 10,
              purchasePrice: 105,
              allocation: 10,
            ),
          ],
        ),
        PortfolioAllocation(
          assetClass: 'Real Assets',
          percentage: 15,
          description: 'REITs and infrastructure for income and inflation hedge.',
          icon: 'real_estate',
          holdings: [
            _createHoldingWithPerformance(
              symbol: 'VNQ',
              name: 'Vanguard Real Estate ETF',
              type: 'ETF',
              shares: 8,
              purchasePrice: 85,
              allocation: 8,
            ),
            _createHoldingWithPerformance(
              symbol: 'IFRA',
              name: 'iShares US Infrastructure',
              type: 'ETF',
              shares: 10,
              purchasePrice: 36,
              allocation: 7,
            ),
          ],
        ),
        PortfolioAllocation(
          assetClass: 'Cash & T-Bills',
          percentage: 10,
          description: 'Liquidity sleeve for rebalancing and drawdowns.',
          icon: 'cash',
          holdings: [
            _createHoldingWithPerformance(
              symbol: 'TBILL-182D',
              name: '182-Day T-Bill',
              type: 'Cash',
              shares: 1,
              purchasePrice: 200000,
              allocation: 10,
            ),
          ],
        ),
      ],
    );
  }

  /// Create a mock portfolio directly from a predefined persona id
  Future<holdings.PortfolioSummary> createMockPortfolioFromPersona(
    String personaId, {
    double initialInvestment = 2000000.0,
  }) async {
    final persona = personaById(personaId);
    final rec = _buildRecommendationForRisk(
      RiskProfile(
        overallRiskScore: 0.6,
        riskCategory: persona.riskCategory,
        dimensionScores: const {},
        detectedBiases: const [],
        personalizedRecommendation: 'Demo persona',
      ),
    );
    final repo = ServiceLocator().portfolioRepository;
    final portfolio = await repo.createPortfolioFromRecommendation(
      recommendation: rec,
      initialInvestment: initialInvestment,
    );
    return portfolio;
  }

  /// Expose recommendation for a given risk category (demo/public)
  PortfolioRecommendation getRecommendationForCategory(String riskCategory) {
    return _buildRecommendationForRisk(
      RiskProfile(
        overallRiskScore: 0.6,
        riskCategory: riskCategory,
        dimensionScores: const {},
        detectedBiases: const [],
        personalizedRecommendation: 'Demo persona',
      ),
    );
  }

  /// Create a mock portfolio from risk profile
  Future<holdings.PortfolioSummary> createMockPortfolio({
    required RiskProfile riskProfile,
    double initialInvestment = 2000000.0, // ₦2M
    String userId = 'demo-user',
  }) async {
    debugPrint('📊 Creating mock portfolio...');
    
    final repository = ServiceLocator().portfolioRepository;
    
    // Generate mock recommendation based on risk profile (no external APIs)
    final recommendation = _buildRecommendationForRisk(riskProfile);
    
    // Create portfolio from recommendation
    final portfolio = await repository.createPortfolioFromRecommendation(
      recommendation: recommendation,
      initialInvestment: initialInvestment,
    );
    
    debugPrint('✅ Mock portfolio created: ₦${portfolio.totalValue.toStringAsFixed(2)}');
    return portfolio;
  }

  /// Seed portfolio data
  Future<void> _seedPortfolio(String userId) async {
    try {
      final repository = ServiceLocator().portfolioRepository;
      
      // Check if portfolio already exists
      if (repository is FirestorePortfolioRepository) {
        final exists = await repository.hasPortfolioAsync();
        if (exists) {
          debugPrint('📊 Portfolio already exists, skipping seed');
          return;
        }
      }
      
      // Create a moderate risk profile for demo
      final riskProfile = RiskProfile(
        overallRiskScore: 0.55, // Moderate
        riskCategory: 'Moderate',
        dimensionScores: {
          RiskQuestionType.investmentExperience: 0.6,
          RiskQuestionType.riskTolerance: 0.55,
          RiskQuestionType.timeHorizon: 0.7,
          RiskQuestionType.financialGoals: 0.5,
          RiskQuestionType.marketVolatility: 0.5,
          RiskQuestionType.lossAversion: 0.45,
        },
        detectedBiases: ['loss_aversion', 'recency_bias'],
        personalizedRecommendation: 'Moderate risk portfolio with balanced allocation across stocks, bonds, and real estate.',
      );
      
      // Create portfolio
      await createMockPortfolio(
        riskProfile: riskProfile,
        initialInvestment: 2000000.0,
        userId: userId,
      );
      
      debugPrint('✅ Portfolio seeded');
    } catch (e) {
      debugPrint('⚠️ Error seeding portfolio: $e');
      // Don't throw - portfolio might already exist
    }
  }

  /// Seed goals data
  Future<void> _seedGoals(String userId) async {
    try {
      // Goals seeding is handled by GoalsProvider
      // This is a placeholder for future goal seeding
      
      debugPrint('✅ Goals seeding skipped (handled by GoalsProvider)');
    } catch (e) {
      debugPrint('⚠️ Error seeding goals: $e');
    }
  }

  /// Seed transaction history
  Future<void> _seedTransactions(String userId) async {
    try {
      // Transactions are already seeded with savings products
      // This is just a placeholder for future transaction seeding
      
      debugPrint('✅ Transactions seeded');
    } catch (e) {
      debugPrint('⚠️ Error seeding transactions: $e');
    }
  }

  /// Generate mock performance data
  List<holdings.PerformanceDataPoint> generateMockPerformance({
    required DateTime startDate,
    required DateTime endDate,
    required double initialValue,
    double volatility = 0.15,
  }) {
    final data = <holdings.PerformanceDataPoint>[];
    final days = endDate.difference(startDate).inDays;
    double currentValue = initialValue;
    final dailyVolatility = volatility / math.sqrt(252); // Annual to daily
    final dailyTrend = 0.0003; // Slight upward trend
    
    for (int i = 0; i <= days; i++) {
      final date = startDate.add(Duration(days: i));
      
      // Use Box-Muller transform for normal distribution
      var u1 = _random.nextDouble();
      final u2 = _random.nextDouble();
      if (u1 == 0) u1 = 0.0001;
      final z = math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
      
      final randomChange = z * dailyVolatility;
      final trendComponent = dailyTrend;
      final change = currentValue * (randomChange + trendComponent);
      
      currentValue = math.max(currentValue + change, initialValue * 0.7); // Floor at 70%
      
      data.add(holdings.PerformanceDataPoint(
        date: date,
        value: currentValue,
        change: change,
      ));
    }
    
    return data;
  }

  /// Generate mock market data
  Map<String, dynamic> generateMockMarketData() {
    return {
      'ngxIndex': 45000 + (_random.nextDouble() * 5000),
      'usdNgnRate': 1500 + (_random.nextDouble() * 100),
      'inflationRate': 20.5 + (_random.nextDouble() * 2),
      'treasuryBillRate': 18.5 + (_random.nextDouble() * 1),
    };
  }
}

class _MockPersona {
  final String id;
  final String name;
  final String riskCategory;
  final String tagline;
  final double expectedReturn;
  final double expectedVol;
  final List<double> perf1Y3Y5Y;

  const _MockPersona({
    required this.id,
    required this.name,
    required this.riskCategory,
    required this.tagline,
    required this.expectedReturn,
    required this.expectedVol,
    required this.perf1Y3Y5Y,
  });
}

class PersonaProfile {
  final String id;
  final String name;
  final String riskCategory;
  final String tagline;
  final double expectedReturn;
  final double expectedVol;
  final List<double> perf1Y3Y5Y;
  final PortfolioRecommendation recommendation;

  const PersonaProfile({
    required this.id,
    required this.name,
    required this.riskCategory,
    required this.tagline,
    required this.expectedReturn,
    required this.expectedVol,
    required this.perf1Y3Y5Y,
    required this.recommendation,
  });
}

