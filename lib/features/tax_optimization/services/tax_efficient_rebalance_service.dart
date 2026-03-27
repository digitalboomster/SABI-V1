import 'package:flutter/foundation.dart';
import '../../portfolio/models/portfolio_holding.dart' as holdings;
import '../../portfolio/models/portfolio_allocation.dart';
import '../../portfolio/models/rebalance_event.dart';
import '../services/tax_optimization_service.dart';
import '../services/tax_loss_harvesting_service.dart';

/// Tax-Efficient Rebalancing Service
/// Minimizes taxable events during portfolio rebalancing
class TaxEfficientRebalanceService {
  final TaxOptimizationService _taxService = TaxOptimizationService();
  final TaxLossHarvestingService _harvestingService = TaxLossHarvestingService();

  /// Generate tax-efficient rebalancing recommendations
  /// Prioritizes strategies that minimize capital gains tax
  Future<TaxEfficientRebalanceResult> generateTaxEfficientRebalance({
    required holdings.PortfolioSummary currentPortfolio,
    required PortfolioRecommendation targetPortfolio,
    required double totalValue,
    required double availableCash, // New money available for investment
    double? annualIncome,
  }) async {
    try {
      // Calculate current vs target allocations
      final currentAllocations = _calculateCurrentAllocations(
        currentPortfolio.holdings,
        totalValue,
      );

      final targetAllocations = _calculateTargetAllocations(
        targetPortfolio.allocations,
        totalValue,
      );

      // Identify rebalancing needs
      final rebalanceNeeds = _identifyRebalanceNeeds(
        currentAllocations: currentAllocations,
        targetAllocations: targetAllocations,
        threshold: 0.05, // 5% drift threshold
      );

      // Strategy 1: Use new contributions to rebalance (tax-free)
      final newContributionStrategy = _generateNewContributionStrategy(
        rebalanceNeeds: rebalanceNeeds,
        availableCash: availableCash,
        totalValue: totalValue,
      );

      // Strategy 2: Tax-loss harvesting to offset gains
      final realizedGains = _estimateRealizedGains(currentPortfolio);
      final harvestingStrategy = await _harvestingService.calculateOptimalStrategy(
        portfolio: currentPortfolio,
        realizedGains: realizedGains,
        availableCash: availableCash,
      );

      // Strategy 3: Minimize taxable sales
      final minimalSalesStrategy = _generateMinimalSalesStrategy(
        currentPortfolio: currentPortfolio,
        rebalanceNeeds: rebalanceNeeds,
        targetAllocations: targetAllocations,
        totalValue: totalValue,
      );

      // Combine strategies
      final combinedStrategy = _combineStrategies(
        newContribution: newContributionStrategy,
        harvesting: harvestingStrategy,
        minimalSales: minimalSalesStrategy,
      );

      // Calculate tax impact
      final taxImpact = await _calculateTaxImpact(
        currentPortfolio: currentPortfolio,
        strategy: combinedStrategy,
        annualIncome: annualIncome,
      );

      // Generate recommendations
      final recommendations = _generateRecommendations(
        strategy: combinedStrategy,
        taxImpact: taxImpact,
        availableCash: availableCash,
      );

      return TaxEfficientRebalanceResult(
        recommendedActions: combinedStrategy.actions,
        estimatedTaxSavings: taxImpact.estimatedSavings,
        estimatedTaxCost: taxImpact.estimatedCost,
        netTaxBenefit: taxImpact.estimatedSavings - taxImpact.estimatedCost,
        recommendations: recommendations,
        strategy: combinedStrategy,
      );
    } catch (e) {
      debugPrint('Error generating tax-efficient rebalance: $e');
      rethrow;
    }
  }

  /// Calculate current allocations
  Map<String, double> _calculateCurrentAllocations(
    List<holdings.PortfolioHolding> holdings,
    double totalValue,
  ) {
    final allocations = <String, double>{};
    for (final holding in holdings) {
      allocations[holding.symbol] = (holding.totalValue / totalValue) * 100;
    }
    return allocations;
  }

