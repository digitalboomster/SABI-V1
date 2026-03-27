import 'package:flutter/foundation.dart';
import '../../../core/services/market_data_service.dart';
import '../../portfolio/models/portfolio_holding.dart' as holdings;
import '../../portfolio/models/portfolio_allocation.dart';
import '../models/tax_analysis.dart';

/// Tax Optimization Service
/// Implements Nigerian tax rules and optimization strategies
class TaxOptimizationService {
  final MarketDataService _marketData = MarketDataService();

  /// Analyze tax implications for a portfolio
  Future<TaxAnalysis> analyzeTaxImplications({
    required holdings.PortfolioSummary portfolio,
    double? annualIncome,
    int? age,
  }) async {
    // Calculate current tax liability
    final currentTax = _calculateCurrentTax(portfolio);

    // Identify optimization opportunities
    final opportunities = _identifyOpportunities(
      portfolio,
      annualIncome: annualIncome,
      age: age,
    );

    // Generate recommendations
    final recommendations = _generateRecommendations(
      portfolio,
      opportunities,
      annualIncome: annualIncome,
    );

    // Calculate potential savings
    final potentialSavings = opportunities.fold<double>(
      0.0,
      (sum, opp) => sum + opp.potentialSavings,
    );

    // Calculate after-tax returns
    final afterTaxReturns = _calculateAfterTaxReturns(portfolio, currentTax);

    return TaxAnalysis(
      currentTaxLiability: currentTax,
      potentialSavings: potentialSavings,
      afterTaxReturns: afterTaxReturns,
      opportunities: opportunities,
      recommendations: recommendations,
      timestamp: DateTime.now(),
    );
  }

  /// Calculate current tax liability based on Nigerian tax rules
  double _calculateCurrentTax(holdings.PortfolioSummary portfolio) {
    double totalTax = 0.0;
    double totalCapitalGains = 0.0;
    double totalDividends = 0.0;
    double totalInterest = 0.0;

    for (final holding in portfolio.holdings) {
      // Capital gains tax (10% on gains > ₦100,000 threshold annually)
      if (holding.gainLoss > 0) {
        totalCapitalGains += holding.gainLoss;
      }

      // Dividend withholding tax (10% on dividends)
      // Estimate based on typical dividend yield (2-4% for equities)
      if (holding.type.toLowerCase().contains('stock') ||
          holding.type.toLowerCase().contains('equity') ||
          holding.type.toLowerCase().contains('etf')) {
        final estimatedDividends = holding.totalValue * 0.03; // 3% average dividend yield
        totalDividends += estimatedDividends;
      }

      // Interest income tax (for bonds/fixed income)
      // FGN Bonds are tax-exempt, corporate bonds are taxed
      if (holding.type.toLowerCase().contains('bond') ||
          holding.type.toLowerCase().contains('fixed') ||
          holding.type.toLowerCase().contains('treasury')) {
        final estimatedInterest = holding.totalValue * 0.05; // 5% average yield
        
        // Check if it's FGN Bond (tax-exempt)
        if (holding.name.toLowerCase().contains('fgn') ||
            holding.name.toLowerCase().contains('federal government') ||
            holding.symbol.toLowerCase().contains('fgn')) {
          // FGN Bonds are tax-exempt - no tax on interest
          // But still count for tracking
        } else {
          // Corporate bonds and other fixed income are taxed
          totalInterest += estimatedInterest;
        }
      }

      // Money market funds - interest is taxed
      if (holding.type.toLowerCase().contains('money market') ||
          holding.type.toLowerCase().contains('mm')) {
        final estimatedInterest = holding.totalValue * 0.04; // 4% average yield
        totalInterest += estimatedInterest;
      }
    }

    // Apply Nigerian tax rules
    
    // 1. Capital Gains Tax: 10% on gains exceeding ₦100,000 annually
    if (totalCapitalGains > 100000) {
      final taxableGains = totalCapitalGains - 100000; // Exempt first ₦100,000
      totalTax += taxableGains * 0.10;
    }

    // 2. Dividend Withholding Tax: 10% on all dividends
    totalTax += totalDividends * 0.10;

    // 3. Interest Income Tax: Progressive tax based on income bracket
    // For simplicity, using average rate of 10% (can be enhanced with actual income bracket)
    totalTax += totalInterest * 0.10;

    return totalTax;
  }

