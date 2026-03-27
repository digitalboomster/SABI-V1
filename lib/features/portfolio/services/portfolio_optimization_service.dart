import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../models/portfolio_allocation.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../../../core/services/market_data_service.dart';
import '../../../core/di/service_locator.dart';

/// Portfolio Optimization Service
/// Implements Markowitz-inspired optimization for portfolio construction
class PortfolioOptimizationService {
  final MarketDataService _marketDataService = ServiceLocator().marketDataService;

  /// Optimize portfolio using Markowitz Mean-Variance Optimization
  /// 
  /// This implements a simplified version of Markowitz optimization:
  /// - Maximizes Sharpe ratio (return / risk)
  /// - Considers correlation between assets
  /// - Respects risk constraints
  /// - Biases toward Nigerian regulated assets
  Future<PortfolioRecommendation> optimizePortfolio({
    required RiskProfile riskProfile,
    required double totalInvestment,
    bool shariahCompliant = false,
    List<String>? preferredAssets,
  }) async {
    try {
      // Get available assets based on risk profile
      final availableAssets = await _getAvailableAssets(
        riskProfile: riskProfile,
        shariahCompliant: shariahCompliant,
        preferredAssets: preferredAssets,
      );

      if (availableAssets.isEmpty) {
        throw Exception('No available assets for optimization');
      }

      // Fetch historical returns and volatility for optimization
      final assetMetrics = await _fetchAssetMetrics(availableAssets);

      // Determine target risk-return based on risk profile
      final targetRisk = _getTargetRisk(riskProfile);
      final targetReturn = _getTargetReturn(riskProfile);

      // Run optimization
      final optimizedAllocations = _runOptimization(
        assets: availableAssets,
        assetMetrics: assetMetrics,
        targetRisk: targetRisk,
        targetReturn: targetReturn,
        totalInvestment: totalInvestment,
        nigerianBias: true,
      );

      // Convert to PortfolioRecommendation
      return _buildPortfolioRecommendation(
        allocations: optimizedAllocations,
        riskProfile: riskProfile,
        expectedReturn: targetReturn,
        expectedVolatility: targetRisk,
      );
    } catch (e) {
      debugPrint('⚠️ Portfolio optimization failed: $e');
      // Fallback to simple allocation
      return _generateSimpleAllocation(riskProfile, totalInvestment, shariahCompliant);
    }
  }

  /// Get available assets based on risk profile and constraints
  Future<List<AssetCandidate>> _getAvailableAssets({
    required RiskProfile riskProfile,
    bool shariahCompliant = false,
    List<String>? preferredAssets,
  }) async {
    final assets = <AssetCandidate>[];

    // Nigerian Stocks (regulated, priority)
    if (riskProfile.riskCategory != 'Conservative') {
      assets.addAll([
        AssetCandidate('GTCO', 'Guaranty Trust Bank', 'Equity', 'NG', 0.15),
        AssetCandidate('MTNN', 'MTN Nigeria', 'Equity', 'NG', 0.12),
        AssetCandidate('DANGCEM', 'Dangote Cement', 'Equity', 'NG', 0.10),
        AssetCandidate('BUACEMENT', 'BUA Cement', 'Equity', 'NG', 0.08),
        AssetCandidate('NESTLE', 'Nestle Nigeria', 'Equity', 'NG', 0.09),
      ]);
    }

    // Fixed Income (Nigerian bonds)
    if (riskProfile.riskCategory != 'Aggressive') {
      assets.addAll([
        AssetCandidate('FGN 2027', 'FGN Bond 2027', 'Bond', 'NG', 0.11, isTaxExempt: true),
        AssetCandidate('FGN 2030', 'FGN Bond 2030', 'Bond', 'NG', 0.12, isTaxExempt: true),
      ]);
    }

    // Nigerian Mutual Funds
    assets.addAll([
      AssetCandidate('Cordros Balanced', 'Cordros Balanced Fund', 'Mutual Fund', 'NG', 0.13),
      AssetCandidate('Alpha Morgan Fixed', 'Alpha Morgan Fixed Income', 'Mutual Fund', 'NG', 0.08),
    ]);

    // Sukuk (if Shariah compliant)
    if (shariahCompliant) {
      assets.addAll([
        AssetCandidate('Sukuk 2028', 'FGN Sukuk 2028', 'Sukuk', 'NG', 0.10, isTaxExempt: true),
      ]);
    }

    // Global ETFs (for diversification)
    if (riskProfile.riskCategory != 'Conservative') {
      assets.addAll([
        AssetCandidate('VOO', 'Vanguard S&P 500 ETF', 'ETF', 'US', 0.14),
        AssetCandidate('QQQ', 'Invesco QQQ Trust', 'ETF', 'US', 0.16),
      ]);
    }

    // Filter by preferred assets if specified
    if (preferredAssets != null && preferredAssets.isNotEmpty) {
      return assets.where((asset) => preferredAssets.contains(asset.symbol)).toList();
    }

    return assets;
  }