  /// Calculate target allocations
  Map<String, double> _calculateTargetAllocations(
    List<PortfolioAllocation> allocations,
    double totalValue,
  ) {
    final target = <String, double>{};
    for (final alloc in allocations) {
      target[alloc.assetClass] = alloc.percentage;
    }
    return target;
  }

  /// Identify rebalancing needs
  List<RebalanceNeed> _identifyRebalanceNeeds({
    required Map<String, double> currentAllocations,
    required Map<String, double> targetAllocations,
    required double threshold,
  }) {
    final needs = <RebalanceNeed>[];

    // Check all target allocations
    for (final entry in targetAllocations.entries) {
      final symbol = entry.key;
      final targetPercent = entry.value;
      final currentPercent = currentAllocations[symbol] ?? 0.0;
      final drift = currentPercent - targetPercent;

      if (drift.abs() > threshold) {
        needs.add(RebalanceNeed(
          symbol: symbol,
          currentAllocation: currentPercent,
          targetAllocation: targetPercent,
          drift: drift,
          needsIncrease: drift < 0,
          needsDecrease: drift > 0,
        ));
      }
    }

    // Check for holdings that should be reduced (not in target)
    for (final entry in currentAllocations.entries) {
      if (!targetAllocations.containsKey(entry.key)) {
        needs.add(RebalanceNeed(
          symbol: entry.key,
          currentAllocation: entry.value,
          targetAllocation: 0.0,
          drift: entry.value,
          needsIncrease: false,
          needsDecrease: true,
        ));
      }
    }

    return needs;
  }

  /// Generate strategy using new contributions (tax-free)
  NewContributionStrategy _generateNewContributionStrategy({
    required List<RebalanceNeed> rebalanceNeeds,
    required double availableCash,
    required double totalValue,
  }) {
    final actions = <RebalanceAction>[];
    double remainingCash = availableCash;

    // Prioritize underweighted positions
    final underweighted = rebalanceNeeds
        .where((n) => n.needsIncrease)
        .toList()
      ..sort((a, b) => (a.targetAllocation - a.currentAllocation)
          .compareTo(b.targetAllocation - b.currentAllocation));

    for (final need in underweighted) {
      if (remainingCash <= 0) break;

      final targetValue = (totalValue + availableCash) * (need.targetAllocation / 100);
      final currentValue = totalValue * (need.currentAllocation / 100);
      final neededValue = targetValue - currentValue;

      if (neededValue > 0) {
        final contribution = neededValue < remainingCash ? neededValue : remainingCash;
        actions.add(RebalanceAction(
          symbol: need.symbol,
          actionType: RebalanceActionType.buy,
          amount: contribution,
          shares: 0, // Would be calculated based on current price
          taxImpact: 0.0, // No tax on new purchases
          rationale: 'Use new contribution to increase allocation to ${need.symbol}',
        ));
        remainingCash -= contribution;
      }
    }

    return NewContributionStrategy(
      actions: actions,
      totalContribution: availableCash - remainingCash,
      remainingCash: remainingCash,
    );
  }