  /// Identify tax optimization opportunities
  List<TaxOpportunity> _identifyOpportunities(
    holdings.PortfolioSummary portfolio, {
    double? annualIncome,
    int? age,
  }) {
    final opportunities = <TaxOpportunity>[];

    // Tax-loss harvesting
    final lossHoldings = portfolio.holdings
        .where((h) => h.gainLoss < 0 && h.gainLoss.abs() > 10000)
        .toList();

    if (lossHoldings.isNotEmpty) {
      final totalLosses = lossHoldings.fold<double>(
        0.0,
        (sum, h) => sum + h.gainLoss.abs(),
      );

      // Calculate potential savings (can offset gains up to loss amount)
      final totalGains = portfolio.holdings
          .where((h) => h.gainLoss > 0)
          .fold<double>(0.0, (sum, h) => sum + h.gainLoss);
      
      final offsettableGains = totalGains < totalLosses ? totalGains : totalLosses;
      final potentialSavings = offsettableGains > 100000 
          ? (offsettableGains - 100000) * 0.10 // Only tax on gains above ₦100k threshold
          : 0.0;

      if (potentialSavings > 0) {
      opportunities.add(TaxOpportunity(
        type: TaxOpportunityType.taxLossHarvesting,
        description:
            'Sell losing positions to offset capital gains and reduce tax liability',
          potentialSavings: potentialSavings,
          action: 'Consider selling ${lossHoldings.length} positions with losses totaling ₦${totalLosses.toStringAsFixed(0)} to offset gains',
        rationale:
            'Capital losses can offset capital gains, reducing your overall tax liability. This strategy is most effective when you have realized gains to offset.',
      ));
      }
    }

    // FGN Bond recommendations for tax efficiency
    final hasFGNBonds = portfolio.holdings.any((h) =>
        h.name.toLowerCase().contains('fgn') ||
        h.name.toLowerCase().contains('federal government') ||
        h.symbol.toLowerCase().contains('fgn'));
    
    if (!hasFGNBonds && annualIncome != null && annualIncome > 0) {
      final bondAllocation = portfolio.holdings
          .where((h) => h.type.toLowerCase().contains('bond') ||
              h.type.toLowerCase().contains('fixed'))
          .fold<double>(0.0, (sum, h) => sum + h.totalValue);
      
      if (bondAllocation > 0) {
        // Estimate tax savings from switching to FGN Bonds
        final estimatedInterest = bondAllocation * 0.05; // 5% yield
        final taxRate = _getTaxRate(annualIncome);
        final potentialSavings = estimatedInterest * taxRate;

        if (potentialSavings > 50000) {
          opportunities.add(TaxOpportunity(
            type: TaxOpportunityType.capitalGainsOptimization,
            description:
                'Switch to FGN Bonds for tax-exempt interest income',
            potentialSavings: potentialSavings,
            action: 'Consider allocating ₦${bondAllocation.toStringAsFixed(0)} to FGN Bonds for tax-exempt returns',
            rationale:
                'FGN Bonds offer tax-exempt interest income, making them more tax-efficient than corporate bonds or other fixed income investments.',
          ));
        }
      }
    }

    // Sukuk recommendations for Shariah + tax benefits
    final hasSukuk = portfolio.holdings.any((h) =>
        h.name.toLowerCase().contains('sukuk') ||
        h.symbol.toLowerCase().contains('sukuk'));
    
    if (!hasSukuk && annualIncome != null && annualIncome > 0) {
      // Check if user might benefit from Sukuk (Shariah-compliant + tax benefits)
      final equityAllocation = portfolio.holdings
          .where((h) => h.type.toLowerCase().contains('stock') ||
              h.type.toLowerCase().contains('equity'))
          .fold<double>(0.0, (sum, h) => sum + h.totalValue);
      
      if (equityAllocation > 0) {
        // Sukuk can provide Shariah-compliant fixed income with tax benefits
        opportunities.add(TaxOpportunity(
          type: TaxOpportunityType.capitalGainsOptimization,
          description:
              'Consider Sukuk for Shariah-compliant tax-efficient returns',
          potentialSavings: equityAllocation * 0.05 * 0.10, // Estimated savings
          action: 'Consider allocating part of your portfolio to Sukuk for ethical investing with tax benefits',
          rationale:
              'Sukuk (Islamic bonds) offer Shariah-compliant fixed income with tax benefits similar to FGN Bonds, suitable for ethical investors.',
        ));
      }
    }

    // Pension contribution optimization
    if (age != null && age < 50 && annualIncome != null && annualIncome > 0) {
      final maxPensionContribution = annualIncome * 0.08; // 8% limit in Nigeria
      final taxRate = _getTaxRate(annualIncome);
      final potentialSavings = maxPensionContribution * taxRate;

      if (potentialSavings > 50000) {
        // Only show if savings > ₦50,000
        opportunities.add(TaxOpportunity(
          type: TaxOpportunityType.pensionContribution,
          description:
              'Increase pension contributions to reduce taxable income and save on taxes',
          potentialSavings: potentialSavings,
          action:
              'Contribute up to ₦${maxPensionContribution.toStringAsFixed(0)} to your pension fund',
          rationale:
              'Pension contributions up to 8% of your annual income are tax-deductible, reducing your taxable income and overall tax liability.',
        ));
      }
    }

    // Tax-efficient rebalancing
    final largeGainHoldings = portfolio.holdings
        .where((h) => h.gainLoss > 100000 && h.gainLossPercent > 20)
        .toList();

    if (largeGainHoldings.isNotEmpty) {
      opportunities.add(TaxOpportunity(
        type: TaxOpportunityType.taxEfficientRebalancing,
        description:
            'Rebalance portfolio using tax-efficient strategies to minimize capital gains tax',
        potentialSavings: largeGainHoldings.length * 50000, // Estimated savings
        action:
            'Consider rebalancing through new contributions rather than selling high-gain positions',
        rationale:
            'Instead of selling positions with large gains (which triggers capital gains tax), rebalance by directing new investments to underweighted assets.',
      ));
    }

    return opportunities;
  }

