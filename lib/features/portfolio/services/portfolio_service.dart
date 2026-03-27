import '../models/portfolio_allocation.dart';
import '../models/portfolio_holding.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../../../core/services/backend_api_service.dart';
import 'package:flutter/foundation.dart';

/// Service for generating AI-optimized portfolio recommendations
class PortfolioService {
  static final PortfolioService _instance = PortfolioService._internal();
  factory PortfolioService() => _instance;
  PortfolioService._internal();

  final BackendApiService _backendApi = BackendApiService();

  /// Generate portfolio recommendation based on risk profile (now via backend)
  Future<PortfolioRecommendation> generateRecommendation(
    RiskProfile riskProfile, {
    String? userId,
    List<Map<String, dynamic>>? goals,
    bool shariah = false,
  }) async {
    // Try backend API first
    if (userId != null && userId.isNotEmpty) {
      try {
        return await _generateRecommendationViaBackend(
          riskProfile,
          userId,
          goals ?? [],
          shariah,
        );
      } catch (e) {
        if (kDebugMode) {
          debugPrint('⚠️ Backend portfolio construction failed, using client-side fallback: $e');
        }
        // Fall back to client-side generation
        return _generateRecommendationClientSide(riskProfile, goals: goals);
      }
    }
    
    // Client-side fallback (when no userId provided or backend unavailable)
    return _generateRecommendationClientSide(riskProfile, goals: goals);
  }

  /// Generate portfolio recommendation using backend API
  Future<PortfolioRecommendation> _generateRecommendationViaBackend(
    RiskProfile riskProfile,
    String userId,
    List<Map<String, dynamic>> goals,
    bool shariah,
  ) async {
    // Convert goals to backend format (include targetAllocation if available)
    final backendGoals = goals.map((goal) {
      final goalMap = {
        'goal_id': goal['goal_id'] ?? goal['id'] ?? '',
        'target_amount': goal['target_amount'] ?? 0.0,
        'horizon_years': goal['horizon_years'] ?? goal['horizon'] ?? 5,
      };
      // Include targetAllocation if present
      if (goal['targetAllocation'] != null) {
        goalMap['target_allocation'] = goal['targetAllocation'];
      }
      return goalMap;
    }).toList();

    // Call backend API
    final response = await _backendApi.constructPortfolio(
      userId: userId,
      riskPersona: riskProfile.riskCategory,
      goals: backendGoals,
      shariah: shariah,
    );

    // Parse backend response
    final portfolioId = response['portfolio_id'] as String? ?? '';
    final allocationsData = response['allocations'] as List? ?? [];
    final expectedReturn = (response['expected_return'] as num? ?? 12.0).toDouble();
    final volatility = (response['volatility'] as num? ?? 10.0).toDouble();

    // Convert backend allocations to PortfolioRecommendation
    final allocations = <PortfolioAllocation>[];
    
    // Group by asset type for now (backend returns asset_id and weight)
    final equityAllocations = <PortfolioHolding>[];
    final bondAllocations = <PortfolioHolding>[];
    double equityWeight = 0.0;
    double bondWeight = 0.0;
    
    for (var alloc in allocationsData) {
      final assetId = alloc['asset_id'] as String? ?? '';
      final weight = (alloc['weight'] as num? ?? 0.0).toDouble() * 100; // Convert to percentage
      
      // Determine asset type from asset_id (simplified - would query asset details in real app)
      if (assetId.contains('equity') || assetId.contains('etf')) {
        equityWeight += weight;
        equityAllocations.add(
          PortfolioHolding(
            symbol: assetId,
            name: assetId.replaceAll('_', ' ').toUpperCase(),
            type: 'Stock',
            shares: 0,
            currentPrice: 0,
            purchasePrice: 0,
            totalValue: 0,
            totalCost: 0,
            gainLoss: 0,
            gainLossPercent: 0,
            allocation: weight,
          ),
        );
      } else if (assetId.contains('bond')) {
        bondWeight += weight;
        bondAllocations.add(
          PortfolioHolding(
            symbol: assetId,
            name: assetId.replaceAll('_', ' ').toUpperCase(),
            type: 'Bond',
            shares: 0,
            currentPrice: 0,
            purchasePrice: 0,
            totalValue: 0,
            totalCost: 0,
            gainLoss: 0,
            gainLossPercent: 0,
            allocation: weight,
          ),
        );
      } else {
        // Money market or other
        allocations.add(
          PortfolioAllocation(
            assetClass: 'Money Market',
            percentage: weight,
            description: 'Money market funds',
            icon: '💵',
            holdings: [
              PortfolioHolding(
                symbol: assetId,
                name: assetId.replaceAll('_', ' ').toUpperCase(),
                type: 'Money Market',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: weight,
              ),
            ],
          ),
        );
      }
    }
    
    // Add equity allocation if any
    if (equityWeight > 0) {
      allocations.add(
        PortfolioAllocation(
          assetClass: 'Equities',
          percentage: equityWeight,
          description: 'Nigerian and global equity funds',
          icon: '📊',
          holdings: equityAllocations,
        ),
      );
    }
    
    // Add bond allocation if any
    if (bondWeight > 0) {
      allocations.add(
        PortfolioAllocation(
          assetClass: 'Bonds & Fixed Income',
          percentage: bondWeight,
          description: 'Government and corporate bonds',
          icon: '📈',
          holdings: bondAllocations,
        ),
      );
    }
    
    // Generate rationale
    final rationale = 'AI-optimized portfolio for ${riskProfile.riskCategory.toLowerCase()} risk tolerance. '
        'Expected annual return: ${expectedReturn.toStringAsFixed(1)}% with ${volatility.toStringAsFixed(1)}% volatility.';
    
    return PortfolioRecommendation(
      riskCategory: riskProfile.riskCategory,
      allocations: allocations,
      rationale: rationale,
      expectedReturn: expectedReturn,
      expectedVolatility: volatility,
    );
  }