  /// Generate strategy with minimal taxable sales
  MinimalSalesStrategy _generateMinimalSalesStrategy({
    required holdings.PortfolioSummary currentPortfolio,
    required List<RebalanceNeed> rebalanceNeeds,
    required Map<String, double> targetAllocations,
    required double totalValue,
  }) {
    final actions = <RebalanceAction>[];

    // Find positions that need to be reduced
    final overweighted = rebalanceNeeds
        .where((n) => n.needsDecrease)
        .toList()
      ..sort((a, b) => b.drift.abs().compareTo(a.drift.abs()));

    for (final need in overweighted) {
      final holding = currentPortfolio.holdings
          .firstWhere((h) => h.symbol == need.symbol, orElse: () => holdings.PortfolioHolding(
                symbol: need.symbol,
                name: '',
                type: '',
                shares: 0,
                currentPrice: 0.0,
                purchasePrice: 0.0,
                totalValue: 0.0,
                totalCost: 0.0,
                gainLoss: 0.0,
                gainLossPercent: 0.0,
                allocation: 0.0,
              ));

      if (holding.shares > 0) {
        final targetValue = totalValue * (need.targetAllocation / 100);
        final currentValue = holding.totalValue;
        final excessValue = currentValue - targetValue;

        if (excessValue > 0) {
          // Calculate tax impact
          final gainLossPercent = holding.gainLossPercent / 100;
          final taxableGain = excessValue * gainLossPercent;
          final taxImpact = taxableGain > 0 && (holding.gainLoss > 100000)
              ? (taxableGain - 100000) * 0.10
              : 0.0;

          // Prefer selling positions with losses (tax-loss harvesting)
          if (holding.gainLoss < 0) {
            actions.insert(0, RebalanceAction(
              symbol: need.symbol,
              actionType: RebalanceActionType.sell,
              amount: excessValue,
              shares: (excessValue / holding.currentPrice).round(),
              taxImpact: -taxImpact, // Negative = tax savings
              rationale:
                  'Sell ${need.symbol} to reduce allocation. This realizes a loss, '
                  'which can offset capital gains and reduce tax liability.',
            ));
          } else {
            // Only sell if tax impact is acceptable
            if (taxImpact < excessValue * 0.05) {
              // Tax impact < 5% of sale value
              actions.add(RebalanceAction(
                symbol: need.symbol,
                actionType: RebalanceActionType.sell,
                amount: excessValue,
                shares: (excessValue / holding.currentPrice).round(),
                taxImpact: taxImpact,
                rationale:
                    'Sell ${need.symbol} to reduce allocation. Tax impact is minimal.',
              ));
            }
          }
        }
      }
    }

    return MinimalSalesStrategy(
      actions: actions,
      totalTaxImpact: actions.fold<double>(
        0.0,
        (sum, a) => sum + a.taxImpact,
      ),
    );
  }

  /// Combine multiple strategies
  CombinedRebalanceStrategy _combineStrategies({
    required NewContributionStrategy newContribution,
    required TaxLossHarvestingStrategy harvesting,
    required MinimalSalesStrategy minimalSales,
  }) {
    final allActions = <RebalanceAction>[];

    // Add new contribution actions (always beneficial)
    allActions.addAll(newContribution.actions);

    // Add harvesting actions (tax-saving)
    for (final sale in harvesting.recommendedSales) {
      allActions.add(RebalanceAction(
        symbol: sale.holding.symbol,
        actionType: RebalanceActionType.sell,
        amount: sale.unrealizedLoss,
        shares: sale.holding.shares,
        taxImpact: -sale.potentialTaxSavings, // Negative = savings
        rationale: sale.recommendation,
      ));
    }

    // Add minimal sales (only if necessary and tax-efficient)
    allActions.addAll(minimalSales.actions);

    return CombinedRebalanceStrategy(
      actions: allActions,
      usesNewContributions: newContribution.actions.isNotEmpty,
      usesTaxLossHarvesting: harvesting.recommendedSales.isNotEmpty,
      usesMinimalSales: minimalSales.actions.isNotEmpty,
    );
  }

  /// Calculate tax impact of rebalancing strategy
  Future<TaxImpact> _calculateTaxImpact({
    required holdings.PortfolioSummary currentPortfolio,
    required CombinedRebalanceStrategy strategy,
    double? annualIncome,
  }) async {
    double estimatedCost = 0.0;
    double estimatedSavings = 0.0;

    for (final action in strategy.actions) {
      if (action.actionType == RebalanceActionType.sell) {
        if (action.taxImpact < 0) {
          // Negative tax impact = tax savings
          estimatedSavings += action.taxImpact.abs();
        } else {
          // Positive tax impact = tax cost
          estimatedCost += action.taxImpact;
        }
      }
    }

    return TaxImpact(
      estimatedCost: estimatedCost,
      estimatedSavings: estimatedSavings,
      netImpact: estimatedSavings - estimatedCost,
    );
  }

