import 'package:flutter/foundation.dart';
import '../../portfolio/models/portfolio_holding.dart' as holdings;
import '../models/tax_analysis.dart';

/// Tax-Loss Harvesting Service
/// Identifies and executes tax-loss harvesting opportunities
class TaxLossHarvestingService {
  /// Identify tax-loss harvesting opportunities
  /// Returns list of holdings that should be sold to realize losses
  Future<List<TaxLossHarvestingOpportunity>> identifyOpportunities({
    required holdings.PortfolioSummary portfolio,
    required double realizedGains, // Already realized gains this year
  }) async {
    final opportunities = <TaxLossHarvestingOpportunity>[];

    // Find holdings with unrealized losses
    final lossHoldings = portfolio.holdings
        .where((h) => h.gainLoss < 0)
        .toList();

    // Sort by loss amount (largest losses first)
    lossHoldings.sort((a, b) => a.gainLoss.compareTo(b.gainLoss));

    // Calculate total unrealized losses
    final totalUnrealizedLosses = lossHoldings.fold<double>(
      0.0,
      (sum, h) => sum + h.gainLoss.abs(),
    );

    // Calculate how much loss we can use (can offset gains up to loss amount)
    final offsettableGains = realizedGains < totalUnrealizedLosses
        ? realizedGains
        : totalUnrealizedLosses;

    // Only harvest if we have gains to offset (or if losses exceed ₦100k threshold)
    if (offsettableGains > 0 || totalUnrealizedLosses > 100000) {
      // Calculate potential tax savings
      // Capital gains tax: 10% on gains > ₦100,000
      final taxableGains = realizedGains > 100000 ? realizedGains - 100000 : 0.0;
      final potentialTaxSavings = taxableGains > 0
          ? (offsettableGains > taxableGains
              ? taxableGains * 0.10
              : offsettableGains * 0.10)
          : 0.0;

      // Create opportunities for each significant loss
      for (final holding in lossHoldings) {
        if (holding.gainLoss.abs() > 10000) {
          // Only consider losses > ₦10,000
          final lossAmount = holding.gainLoss.abs();
          final proportionalSavings = potentialTaxSavings > 0
              ? (lossAmount / totalUnrealizedLosses) * potentialTaxSavings
              : 0.0;

          opportunities.add(TaxLossHarvestingOpportunity(
            holding: holding,
            unrealizedLoss: lossAmount,
            potentialTaxSavings: proportionalSavings,
            recommendation: _generateRecommendation(holding, lossAmount),
            washSaleRisk: _checkWashSaleRisk(holding),
          ));
        }
      }
    }

    // Sort by potential savings (highest first)
    opportunities.sort((a, b) =>
        b.potentialTaxSavings.compareTo(a.potentialTaxSavings));

    return opportunities;
  }

  /// Calculate optimal tax-loss harvesting strategy
  /// Determines which positions to sell to maximize tax savings
  Future<TaxLossHarvestingStrategy> calculateOptimalStrategy({
    required holdings.PortfolioSummary portfolio,
    required double realizedGains,
    required double availableCash, // Cash available for reinvestment
  }) async {
    final opportunities = await identifyOpportunities(
      portfolio: portfolio,
      realizedGains: realizedGains,
    );

    if (opportunities.isEmpty) {
      return TaxLossHarvestingStrategy(
        totalPotentialSavings: 0.0,
        recommendedSales: [],
        reinvestmentSuggestions: [],
        estimatedTaxSavings: 0.0,
      );
    }

    // Select opportunities that maximize tax savings
    final recommendedSales = <TaxLossHarvestingOpportunity>[];
    double totalSavings = 0.0;
    double totalLosses = 0.0;

    for (final opp in opportunities) {
      // Stop if we've offset all gains
      if (totalLosses >= realizedGains && realizedGains > 0) {
        break;
      }

      // Add opportunity if it doesn't create wash sale risk
      if (!opp.washSaleRisk) {
        recommendedSales.add(opp);
        totalLosses += opp.unrealizedLoss;
        totalSavings += opp.potentialTaxSavings;
      }
    }

    // Generate reinvestment suggestions
    final reinvestmentSuggestions = _generateReinvestmentSuggestions(
      portfolio: portfolio,
      sales: recommendedSales,
      availableCash: availableCash,
    );

    // Calculate estimated tax savings
    final estimatedTaxSavings = _calculateEstimatedSavings(
      realizedGains: realizedGains,
      totalLosses: totalLosses,
    );

    return TaxLossHarvestingStrategy(
      totalPotentialSavings: totalSavings,
      recommendedSales: recommendedSales,
      reinvestmentSuggestions: reinvestmentSuggestions,
      estimatedTaxSavings: estimatedTaxSavings,
    );
  }