  /// Merge goal allocations with risk profile defaults
  /// Returns weighted average allocation based on goal target amounts
  Map<String, double> _mergeGoalAllocations(List<Map<String, dynamic>> goals) {
    final merged = <String, double>{};
    double totalGoalAmount = 0.0;

    // Calculate total goal amount for weighting
    for (final goal in goals) {
      final amount = (goal['target_amount'] ?? goal['targetAmount'] ?? 0.0).toDouble();
      totalGoalAmount += amount;
    }

    if (totalGoalAmount == 0) return {};

    // Weight each goal's allocation by its target amount
    for (final goal in goals) {
      final amount = (goal['target_amount'] ?? goal['targetAmount'] ?? 0.0).toDouble();
      final weight = amount / totalGoalAmount;
      final allocation = goal['targetAllocation'] as Map<String, dynamic>?;

      if (allocation != null) {
        allocation.forEach((assetClass, percentage) {
          final pct = (percentage as num).toDouble();
          merged[assetClass] = (merged[assetClass] ?? 0.0) + (pct * weight);
        });
      }
    }

    // Normalize to 100%
    final total = merged.values.fold(0.0, (sum, val) => sum + val);
    if (total > 0) {
      merged.forEach((key, value) {
        merged[key] = (value / total) * 100;
      });
    }

    return merged;
  }