  /// Generate recommendations
  List<String> _generateRecommendations({
    required CombinedRebalanceStrategy strategy,
    required TaxImpact taxImpact,
    required double availableCash,
  }) {
    final recommendations = <String>[];

    if (strategy.usesNewContributions) {
      recommendations.add(
        'Use new contributions (₦${availableCash.toStringAsFixed(0)}) to rebalance. '
        'This approach is tax-free and avoids triggering capital gains tax.',
      );
    }

    if (strategy.usesTaxLossHarvesting) {
      recommendations.add(
        'Consider tax-loss harvesting to offset gains. '
        'Estimated tax savings: ₦${taxImpact.estimatedSavings.toStringAsFixed(0)}.',
      );
    }

    if (strategy.usesMinimalSales && taxImpact.estimatedCost > 0) {
      recommendations.add(
        'Minimize taxable sales. Estimated tax cost: ₦${taxImpact.estimatedCost.toStringAsFixed(0)}. '
        'Consider delaying some sales until next tax year if possible.',
      );
    }

    if (taxImpact.netImpact > 0) {
      recommendations.add(
        'Net tax benefit: ₦${taxImpact.netImpact.toStringAsFixed(0)}. '
        'This strategy optimizes your tax liability while maintaining target allocation.',
      );
    }

    return recommendations;
  }

  /// Estimate realized gains (simplified - would need transaction history)
  double _estimateRealizedGains(holdings.PortfolioSummary portfolio) {
    // In a full implementation, this would query transaction history
    // For now, estimate based on total gains
    return portfolio.totalGainLoss > 0 ? portfolio.totalGainLoss * 0.3 : 0.0;
  }
}

// Models

class RebalanceNeed {
  final String symbol;
  final double currentAllocation;
  final double targetAllocation;
  final double drift;
  final bool needsIncrease;
  final bool needsDecrease;

  const RebalanceNeed({
    required this.symbol,
    required this.currentAllocation,
    required this.targetAllocation,
    required this.drift,
    required this.needsIncrease,
    required this.needsDecrease,
  });
}

class RebalanceAction {
  final String symbol;
  final RebalanceActionType actionType;
  final double amount;
  final int shares;
  final double taxImpact;
  final String rationale;

  const RebalanceAction({
    required this.symbol,
    required this.actionType,
    required this.amount,
    required this.shares,
    required this.taxImpact,
    required this.rationale,
  });
}

enum RebalanceActionType {
  buy,
  sell,
}

class NewContributionStrategy {
  final List<RebalanceAction> actions;
  final double totalContribution;
  final double remainingCash;

  const NewContributionStrategy({
    required this.actions,
    required this.totalContribution,
    required this.remainingCash,
  });
}

class MinimalSalesStrategy {
  final List<RebalanceAction> actions;
  final double totalTaxImpact;

  const MinimalSalesStrategy({
    required this.actions,
    required this.totalTaxImpact,
  });
}

class CombinedRebalanceStrategy {
  final List<RebalanceAction> actions;
  final bool usesNewContributions;
  final bool usesTaxLossHarvesting;
  final bool usesMinimalSales;

  const CombinedRebalanceStrategy({
    required this.actions,
    required this.usesNewContributions,
    required this.usesTaxLossHarvesting,
    required this.usesMinimalSales,
  });
}

class TaxImpact {
  final double estimatedCost;
  final double estimatedSavings;
  final double netImpact;

  const TaxImpact({
    required this.estimatedCost,
    required this.estimatedSavings,
    required this.netImpact,
  });
}

class TaxEfficientRebalanceResult {
  final List<RebalanceAction> recommendedActions;
  final double estimatedTaxSavings;
  final double estimatedTaxCost;
  final double netTaxBenefit;
  final List<String> recommendations;
  final CombinedRebalanceStrategy strategy;

  const TaxEfficientRebalanceResult({
    required this.recommendedActions,
    required this.estimatedTaxSavings,
    required this.estimatedTaxCost,
    required this.netTaxBenefit,
    required this.recommendations,
    required this.strategy,
  });
}