  /// Generate recommendation text for a holding
  String _generateRecommendation(holdings.PortfolioHolding holding, double loss) {
    return 'Sell ${holding.symbol} to realize ₦${loss.toStringAsFixed(0)} loss. '
        'This loss can offset capital gains and reduce your tax liability. '
        'Consider reinvesting in a similar but not identical asset to maintain '
        'your portfolio allocation while avoiding wash sale rules.';
  }

  /// Check if selling this holding would create wash sale risk
  /// Wash sale: Selling and repurchasing the same or substantially identical
  /// security within 30 days (Nigerian rules may vary, using 30 days as standard)
  bool _checkWashSaleRisk(holdings.PortfolioHolding holding) {
    // In a full implementation, we'd check transaction history
    // For now, return false (no wash sale risk detected)
    // This would need integration with transaction history service
    return false;
  }

  /// Generate reinvestment suggestions after tax-loss harvesting
  List<ReinvestmentSuggestion> _generateReinvestmentSuggestions({
    required holdings.PortfolioSummary portfolio,
    required List<TaxLossHarvestingOpportunity> sales,
    required double availableCash,
  }) {
    final suggestions = <ReinvestmentSuggestion>[];

    // For each sale, suggest a similar but not identical replacement
    for (final sale in sales) {
      final holding = sale.holding;

      // Find similar holdings in the portfolio (same asset class, different symbol)
      final similarHoldings = portfolio.holdings
          .where((h) =>
              h.type == holding.type &&
              h.symbol != holding.symbol &&
              h.gainLoss >= 0) // Prefer holdings with gains or neutral
          .toList();

      if (similarHoldings.isNotEmpty) {
        // Suggest increasing allocation to similar holdings
        final suggestedHolding = similarHoldings.first;
        suggestions.add(ReinvestmentSuggestion(
          originalSymbol: holding.symbol,
          suggestedSymbol: suggestedHolding.symbol,
          suggestedName: suggestedHolding.name,
          suggestedAmount: sale.unrealizedLoss,
          rationale:
              'Maintain portfolio allocation by reinvesting in ${suggestedHolding.name}, '
              'which is similar to ${holding.name} but avoids wash sale rules.',
        ));
      } else {
        // Suggest holding cash or investing in different asset class
        suggestions.add(ReinvestmentSuggestion(
          originalSymbol: holding.symbol,
          suggestedSymbol: 'CASH',
          suggestedName: 'Cash Reserve',
          suggestedAmount: sale.unrealizedLoss,
          rationale:
              'Hold proceeds in cash temporarily, then reinvest after 30 days '
              'to avoid wash sale rules, or invest in a different asset class.',
        ));
      }
    }

    return suggestions;
  }

  /// Calculate estimated tax savings from harvesting losses
  double _calculateEstimatedSavings({
    required double realizedGains,
    required double totalLosses,
  }) {
    // Capital gains tax: 10% on gains > ₦100,000
    final netGains = realizedGains - totalLosses;
    final taxableGains = netGains > 100000 ? netGains - 100000 : 0.0;
    final originalTax = realizedGains > 100000
        ? (realizedGains - 100000) * 0.10
        : 0.0;
    final newTax = taxableGains > 0 ? taxableGains * 0.10 : 0.0;

    return originalTax - newTax;
  }
}

/// Tax-Loss Harvesting Opportunity
class TaxLossHarvestingOpportunity {
  final holdings.PortfolioHolding holding;
  final double unrealizedLoss;
  final double potentialTaxSavings;
  final String recommendation;
  final bool washSaleRisk;

  const TaxLossHarvestingOpportunity({
    required this.holding,
    required this.unrealizedLoss,
    required this.potentialTaxSavings,
    required this.recommendation,
    required this.washSaleRisk,
  });
}

/// Tax-Loss Harvesting Strategy
class TaxLossHarvestingStrategy {
  final double totalPotentialSavings;
  final List<TaxLossHarvestingOpportunity> recommendedSales;
  final List<ReinvestmentSuggestion> reinvestmentSuggestions;
  final double estimatedTaxSavings;

  const TaxLossHarvestingStrategy({
    required this.totalPotentialSavings,
    required this.recommendedSales,
    required this.reinvestmentSuggestions,
    required this.estimatedTaxSavings,
  });
}

/// Reinvestment Suggestion
class ReinvestmentSuggestion {
  final String originalSymbol;
  final String suggestedSymbol;
  final String suggestedName;
  final double suggestedAmount;
  final String rationale;

  const ReinvestmentSuggestion({
    required this.originalSymbol,
    required this.suggestedSymbol,
    required this.suggestedName,
    required this.suggestedAmount,
    required this.rationale,
  });
}
