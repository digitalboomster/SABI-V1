import 'dart:math' as math;

// Extension to add Gaussian random number generation
extension RandomGaussian on math.Random {
  double nextGaussian() {
    // Box-Muller transform for normal distribution
    double u1 = nextDouble();
    double u2 = nextDouble();
    return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
  }
}

/// Centralized Asset Data Service
/// Provides consistent, realistic asset data across all screens
class AssetDataService {
  static final AssetDataService _instance = AssetDataService._internal();
  factory AssetDataService() => _instance;
  AssetDataService._internal();

  final _random = math.Random(42); // Fixed seed for consistency

  /// Asset metadata with realistic characteristics
  static const _assetData = <String, _AssetMetadata>{
    // Real Estate
    'VNQ': _AssetMetadata(
      name: 'Vanguard Real Estate ETF',
      basePrice: 298.60,
      volatility: 0.18,
      trend: 0.02, // Slight upward trend
      sector: 'Real Estate',
      type: 'ETF',
    ),
    // Global Equities
    'VT': _AssetMetadata(
      name: 'Vanguard Total World Stock',
      basePrice: 175.40,
      volatility: 0.15,
      trend: 0.05,
      sector: 'Global Equities',
      type: 'ETF',
    ),
    'VIG': _AssetMetadata(
      name: 'Vanguard Dividend Appreciation',
      basePrice: 170.0,
      volatility: 0.12,
      trend: 0.04,
      sector: 'Global Equities',
      type: 'ETF',
    ),
    'SPLV': _AssetMetadata(
      name: 'Invesco S&P 500 Low Volatility',
      basePrice: 65.0,
      volatility: 0.10,
      trend: 0.03,
      sector: 'Global Equities',
      type: 'ETF',
    ),
    'QQQ': _AssetMetadata(
      name: 'Invesco QQQ',
      basePrice: 430.0,
      volatility: 0.22,
      trend: 0.08,
      sector: 'Technology',
      type: 'ETF',
    ),
    // Tech Stocks
    'AAPL': _AssetMetadata(
      name: 'Apple Inc.',
      basePrice: 175.0,
      volatility: 0.20,
      trend: 0.06,
      sector: 'Technology',
      type: 'Stock',
    ),
    'GOOGL': _AssetMetadata(
      name: 'Alphabet Inc.',
      basePrice: 140.0,
      volatility: 0.19,
      trend: 0.07,
      sector: 'Technology',
      type: 'Stock',
    ),
    'MSFT': _AssetMetadata(
      name: 'Microsoft Corporation',
      basePrice: 380.0,
      volatility: 0.18,
      trend: 0.05,
      sector: 'Technology',
      type: 'Stock',
    ),
    'TSLA': _AssetMetadata(
      name: 'Tesla, Inc.',
      basePrice: 250.0,
      volatility: 0.35,
      trend: 0.10,
      sector: 'Technology',
      type: 'Stock',
    ),
    // Nigerian Stocks
    'MTNN': _AssetMetadata(
      name: 'MTN Nigeria',
      basePrice: 240.0,
      volatility: 0.16,
      trend: 0.04,
      sector: 'Telecommunications',
      type: 'Stock',
    ),
    'GTCO': _AssetMetadata(
      name: 'GTCO Holdings',
      basePrice: 38.0,
      volatility: 0.14,
      trend: 0.03,
      sector: 'Financial Services',
      type: 'Stock',
    ),
    // Bonds
    'NIGBOND10Y': _AssetMetadata(
      name: 'Nigeria Sovereign 10Y',
      basePrice: 1000.0,
      volatility: 0.05,
      trend: 0.01,
      sector: 'Fixed Income',
      type: 'Bond',
    ),
    // Infrastructure
    'IFRA': _AssetMetadata(
      name: 'iShares US Infrastructure',
      basePrice: 36.0,
      volatility: 0.13,
      trend: 0.03,
      sector: 'Infrastructure',
      type: 'ETF',
    ),
    // Emerging Markets
    'VWO': _AssetMetadata(
      name: 'Vanguard FTSE Emerging Markets',
      basePrice: 45.0,
      volatility: 0.20,
      trend: 0.06,
      sector: 'Emerging Markets',
      type: 'ETF',
    ),
    // Cash
    'TBILL-91D': _AssetMetadata(
      name: '91-Day T-Bill',
      basePrice: 100000.0,
      volatility: 0.0,
      trend: 0.0,
      sector: 'Cash',
      type: 'Cash',
    ),
    'TBILL-182D': _AssetMetadata(
      name: '182-Day T-Bill',
      basePrice: 200000.0,
      volatility: 0.0,
      trend: 0.0,
      sector: 'Cash',
      type: 'Cash',
    ),
    // Additional ETFs
    'IWD': _AssetMetadata(
      name: 'iShares Russell 1000 Value',
      basePrice: 175.0,
      volatility: 0.14,
      trend: 0.04,
      sector: 'Global Equities',
      type: 'ETF',
    ),
    'IWP': _AssetMetadata(
      name: 'iShares Russell 2000 Growth',
      basePrice: 110.0,
      volatility: 0.18,
      trend: 0.06,
      sector: 'Global Equities',
      type: 'ETF',
    ),
    'EEM': _AssetMetadata(
      name: 'iShares MSCI Emerging Markets',
      basePrice: 40.0,
      volatility: 0.20,
      trend: 0.05,
      sector: 'Emerging Markets',
      type: 'ETF',
    ),
    'NSE30': _AssetMetadata(
      name: 'Nigerian Stock Exchange 30',
      basePrice: 25.0,
      volatility: 0.16,
      trend: 0.04,
      sector: 'Emerging Markets',
      type: 'ETF',
    ),
    'CIBR': _AssetMetadata(
      name: 'First Trust Cybersecurity',
      basePrice: 50.0,
      volatility: 0.25,
      trend: 0.08,
      sector: 'Technology',
      type: 'ETF',
    ),
    'BOTZ': _AssetMetadata(
      name: 'Global X Robotics & AI',
      basePrice: 30.0,
      volatility: 0.28,
      trend: 0.10,
      sector: 'Technology',
      type: 'ETF',
    ),
    'IGSB': _AssetMetadata(
      name: 'iShares 1-5 Year IG Corporate Bond',
      basePrice: 52.0,
      volatility: 0.06,
      trend: 0.01,
      sector: 'Fixed Income',
      type: 'ETF',
    ),
    'SHY': _AssetMetadata(
      name: 'iShares 1-3 Year Treasury',
      basePrice: 83.0,
      volatility: 0.04,
      trend: 0.01,
      sector: 'Fixed Income',
      type: 'ETF',
    ),
    'LQD': _AssetMetadata(
      name: 'iShares iBoxx IG Corporate Bond',
      basePrice: 105.0,
      volatility: 0.07,
      trend: 0.01,
      sector: 'Fixed Income',
      type: 'ETF',
    ),
    'NIGBOND5Y': _AssetMetadata(
      name: 'Nigeria Sovereign 5Y',
      basePrice: 1000.0,
      volatility: 0.04,
      trend: 0.01,
      sector: 'Fixed Income',
      type: 'Bond',
    ),
    'GLD': _AssetMetadata(
      name: 'SPDR Gold Shares',
      basePrice: 190.0,
      volatility: 0.15,
      trend: 0.03,
      sector: 'Commodities',
      type: 'ETF',
    ),
    'DBC': _AssetMetadata(
      name: 'Invesco DB Commodity Index',
      basePrice: 25.0,
      volatility: 0.18,
      trend: 0.02,
      sector: 'Commodities',
      type: 'ETF',
    ),
    'KMLM': _AssetMetadata(
      name: 'KFA Mount Lucas Managed Futures',
      basePrice: 34.0,
      volatility: 0.12,
      trend: 0.02,
      sector: 'Alternatives',
      type: 'ETF',
    ),
  };

