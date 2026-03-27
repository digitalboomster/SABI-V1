import 'portfolio_holding.dart' as holding_model;

/// Portfolio allocation model
class PortfolioAllocation {
  final String assetClass;
  final double percentage;
  final String description;
  final String icon;
  final List<holding_model.PortfolioHolding>? holdings; // Specific holdings examples

  // Additional fields for compatibility
  String get category => assetClass;
  List<holding_model.PortfolioHolding> get instruments => holdings ?? [];

  const PortfolioAllocation({
    required this.assetClass,
    required this.percentage,
    required this.description,
    required this.icon,
    this.holdings,
  });

  Map<String, dynamic> toMap() {
    return {
      'assetClass': assetClass,
      'percentage': percentage,
      'description': description,
      'icon': icon,
      'holdings': holdings?.map((h) => {
        'symbol': h.symbol,
        'name': h.name,
        'type': h.type,
        'allocation': h.allocation,
      }).toList(),
    };
  }

  factory PortfolioAllocation.fromMap(Map<String, dynamic> map) {
    return PortfolioAllocation(
      assetClass: map['assetClass'] as String,
      percentage: (map['percentage'] as num).toDouble(),
      description: map['description'] as String,
      icon: map['icon'] as String,
      holdings: map['holdings'] != null 
        ? (map['holdings'] as List).map((h) => holding_model.PortfolioHolding(
          symbol: h['symbol'] as String,
          name: h['name'] as String,
          type: h['type'] as String,
          shares: 0,
          currentPrice: 0,
          purchasePrice: 0,
          totalValue: 0,
          totalCost: 0,
          gainLoss: 0,
          gainLossPercent: 0,
          allocation: (h['allocation'] as num).toDouble(),
        )).toList()
        : null,
    );
  }
}

/// Portfolio recommendation based on risk profile
class PortfolioRecommendation {
  final String riskCategory;
  final List<PortfolioAllocation> allocations;
  final String rationale;
  final double expectedReturn; // Annual percentage
  final double expectedVolatility; // Annual percentage

  const PortfolioRecommendation({
    required this.riskCategory,
    required this.allocations,
    required this.rationale,
    required this.expectedReturn,
    required this.expectedVolatility,
  });
}