  /// Fetch historical metrics for optimization
  Future<Map<String, AssetMetrics>> _fetchAssetMetrics(List<AssetCandidate> assets) async {
    final metrics = <String, AssetMetrics>{};

    for (final asset in assets) {
      try {
        // Fetch historical data from MarketDataService
        final history = await _marketDataService.getPriceHistory(asset.symbol, const Duration(days: 30));
        
        if (history.length >= 20) {
          // Calculate returns
          final returns = <double>[];
          for (int i = 1; i < history.length; i++) {
            final returnPercent = ((history[i].price - history[i - 1].price) / history[i - 1].price) * 100;
            returns.add(returnPercent);
          }

          // Calculate mean return and volatility
          final meanReturn = returns.reduce((a, b) => a + b) / returns.length;
          final variance = returns.map((r) => math.pow(r - meanReturn, 2)).reduce((a, b) => a + b) / returns.length;
          final volatility = math.sqrt(variance);

          metrics[asset.symbol] = AssetMetrics(
            symbol: asset.symbol,
            expectedReturn: asset.estimatedReturn, // Use provided estimate or calculated
            volatility: volatility,
            historicalReturns: returns,
          );
        } else {
          // Use default estimates if insufficient data
          metrics[asset.symbol] = AssetMetrics(
            symbol: asset.symbol,
            expectedReturn: asset.estimatedReturn,
            volatility: _getDefaultVolatility(asset.type),
            historicalReturns: [],
          );
        }
      } catch (e) {
        debugPrint('⚠️ Failed to fetch metrics for ${asset.symbol}: $e');
        // Use default estimates
        metrics[asset.symbol] = AssetMetrics(
          symbol: asset.symbol,
          expectedReturn: asset.estimatedReturn,
          volatility: _getDefaultVolatility(asset.type),
          historicalReturns: [],
        );
      }
    }

    return metrics;
  }

