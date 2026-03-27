/// Stock Quote Model
/// Represents real-time stock price data from market data API
class StockQuote {
  final String symbol;
  final String name;
  final double currentPrice;
  final double previousClose;
  final double change;
  final double changePercent;
  final double? open;
  final double? high;
  final double? low;
  final double? volume;
  final double? marketCap;
  final double? peRatio;
  final DateTime lastUpdated;
  final bool isDelayed; // True if price is delayed (15+ minutes old)
  final int? delayMinutes; // Minutes of delay (null if real-time)

  StockQuote({
    required this.symbol,
    required this.name,
    required this.currentPrice,
    required this.previousClose,
    required this.change,
    required this.changePercent,
    this.open,
    this.high,
    this.low,
    this.volume,
    this.marketCap,
    this.peRatio,
    required this.lastUpdated,
    this.isDelayed = false,
    this.delayMinutes,
  });

  /// Create from JSON (Yahoo Finance API response)
  factory StockQuote.fromJson(Map<String, dynamic> json, String symbol) {
    final result = json['result'] as List?;
    if (result == null || result.isEmpty) {
      throw FormatException('Invalid stock quote data for $symbol');
    }

    final quote = result[0];
    final meta = quote['meta'] as Map<String, dynamic>? ?? {};
    final regularMarketPrice = meta['regularMarketPrice'] as num? ?? 0.0;
    final previousClose = (meta['previousClose'] as num?)?.toDouble() ?? regularMarketPrice.toDouble();
    final currentPrice = regularMarketPrice.toDouble();
    final change = currentPrice - previousClose;
    final changePercent = previousClose > 0 ? (change / previousClose) * 100 : 0.0;

    return StockQuote(
      symbol: symbol,
      name: meta['longName'] as String? ?? symbol,
      currentPrice: currentPrice,
      previousClose: previousClose,
      change: change,
      changePercent: changePercent,
      open: (meta['regularMarketOpen'] as num?)?.toDouble(),
      high: (meta['regularMarketDayHigh'] as num?)?.toDouble(),
      low: (meta['regularMarketDayLow'] as num?)?.toDouble(),
      volume: (meta['regularMarketVolume'] as num?)?.toDouble(),
      marketCap: (meta['marketCap'] as num?)?.toDouble(),
      peRatio: (meta['trailingPE'] as num?)?.toDouble(),
      lastUpdated: DateTime.now(),
      isDelayed: false,
      delayMinutes: null,
    );
  }

  /// Create from cached data
  factory StockQuote.fromCache(Map<String, dynamic> json) {
    return StockQuote(
      symbol: json['symbol'] as String,
      name: json['name'] as String,
      currentPrice: (json['currentPrice'] as num).toDouble(),
      previousClose: (json['previousClose'] as num).toDouble(),
      change: (json['change'] as num).toDouble(),
      changePercent: (json['changePercent'] as num).toDouble(),
      open: (json['open'] as num?)?.toDouble(),
      high: (json['high'] as num?)?.toDouble(),
      low: (json['low'] as num?)?.toDouble(),
      volume: (json['volume'] as num?)?.toDouble(),
      marketCap: (json['marketCap'] as num?)?.toDouble(),
      peRatio: (json['peRatio'] as num?)?.toDouble(),
      lastUpdated: DateTime.parse(json['lastUpdated'] as String),
      isDelayed: json['isDelayed'] as bool? ?? false,
      delayMinutes: json['delayMinutes'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'name': name,
      'currentPrice': currentPrice,
      'previousClose': previousClose,
      'change': change,
      'changePercent': changePercent,
      'open': open,
      'high': high,
      'low': low,
      'volume': volume,
      'marketCap': marketCap,
      'peRatio': peRatio,
      'lastUpdated': lastUpdated.toIso8601String(),
      'isDelayed': isDelayed,
      'delayMinutes': delayMinutes,
    };
  }

  StockQuote copyWith({
    String? symbol,
    String? name,
    double? currentPrice,
    double? previousClose,
    double? change,
    double? changePercent,
    double? open,
    double? high,
    double? low,
    double? volume,
    double? marketCap,
    double? peRatio,
    DateTime? lastUpdated,
    bool? isDelayed,
    int? delayMinutes,
  }) {
    return StockQuote(
      symbol: symbol ?? this.symbol,
      name: name ?? this.name,
      currentPrice: currentPrice ?? this.currentPrice,
      previousClose: previousClose ?? this.previousClose,
      change: change ?? this.change,
      changePercent: changePercent ?? this.changePercent,
      open: open ?? this.open,
      high: high ?? this.high,
      low: low ?? this.low,
      volume: volume ?? this.volume,
      marketCap: marketCap ?? this.marketCap,
      peRatio: peRatio ?? this.peRatio,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      isDelayed: isDelayed ?? this.isDelayed,
      delayMinutes: delayMinutes ?? this.delayMinutes,
    );
  }
}

/// Price History Point Model
/// Represents a single data point in historical price data
class PriceHistoryPoint {
  final DateTime date;
  final double price;
  final double? open;
  final double? high;
  final double? low;
  final double? close;
  final double? volume;

  PriceHistoryPoint({
    required this.date,
    required this.price,
    this.open,
    this.high,
    this.low,
    this.close,
    this.volume,
  });

  factory PriceHistoryPoint.fromJson(Map<String, dynamic> json) {
    return PriceHistoryPoint(
      date: DateTime.fromMillisecondsSinceEpoch(
        (json['date'] as num).toInt() * 1000,
      ),
      price: (json['close'] as num?)?.toDouble() ?? (json['price'] as num).toDouble(),
      open: (json['open'] as num?)?.toDouble(),
      high: (json['high'] as num?)?.toDouble(),
      low: (json['low'] as num?)?.toDouble(),
      close: (json['close'] as num?)?.toDouble(),
      volume: (json['volume'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.millisecondsSinceEpoch ~/ 1000,
      'price': price,
      'open': open,
      'high': high,
      'low': low,
      'close': close ?? price,
      'volume': volume,
    };
  }
}