  /// Generate tax optimization recommendations
  List<TaxRecommendation> _generateRecommendations(
    holdings.PortfolioSummary portfolio,
    List<TaxOpportunity> opportunities, {
    double? annualIncome,
  }) {
    final recommendations = <TaxRecommendation>[];

    // Sort opportunities by potential savings
    final sortedOpportunities = List<TaxOpportunity>.from(opportunities)
      ..sort((a, b) => b.potentialSavings.compareTo(a.potentialSavings));

    for (final opp in sortedOpportunities) {
      TaxRecommendationPriority priority;
      if (opp.potentialSavings > 200000) {
        priority = TaxRecommendationPriority.high;
      } else if (opp.potentialSavings > 100000) {
        priority = TaxRecommendationPriority.medium;
      } else {
        priority = TaxRecommendationPriority.low;
      }

      recommendations.add(TaxRecommendation(
        title: _getRecommendationTitle(opp.type),
        description: opp.description,
        estimatedSavings: opp.potentialSavings,
        action: opp.action,
        priority: priority,
        deadline: _getRecommendationDeadline(opp.type),
      ));
    }

    return recommendations;
  }

  /// Calculate after-tax returns
  /// Real return = nominal return - inflation - taxes
  double _calculateAfterTaxReturns(
    holdings.PortfolioSummary portfolio,
    double taxLiability,
  ) {
    final beforeTaxReturns = portfolio.totalGainLoss;
    final afterTaxReturns = beforeTaxReturns - taxLiability;
    
    // Adjust for inflation (Nigerian inflation ~20-25% annually)
    // For simplicity, using 22% as average
    final inflationRate = 0.22;
    final inflationAdjustment = portfolio.totalCost * inflationRate;
    
    // Real return = after-tax return - inflation adjustment
    final realReturn = afterTaxReturns - inflationAdjustment;
    
    return realReturn;
  }