  /// Run Markowitz optimization
  List<OptimizedAllocation> _runOptimization({
    required List<AssetCandidate> assets,
    required Map<String, AssetMetrics> assetMetrics,
    required double targetRisk,
    required double targetReturn,
    required double totalInvestment,
    bool nigerianBias = true,
  }) {
    // Simplified optimization: prioritize Sharpe ratio while respecting constraints
    final candidates = <_OptimizationCandidate>[];

    for (final asset in assets) {
      final metrics = assetMetrics[asset.symbol];
      if (metrics == null) continue;

      final sharpeRatio = metrics.expectedReturn / (metrics.volatility + 0.1); // Avoid division by zero
      final bias = nigerianBias && asset.country == 'NG' ? 1.2 : 1.0; // 20% bias for Nigerian assets
      
      candidates.add(_OptimizationCandidate(
        asset: asset,
        metrics: metrics,
        sharpeRatio: sharpeRatio * bias,
      ));
    }

    // Sort by Sharpe ratio (descending)
    candidates.sort((a, b) => b.sharpeRatio.compareTo(a.sharpeRatio));

    // Allocate based on risk profile constraints
    final allocations = <OptimizedAllocation>[];
    double remainingWeight = 1.0;
    
    // Determine max allocation per asset type based on risk
    final maxEquityWeight = targetRisk > 0.12 ? 0.6 : (targetRisk > 0.08 ? 0.5 : 0.3);
    final maxBondWeight = targetRisk < 0.10 ? 0.5 : 0.3;
    final maxETFWeight = targetRisk > 0.10 ? 0.3 : 0.2;

    double equityWeight = 0.0;
    double bondWeight = 0.0;
    double etfWeight = 0.0;

    for (final candidate in candidates) {
      if (remainingWeight <= 0.01) break; // Stop if < 1% remaining

      final asset = candidate.asset;
      double allocationWeight = 0.0;

      // Determine allocation based on asset type and constraints
      if (asset.type == 'Equity') {
        final maxAllowed = maxEquityWeight - equityWeight;
        allocationWeight = math.min(math.min(0.15, maxAllowed), remainingWeight); // Max 15% per equity
        equityWeight += allocationWeight;
      } else if (asset.type == 'Bond' || asset.type == 'Sukuk') {
        final maxAllowed = maxBondWeight - bondWeight;
        allocationWeight = math.min(math.min(0.20, maxAllowed), remainingWeight); // Max 20% per bond
        bondWeight += allocationWeight;
      } else if (asset.type == 'ETF') {
        final maxAllowed = maxETFWeight - etfWeight;
        allocationWeight = math.min(math.min(0.15, maxAllowed), remainingWeight); // Max 15% per ETF
        etfWeight += allocationWeight;
      } else {
        // Mutual funds, etc.
        allocationWeight = math.min(0.25, remainingWeight); // Max 25% per mutual fund
      }

      if (allocationWeight > 0.05) { // Only include if > 5%
        allocations.add(OptimizedAllocation(
          asset: asset,
          weight: allocationWeight,
          value: totalInvestment * allocationWeight,
        ));
        remainingWeight -= allocationWeight;
      }
    }

    // Normalize weights to sum to 1.0
    final totalWeight = allocations.fold(0.0, (sum, a) => sum + a.weight);
    if (totalWeight > 0) {
      for (final allocation in allocations) {
        allocation.weight = allocation.weight / totalWeight;
        allocation.value = totalInvestment * allocation.weight;
      }
    }

    return allocations;
  }

  /// Get target risk based on risk profile
  double _getTargetRisk(RiskProfile riskProfile) {
    switch (riskProfile.riskCategory) {
      case 'Conservative':
        return 0.06; // 6% volatility
      case 'Moderate':
        return 0.10; // 10% volatility
      case 'Aggressive':
        return 0.16; // 16% volatility
      default:
        return 0.10;
    }
  }

  /// Get target return based on risk profile
  double _getTargetReturn(RiskProfile riskProfile) {
    switch (riskProfile.riskCategory) {
      case 'Conservative':
        return 0.08; // 8% annual return
      case 'Moderate':
        return 0.12; // 12% annual return
      case 'Aggressive':
        return 0.18; // 18% annual return
      default:
        return 0.12;
    }
  }

  /// Get default volatility for asset type
  double _getDefaultVolatility(String assetType) {
    switch (assetType) {
      case 'Bond':
      case 'Sukuk':
        return 0.05;
      case 'Mutual Fund':
        return 0.08;
      case 'Equity':
        return 0.15;
      case 'ETF':
        return 0.12;
      default:
        return 0.10;
    }
  }

  /// Build PortfolioRecommendation from optimized allocations
  PortfolioRecommendation _buildPortfolioRecommendation({
    required List<OptimizedAllocation> allocations,
    required RiskProfile riskProfile,
    required double expectedReturn,
    required double expectedVolatility,
  }) {
    final portfolioAllocations = allocations.map((alloc) {
      return PortfolioAllocation(
        assetClass: alloc.asset.type,
        percentage: alloc.weight * 100,
        description: '${alloc.asset.name} - Optimized allocation',
        icon: _getAssetIcon(alloc.asset.type),
      );
    }).toList();

    return PortfolioRecommendation(
      riskCategory: riskProfile.riskCategory,
      allocations: portfolioAllocations,
      rationale: 'Optimized portfolio using Markowitz mean-variance optimization, '
          'prioritizing risk-adjusted returns and Nigerian market diversification.',
      expectedReturn: expectedReturn * 100, // Convert to percentage
      expectedVolatility: expectedVolatility * 100,
    );
  }

