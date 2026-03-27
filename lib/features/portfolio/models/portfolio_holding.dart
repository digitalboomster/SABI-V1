/// Portfolio Holding Model - Individual stock/bond holdings
class PortfolioHolding {
  final String symbol;
  final String name;
  final String type; // Stock, Bond, ETF, etc.
  final int shares;
  final double currentPrice;
  final double purchasePrice;
  final double totalValue;
  final double totalCost;
  final double gainLoss;
  final double gainLossPercent;
  final double allocation; // % of total portfolio

  const PortfolioHolding({
    required this.symbol,
    required this.name,
    required this.type,
    required this.shares,
    required this.currentPrice,
    required this.purchasePrice,
    required this.totalValue,
    required this.totalCost,
    required this.gainLoss,
    required this.gainLossPercent,
    required this.allocation,
  });

  PortfolioHolding copyWith({
    String? symbol,
    String? name,
    String? type,
    int? shares,
    double? currentPrice,
    double? purchasePrice,
    double? totalValue,
    double? totalCost,
    double? gainLoss,
    double? gainLossPercent,
    double? allocation,
  }) {
    return PortfolioHolding(
      symbol: symbol ?? this.symbol,
      name: name ?? this.name,
      type: type ?? this.type,
      shares: shares ?? this.shares,
      currentPrice: currentPrice ?? this.currentPrice,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      totalValue: totalValue ?? this.totalValue,
      totalCost: totalCost ?? this.totalCost,
      gainLoss: gainLoss ?? this.gainLoss,
      gainLossPercent: gainLossPercent ?? this.gainLossPercent,
      allocation: allocation ?? this.allocation,
    );
  }
}

/// Portfolio Performance Data Point
class PerformanceDataPoint {
  final DateTime date;
  final double value;
  final double change;

  const PerformanceDataPoint({
    required this.date,
    required this.value,
    required this.change,
  });
}

/// Portfolio Summary
class PortfolioSummary {
  final double totalValue;
  final double totalCost;
  final double totalGainLoss;
  final double totalGainLossPercent;
  final List<PortfolioHolding> holdings;
  final List<PerformanceDataPoint> performanceData; // For charts
  final DateTime lastUpdated;

  const PortfolioSummary({
    required this.totalValue,
    required this.totalCost,
    required this.totalGainLoss,
    required this.totalGainLossPercent,
    required this.holdings,
    required this.performanceData,
    required this.lastUpdated,
  });

  PortfolioSummary copyWith({
    double? totalValue,
    double? totalCost,
    double? totalGainLoss,
    double? totalGainLossPercent,
    List<PortfolioHolding>? holdings,
    List<PerformanceDataPoint>? performanceData,
    DateTime? lastUpdated,
  }) {
    return PortfolioSummary(
      totalValue: totalValue ?? this.totalValue,
      totalCost: totalCost ?? this.totalCost,
      totalGainLoss: totalGainLoss ?? this.totalGainLoss,
      totalGainLossPercent: totalGainLossPercent ?? this.totalGainLossPercent,
      holdings: holdings ?? this.holdings,
      performanceData: performanceData ?? this.performanceData,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