  /// Get asset metadata
  _AssetMetadata? getAssetMetadata(String symbol) {
    return _assetData[symbol.toUpperCase()];
  }

  /// Get asset name
  String getAssetName(String symbol) {
    return getAssetMetadata(symbol)?.name ?? '$symbol Asset';
  }

  /// Get base price for symbol
  double getBasePrice(String symbol) {
    return getAssetMetadata(symbol)?.basePrice ?? 100.0;
  }

  /// Generate realistic price history for an asset
  List<_PricePoint> generatePriceHistory({
    required String symbol,
    required int days,
    DateTime? startDate,
  }) {
    final metadata = getAssetMetadata(symbol);
    if (metadata == null) {
      // Fallback for unknown symbols
      final basePrice = 100.0;
      final start = startDate ?? DateTime.now().subtract(Duration(days: days - 1));
      return List.generate(days, (i) {
        return _PricePoint(
          date: start.add(Duration(days: i)),
          price: basePrice,
        );
      });
    }

    final start = startDate ?? DateTime.now().subtract(Duration(days: days - 1));
    final history = <_PricePoint>[];
    final basePrice = metadata.basePrice;
    final volatility = metadata.volatility;
    final trend = metadata.trend;

    // Start from base price (simulating purchase price)
    double currentPrice = basePrice;
    final dailyVolatility = volatility / math.sqrt(252); // Annual to daily
    final dailyTrend = trend / 252; // Daily trend

    for (int i = 0; i < days; i++) {
      final date = start.add(Duration(days: i));
      
      // Random walk with trend (Geometric Brownian Motion approximation)
      // Use Box-Muller transform for normal distribution
      var u1 = _random.nextDouble();
      final u2 = _random.nextDouble();
      if (u1 == 0) u1 = 0.0001; // Avoid log(0)
      final z = math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
      final randomChange = z * dailyVolatility;
      final trendComponent = dailyTrend;
      final priceChange = currentPrice * (randomChange + trendComponent);
      
      currentPrice = math.max(currentPrice + priceChange, basePrice * 0.3); // Floor at 30% of base
      
      history.add(_PricePoint(
        date: date,
        price: currentPrice,
      ));
    }

    return history;
  }