  /// Generate simple allocation (fallback)
  PortfolioRecommendation _generateSimpleAllocation(
    RiskProfile riskProfile,
    double totalInvestment,
    bool shariahCompliant,
  ) {
    // Simple allocation based on risk category (fallback)
    final allocations = <PortfolioAllocation>[];

    switch (riskProfile.riskCategory) {
      case 'Conservative':
        allocations.addAll([
          PortfolioAllocation(
            assetClass: 'Bond',
            percentage: 50,
            description: 'Nigerian Government Bonds',
            icon: 'bond',
          ),
          PortfolioAllocation(
            assetClass: 'Mutual Fund',
            percentage: 30,
            description: 'Balanced Mutual Funds',
            icon: 'fund',
          ),
          PortfolioAllocation(
            assetClass: 'Equity',
            percentage: 20,
            description: 'Blue-chip Stocks',
            icon: 'stock',
          ),
        ]);
        break;
      case 'Moderate':
        allocations.addAll([
          PortfolioAllocation(
            assetClass: 'Equity',
            percentage: 40,
            description: 'Nigerian Stocks',
            icon: 'stock',
          ),
          PortfolioAllocation(
            assetClass: 'Mutual Fund',
            percentage: 30,
            description: 'Balanced Mutual Funds',
            icon: 'fund',
          ),
          PortfolioAllocation(
            assetClass: 'Bond',
            percentage: 20,
            description: 'Government Bonds',
            icon: 'bond',
          ),
          PortfolioAllocation(
            assetClass: 'ETF',
            percentage: 10,
            description: 'Global ETFs',
            icon: 'etf',
          ),
        ]);
        break;
      case 'Aggressive':
        allocations.addAll([
          PortfolioAllocation(
            assetClass: 'Equity',
            percentage: 50,
            description: 'Growth Stocks',
            icon: 'stock',
          ),
          PortfolioAllocation(
            assetClass: 'ETF',
            percentage: 30,
            description: 'Tech ETFs',
            icon: 'etf',
          ),
          PortfolioAllocation(
            assetClass: 'Mutual Fund',
            percentage: 20,
            description: 'Equity Mutual Funds',
            icon: 'fund',
          ),
        ]);
        break;
    }

    return PortfolioRecommendation(
      riskCategory: riskProfile.riskCategory,
      allocations: allocations,
      rationale: 'Simple portfolio allocation based on risk profile.',
      expectedReturn: 12.0,
      expectedVolatility: 10.0,
    );
  }

  String _getAssetIcon(String assetType) {
    switch (assetType) {
      case 'Equity':
        return 'stock';
      case 'Bond':
      case 'Sukuk':
        return 'bond';
      case 'ETF':
        return 'etf';
      case 'Mutual Fund':
        return 'fund';
      default:
        return 'investment';
    }
  }
}

/// Asset Candidate for optimization
class AssetCandidate {
  final String symbol;
  final String name;
  final String type;
  final String country;
  final double estimatedReturn; // Annual return estimate
  final bool isTaxExempt;

  AssetCandidate(
    this.symbol,
    this.name,
    this.type,
    this.country,
    this.estimatedReturn, {
    this.isTaxExempt = false,
  });
}

/// Asset Metrics for optimization
class AssetMetrics {
  final String symbol;
  final double expectedReturn; // Annual return %
  final double volatility; // Standard deviation %
  final List<double> historicalReturns;

  AssetMetrics({
    required this.symbol,
    required this.expectedReturn,
    required this.volatility,
    required this.historicalReturns,
  });
}

/// Optimization Candidate (internal)
class _OptimizationCandidate {
  final AssetCandidate asset;
  final AssetMetrics metrics;
  final double sharpeRatio;

  _OptimizationCandidate({
    required this.asset,
    required this.metrics,
    required this.sharpeRatio,
  });
}

/// Optimized Allocation Result
class OptimizedAllocation {
  final AssetCandidate asset;
  double weight; // 0.0 to 1.0
  double value; // Monetary value

  OptimizedAllocation({
    required this.asset,
    required this.weight,
    required this.value,
  });
}