  /// Get Nigerian tax rate based on annual income
  double _getTaxRate(double annualIncome) {
    // Nigerian Personal Income Tax brackets (2024)
    if (annualIncome <= 300000) {
      return 0.07; // 7% for first ₦300,000
    } else if (annualIncome <= 600000) {
      return 0.11; // 11% for next ₦300,000
    } else if (annualIncome <= 1100000) {
      return 0.15; // 15% for next ₦500,000
    } else if (annualIncome <= 1600000) {
      return 0.19; // 19% for next ₦500,000
    } else if (annualIncome <= 3200000) {
      return 0.21; // 21% for next ₦1,600,000
    } else {
      return 0.24; // 24% for above ₦3,200,000
    }
  }

  /// Get recommendation title based on opportunity type
  String _getRecommendationTitle(TaxOpportunityType type) {
    switch (type) {
      case TaxOpportunityType.taxLossHarvesting:
        return 'Tax-Loss Harvesting Opportunity';
      case TaxOpportunityType.pensionContribution:
        return 'Pension Contribution Optimization';
      case TaxOpportunityType.taxEfficientRebalancing:
        return 'Tax-Efficient Rebalancing';
      case TaxOpportunityType.dividendTiming:
        return 'Dividend Tax Planning';
      case TaxOpportunityType.capitalGainsOptimization:
        return 'Capital Gains Optimization';
    }
  }

  /// Get recommendation deadline based on opportunity type
  DateTime? _getRecommendationDeadline(TaxOpportunityType type) {
    switch (type) {
      case TaxOpportunityType.taxLossHarvesting:
        // Before year-end for tax planning
        final now = DateTime.now();
        return DateTime(now.year, 12, 31);
      case TaxOpportunityType.pensionContribution:
        // Before year-end
        final now = DateTime.now();
        return DateTime(now.year, 12, 31);
      case TaxOpportunityType.taxEfficientRebalancing:
        // No specific deadline
        return null;
      case TaxOpportunityType.dividendTiming:
        return null;
      case TaxOpportunityType.capitalGainsOptimization:
        return null;
    }
  }

  /// Calculate potential annual tax savings
  double calculateAnnualSavings(TaxAnalysis analysis) {
    return analysis.potentialSavings;
  }

  /// Get tax-optimized portfolio allocation suggestions
  Future<List<String>> getTaxOptimizedSuggestions(
    holdings.PortfolioSummary portfolio,
  ) async {
    final suggestions = <String>[];

    // Check for high dividend yield stocks (tax-inefficient)
    final highDividendHoldings = portfolio.holdings
        .where((h) => h.type.toLowerCase().contains('stock'))
        .toList();

    if (highDividendHoldings.length > portfolio.holdings.length * 0.4) {
      suggestions.add(
        'Consider reducing high-dividend holdings. Dividends are subject to 10% withholding tax, while long-term capital gains may be more tax-efficient.',
      );
    }

    // Check for tax-loss harvesting opportunities
    final lossHoldings = portfolio.holdings.where((h) => h.gainLoss < 0).toList();
    if (lossHoldings.isNotEmpty) {
      suggestions.add(
        'You have ${lossHoldings.length} positions with losses. Consider tax-loss harvesting before year-end to offset gains.',
      );
    }

    return suggestions;
  }
}