  /// Calculate current price and change from history
  _PriceData calculatePriceData(List<_PricePoint> history) {
    if (history.isEmpty) {
      return _PriceData(
        currentPrice: 100.0,
        change: 0.0,
        changePercent: 0.0,
        previousClose: 100.0,
      );
    }

    final currentPrice = history.last.price;
    final previousClose = history.length > 1 ? history[history.length - 2].price : currentPrice;
    final change = currentPrice - previousClose;
    final changePercent = previousClose > 0 ? (change / previousClose) * 100 : 0.0;

    return _PriceData(
      currentPrice: currentPrice,
      change: change,
      changePercent: changePercent,
      previousClose: previousClose,
    );
  }

  /// Get realistic market statistics for an asset
  _MarketStats getMarketStats(String symbol, double currentPrice, List<_PricePoint> history) {
    final metadata = getAssetMetadata(symbol);
    if (history.isEmpty) {
      return _MarketStats(
        open: currentPrice,
        high: currentPrice * 1.02,
        low: currentPrice * 0.98,
        week52High: currentPrice * 1.15,
        week52Low: currentPrice * 0.85,
        marketCap: currentPrice * 1000000,
        volume: 1000000,
        peRatio: 28.5,
      );
    }

    final prices = history.map((p) => p.price).toList();
    final high = prices.reduce(math.max);
    final low = prices.reduce(math.min);
    final recentHigh = prices.sublist(math.max(0, prices.length - 5)).reduce(math.max);
    final recentLow = prices.sublist(math.max(0, prices.length - 5)).reduce(math.min);

    return _MarketStats(
      open: history.isNotEmpty ? history.first.price : currentPrice,
      high: recentHigh,
      low: recentLow,
      week52High: high,
      week52Low: low,
      marketCap: currentPrice * (metadata?.basePrice ?? 100.0) * 10000,
      volume: 1000000 + (_random.nextInt(5000000)),
      peRatio: metadata?.type == 'Bond' ? 0.0 : (20.0 + _random.nextDouble() * 20),
    );
  }

  /// Calculate gain/loss for a holding
  double calculateGainLoss({
    required double purchasePrice,
    required double currentPrice,
    required int shares,
  }) {
    return (currentPrice - purchasePrice) * shares;
  }

  /// Calculate gain/loss percentage
  double calculateGainLossPercent({
    required double purchasePrice,
    required double currentPrice,
  }) {
    if (purchasePrice == 0) return 0.0;
    return ((currentPrice - purchasePrice) / purchasePrice) * 100;
  }
}

class _AssetMetadata {
  final String name;
  final double basePrice;
  final double volatility; // Annual volatility (0.0 to 1.0)
  final double trend; // Annual trend (0.0 to 1.0)
  final String sector;
  final String type;

  const _AssetMetadata({
    required this.name,
    required this.basePrice,
    required this.volatility,
    required this.trend,
    required this.sector,
    required this.type,
  });
}

class _PricePoint {
  final DateTime date;
  final double price;

  _PricePoint({
    required this.date,
    required this.price,
  });
}

class _PriceData {
  final double currentPrice;
  final double change;
  final double changePercent;
  final double previousClose;

  _PriceData({
    required this.currentPrice,
    required this.change,
    required this.changePercent,
    required this.previousClose,
  });
}

class _MarketStats {
  final double open;
  final double high;
  final double low;
  final double week52High;
  final double week52Low;
  final double marketCap;
  final int volume;
  final double peRatio;

  _MarketStats({
    required this.open,
    required this.high,
    required this.low,
    required this.week52High,
    required this.week52Low,
    required this.marketCap,
    required this.volume,
    required this.peRatio,
  });
}