  /// Generate portfolio recommendation client-side (fallback)
  PortfolioRecommendation _generateRecommendationClientSide(
    RiskProfile riskProfile, {
    List<Map<String, dynamic>>? goals,
  }) {
    // If goals have target allocations, use them to influence the recommendation
    Map<String, double>? goalAllocations;
    if (goals != null && goals.isNotEmpty) {
      goalAllocations = _mergeGoalAllocations(goals);
    }
    if (riskProfile.riskCategory == 'Conservative') {
      return PortfolioRecommendation(
        riskCategory: riskProfile.riskCategory,
        allocations: [
          PortfolioAllocation(
            assetClass: 'Bonds & Fixed Income',
            percentage: 60.0,
            description: 'Government bonds, corporate bonds, treasury bills',
            icon: '📈',
            holdings: [
              PortfolioHolding(
                symbol: 'FGN 2027',
                name: 'Federal Government of Nigeria Bond 2027',
                type: 'Government Bond',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 35.0,
              ),
              PortfolioHolding(
                symbol: 'GTCO Bond',
                name: 'GTBank Corporate Bond',
                type: 'Corporate Bond',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 20.0,
              ),
              PortfolioHolding(
                symbol: 'T-Bills',
                name: 'Nigerian Treasury Bills',
                type: 'Treasury Bill',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 5.0,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Equities',
            percentage: 30.0,
            description: 'Blue-chip Nigerian stocks, dividend stocks',
            icon: '📊',
            holdings: [
              PortfolioHolding(
                symbol: 'DANGCEM',
                name: 'Dangote Cement Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 10.0,
              ),
              PortfolioHolding(
                symbol: 'GTCO',
                name: 'Guaranty Trust Holding Company',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 8.0,
              ),
              PortfolioHolding(
                symbol: 'MTNN',
                name: 'MTN Nigeria Communications',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 7.0,
              ),
              PortfolioHolding(
                symbol: 'NESTLE',
                name: 'Nestle Nigeria Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 5.0,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Cash & Short-term',
            percentage: 10.0,
            description: 'Money market funds, savings accounts',
            icon: '💵',
            holdings: [
              PortfolioHolding(
                symbol: 'MMF',
                name: 'Money Market Fund',
                type: 'Cash Equivalent',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 10.0,
              ),
            ],
          ),
        ],
        rationale:
            'Based on Investopedia\'s conservative model (60/30/10), this allocation prioritizes capital preservation. The 60% bond allocation provides steady income and principal protection, while 30% in blue-chip equities offers growth potential without excessive risk.',
        expectedReturn: 7.5,
        expectedVolatility: 10.0,
      );
    } else if (riskProfile.riskCategory == 'Moderate') {
      return PortfolioRecommendation(
        riskCategory: riskProfile.riskCategory,
        allocations: [
          PortfolioAllocation(
            assetClass: 'Equities',
            percentage: 50.0,
            description: 'Diversified Nigerian and international stocks',
            icon: '📊',
            holdings: [
              PortfolioHolding(
                symbol: 'DANGCEM',
                name: 'Dangote Cement Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 12.0,
              ),
              PortfolioHolding(
                symbol: 'GTCO',
                name: 'Guaranty Trust Holding Company',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 10.0,
              ),
              PortfolioHolding(
                symbol: 'MTNN',
                name: 'MTN Nigeria Communications',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 8.0,
              ),
              PortfolioHolding(
                symbol: 'BUACEMENT',
                name: 'BUA Cement Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 7.0,
              ),
              PortfolioHolding(
                symbol: 'AIRTELAFRI',
                name: 'Airtel Africa Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 6.0,
              ),
              PortfolioHolding(
                symbol: 'NESTLE',
                name: 'Nestle Nigeria Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 4.0,
              ),
              PortfolioHolding(
                symbol: 'SEPLAT',
                name: 'Seplat Energy Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 3.0,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Bonds & Fixed Income',
            percentage: 40.0,
            description: 'Balanced mix of government and corporate bonds',
            icon: '📈',
            holdings: [
              PortfolioHolding(
                symbol: 'FGN 2027',
                name: 'Federal Government Bond 2027',
                type: 'Government Bond',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 20.0,
              ),
              PortfolioHolding(
                symbol: 'FGN 2030',
                name: 'Federal Government Bond 2030',
                type: 'Government Bond',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 10.0,
              ),
              PortfolioHolding(
                symbol: 'GTCO Bond',
                name: 'GTBank Corporate Bond',
                type: 'Corporate Bond',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 7.0,
              ),
              PortfolioHolding(
                symbol: 'ACCESS Bond',
                name: 'Access Bank Corporate Bond',
                type: 'Corporate Bond',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 3.0,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Cash & Alternatives',
            percentage: 10.0,
            description: 'Money market funds, real estate investment trusts',
            icon: '💵',
            holdings: [
              PortfolioHolding(
                symbol: 'MMF',
                name: 'Money Market Fund',
                type: 'Cash Equivalent',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 5.0,
              ),
              PortfolioHolding(
                symbol: 'REIT',
                name: 'Nigerian Real Estate Investment Trust',
                type: 'REIT',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 5.0,
              ),
            ],
          ),
        ],
        rationale:
            'Following Investopedia\'s balanced 50/40/10 model, this allocation seeks steady growth with downside protection. The 50% equity allocation provides growth potential, while 40% bonds offer stability and income generation.',
        expectedReturn: 10.5,
        expectedVolatility: 15.0,
      );
    } else {
      // Aggressive
      return PortfolioRecommendation(
        riskCategory: riskProfile.riskCategory,
        allocations: [
          PortfolioAllocation(
            assetClass: 'Equities',
            percentage: 70.0,
            description: 'Growth stocks, tech companies, emerging markets',
            icon: '📊',
            holdings: [
              PortfolioHolding(
                symbol: 'MTNN',
                name: 'MTN Nigeria Communications',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 15.0,
              ),
              PortfolioHolding(
                symbol: 'AIRTELAFRI',
                name: 'Airtel Africa Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 12.0,
              ),
              PortfolioHolding(
                symbol: 'DANGCEM',
                name: 'Dangote Cement Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 10.0,
              ),
              PortfolioHolding(
                symbol: 'GTCO',
                name: 'Guaranty Trust Holding Company',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 8.0,
              ),
              PortfolioHolding(
                symbol: 'SEPLAT',
                name: 'Seplat Energy Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 7.0,
              ),
              PortfolioHolding(
                symbol: 'BUACEMENT',
                name: 'BUA Cement Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 6.0,
              ),
              PortfolioHolding(
                symbol: 'ZENITHBANK',
                name: 'Zenith Bank Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 5.0,
              ),
              PortfolioHolding(
                symbol: 'UBA',
                name: 'United Bank for Africa',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 4.0,
              ),
              PortfolioHolding(
                symbol: 'ACCESS',
                name: 'Access Holdings Plc',
                type: 'Stock',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 3.0,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Alternatives',
            percentage: 20.0,
            description: 'Real estate, commodities, private equity',
            icon: '🏛️',
            holdings: [
              PortfolioHolding(
                symbol: 'REIT',
                name: 'Nigerian Real Estate Investment Trust',
                type: 'REIT',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 10.0,
              ),
              PortfolioHolding(
                symbol: 'COMMODITIES',
                name: 'Commodities ETF',
                type: 'ETF',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 7.0,
              ),
              PortfolioHolding(
                symbol: 'PE',
                name: 'Private Equity Fund',
                type: 'Private Equity',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 3.0,
              ),
            ],
          ),
          PortfolioAllocation(
            assetClass: 'Bonds & Cash',
            percentage: 10.0,
            description: 'High-yield bonds, cash reserve',
            icon: '📈',
            holdings: [
              PortfolioHolding(
                symbol: 'FGN 2030',
                name: 'Federal Government Bond 2030',
                type: 'Government Bond',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 7.0,
              ),
              PortfolioHolding(
                symbol: 'MMF',
                name: 'Money Market Fund',
                type: 'Cash Equivalent',
                shares: 0,
                currentPrice: 0,
                purchasePrice: 0,
                totalValue: 0,
                totalCost: 0,
                gainLoss: 0,
                gainLossPercent: 0,
                allocation: 3.0,
              ),
            ],
          ),
        ],
        rationale:
            'Using Investopedia\'s aggressive 70/20/10 model, this allocation maximizes growth potential. With 70% in equities, 20% in alternatives, and only 10% in bonds, this portfolio is designed for investors with long time horizons who can weather significant volatility.',
        expectedReturn: 14.0,
        expectedVolatility: 22.0,
      );
    }
  }
}

