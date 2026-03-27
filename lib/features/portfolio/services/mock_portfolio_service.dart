import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/mock_portfolio.dart';
import '../models/portfolio_allocation.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../services/portfolio_service.dart';

/// Mock Portfolio Service
/// Generates and manages simulated portfolios for learning
class MockPortfolioService {
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;
  final PortfolioService _portfolioService = PortfolioService();

  FirebaseFirestore get _firebaseFirestore {
    _firestore ??= FirebaseFirestore.instance;
    return _firestore!;
  }

  FirebaseAuth get _firebaseAuth {
    _auth ??= FirebaseAuth.instance;
    return _auth!;
  }

  String get _userId => _firebaseAuth.currentUser?.uid ?? '';

  CollectionReference get _mockPortfoliosCollection {
    if (_userId.isEmpty) {
      throw Exception('User must be authenticated');
    }
    return _firebaseFirestore
        .collection('users')
        .doc(_userId)
        .collection('mock_portfolios');
  }

  /// Generate mock portfolio based on risk tolerance and goal
  Future<MockPortfolio> generateMockPortfolio({
    required double riskTolerance, // 0-100
    required String investmentGoal, // Retirement, Property, Education, etc.
    double initialInvestment = 10000.0,
  }) async {
    // Create risk profile from tolerance
    final riskProfile = RiskProfile(
      userId: _userId,
      overallRiskScore: riskTolerance,
      riskCategory: _getRiskCategory(riskTolerance),
      dimensionScores: {
        RiskQuestionType.riskTolerance: riskTolerance,
        RiskQuestionType.timeHorizon: _getTimeHorizonForGoal(investmentGoal),
        RiskQuestionType.financialGoals: 70.0,
        RiskQuestionType.investmentExperience: 50.0,
      },
      detectedBiases: [],
      personalizedRecommendation: 'Mock portfolio for $investmentGoal',
    );

    // Generate portfolio recommendation
    final recommendation = await _portfolioService.generateRecommendation(
      riskProfile,
      userId: _userId,
    );

    // Calculate projected returns based on risk
    final projectedReturn1Y = _calculateProjectedReturn(riskTolerance, 1);
    final projectedReturn5Y = _calculateProjectedReturn(riskTolerance, 5);
    final projectedReturn10Y = _calculateProjectedReturn(riskTolerance, 10);
    final dividendYield = _calculateDividendYield(recommendation.allocations);

    final mockPortfolio = MockPortfolio(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: _userId,
      name: '$investmentGoal Portfolio',
      riskTolerance: riskTolerance,
      investmentGoal: investmentGoal,
      initialInvestment: initialInvestment,
      allocations: recommendation.allocations,
      projectedReturn1Y: projectedReturn1Y,
      projectedReturn5Y: projectedReturn5Y,
      projectedReturn10Y: projectedReturn10Y,
      dividendYield: dividendYield,
      createdAt: DateTime.now(),
    );

    return mockPortfolio;
  }

  /// Save mock portfolio
  Future<void> saveMockPortfolio(MockPortfolio portfolio) async {
    await _mockPortfoliosCollection.doc(portfolio.id).set(portfolio.toFirestore());
  }

  /// Get all saved mock portfolios
  Future<List<MockPortfolio>> getSavedPortfolios() async {
    try {
      final snapshot = await _mockPortfoliosCollection
          .orderBy('createdAt', descending: true)
          .get();
      
      return snapshot.docs
          .map((doc) => MockPortfolio.fromFirestore(
                doc.data() as Map<String, dynamic>,
                doc.id,
              ))
          .toList();
    } catch (e) {
      debugPrint('Error getting saved portfolios: $e');
      return [];
    }
  }

  /// Get mock portfolio by ID
  Future<MockPortfolio?> getMockPortfolio(String id) async {
    try {
      final doc = await _mockPortfoliosCollection.doc(id).get();
      if (!doc.exists) return null;
      return MockPortfolio.fromFirestore(doc.data()! as Map<String, dynamic>, doc.id);
    } catch (e) {
      debugPrint('Error getting mock portfolio: $e');
      return null;
    }
  }

  /// Delete mock portfolio
  Future<void> deleteMockPortfolio(String id) async {
    await _mockPortfoliosCollection.doc(id).delete();
  }

  /// Get risk category from tolerance
  String _getRiskCategory(double tolerance) {
    if (tolerance < 30) return 'Conservative';
    if (tolerance < 70) return 'Moderate';
    return 'Aggressive';
  }

  /// Get time horizon based on goal
  double _getTimeHorizonForGoal(String goal) {
    switch (goal.toLowerCase()) {
      case 'retirement':
        return 80.0; // Long-term
      case 'property':
        return 60.0; // Medium-term
      case 'education':
        return 50.0; // Medium-term
      default:
        return 60.0;
    }
  }

  /// Calculate projected return based on risk and years
  double _calculateProjectedReturn(double riskTolerance, int years) {
    // Base return increases with risk
    final baseReturn = 5.0 + (riskTolerance / 100) * 15.0; // 5-20% range
    
    // Compound over years (simplified)
    if (years == 1) return baseReturn;
    if (years == 5) return baseReturn * 4.5; // Approximate compound
    if (years == 10) return baseReturn * 10; // Approximate compound
    
    return baseReturn * years;
  }

  /// Calculate dividend yield from allocations
  double _calculateDividendYield(List<PortfolioAllocation> allocations) {
    // Simplified: stocks and ETFs typically have dividends
    double totalYield = 0.0;
    for (final allocation in allocations) {
      if (allocation.assetClass.toLowerCase().contains('stock') ||
          allocation.assetClass.toLowerCase().contains('etf')) {
        totalYield += allocation.percentage * 0.02; // 2% average dividend
      }
    }
    return totalYield / 100;
  }
}

