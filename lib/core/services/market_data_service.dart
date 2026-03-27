import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../../features/portfolio/models/stock_quote.dart';
import 'asset_data_service.dart';

/// Market Data Service
/// Uses simulated market data for consistent demo experience
/// Supports Nigerian stocks (NSE format) and international stocks
class MarketDataService {
  static final MarketDataService _instance = MarketDataService._internal();
  factory MarketDataService() => _instance;
  MarketDataService._internal();

  final http.Client _client = http.Client();
  final AssetDataService _assetDataService = AssetDataService();
  SharedPreferences? _prefs;

  /// Initialize service (load cache)
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Get stock quote for a single symbol
  /// Supports both NSE (DANGCEM.LG) and international (AAPL) formats
  /// Falls back to mock data if real API fails
  Future<StockQuote> getQuote(String symbol) async {
    try {
      // Paper-trading deterministic universe: if we recognize the symbol,
      // generate consistent simulated data instead of hitting external APIs.
      final simulated = _tryGetSimulatedQuote(symbol);
      if (simulated != null) {
        await _cacheQuote(simulated);
        return simulated;
      }

      // Check cache first
      final cached = await _getCachedQuote(symbol);
      if (cached != null) {
        final age = DateTime.now().difference(cached.lastUpdated);
        if (age < AppConfig.priceCacheTTL) {
          return cached;
        }
      }
      
      // Generate simulated quote
      final quote = _generateMockQuote(symbol);
      await _cacheQuote(quote);
      return quote;
    } catch (e) {
      debugPrint('Error fetching quote for $symbol: $e');
      
      // Final fallback: Generate mock price
      return _generateMockQuote(symbol);
    }
  }

  /// Get quotes for multiple symbols (batch fetch)
  /// Uses caching to minimize API calls
  Future<List<StockQuote>> getQuotes(List<String> symbols) async {
    final results = <StockQuote>[];
    
    // Check cache first for all symbols
    final cachedQuotes = <String, StockQuote?>{};
    for (final symbol in symbols) {
      final cached = await _getCachedQuote(symbol);
      cachedQuotes[symbol] = cached;
      if (cached != null) {
        results.add(cached);
      }
    }
    
    // Only fetch symbols not in cache
    final symbolsToFetch = symbols.where((s) => cachedQuotes[s] == null).toList();
    
    if (symbolsToFetch.isEmpty) {
      return results;
    }
    
    // Fetch in smaller batches (5 at a time) to avoid rate limits
    for (int i = 0; i < symbolsToFetch.length; i += 5) {
      final batch = symbolsToFetch.skip(i).take(5).toList();
      
      try {
        // Fetch in parallel but with rate limiting
        final batchResults = await Future.wait(
          batch.map((symbol) => getQuote(symbol).catchError((e) {
            debugPrint('Failed to fetch $symbol: $e');
            // Return cached or mock if available
            return cachedQuotes[symbol] ?? _generateMockQuote(symbol);
          })),
        );
        results.addAll(batchResults);
      } catch (e) {
        debugPrint('Batch fetch failed: $e');
        // Continue with remaining batches
      }
      
      // Small delay between batches to respect rate limits (reduced from 500ms)
      if (i + 5 < symbolsToFetch.length) {
        await Future.delayed(const Duration(milliseconds: 200));
      }
    }
    
    return results;
  }

  /// Watch a stock quote with periodic updates
  /// Returns a stream that emits new quotes every 5 minutes
  Stream<StockQuote> watchQuote(String symbol) async* {
    // Emit current quote immediately
    yield await getQuote(symbol);
    
    // Then emit updates periodically
    await for (final _ in Stream.periodic(AppConfig.priceUpdateInterval)) {
      yield await getQuote(symbol);
    }
  }

  /// Get historical price data for a symbol
  Future<List<PriceHistoryPoint>> getPriceHistory(
    String symbol,
    Duration period,
  ) async {
    try {
      // Deterministic simulated history for known assets
      final simulated = _tryGetSimulatedHistory(symbol, period);
      if (simulated != null) {
        return simulated;
      }

      // Check cache first
      final cacheKey = 'history_${symbol}_${period.inDays}';
      final cached = await _getCachedHistory(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        return cached;
      }

      // Generate simulated history
      final history = await _fetchHistoryFromAPI(symbol, period);
      
      // Cache the result
      await _cacheHistory(cacheKey, history);
      
      return history;
    } catch (e) {
      debugPrint('Error fetching history for $symbol: $e');
      
      // Return cached data if available
      final cacheKey = 'history_${symbol}_${period.inDays}';
      final cached = await _getCachedHistory(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        return cached;
      }
      
      // No mock data - throw exception
      throw MarketDataException('Failed to fetch price history for $symbol: $e');
    }
  }

  StockQuote? _tryGetSimulatedQuote(String symbol) {
    final meta = _assetDataService.getAssetMetadata(symbol);
    if (meta == null) return null;

    final history = _assetDataService.generatePriceHistory(
      symbol: symbol,
      days: 365,
    );
    final priceData = _assetDataService.calculatePriceData(history);
    final stats = _assetDataService.getMarketStats(symbol, priceData.currentPrice, history);

    final now = DateTime.now();
    return StockQuote(
      symbol: symbol.toUpperCase(),
      name: _assetDataService.getAssetName(symbol),
      currentPrice: priceData.currentPrice,
      previousClose: priceData.previousClose,
      change: priceData.change,
      changePercent: priceData.changePercent,
      open: stats.open,
      high: stats.high,
      low: stats.low,
      volume: stats.volume.toDouble(),
      marketCap: stats.marketCap,
      peRatio: stats.peRatio,
      lastUpdated: now,
      isDelayed: true,
      delayMinutes: 15,
    );
  }

  List<PriceHistoryPoint>? _tryGetSimulatedHistory(String symbol, Duration period) {
    final meta = _assetDataService.getAssetMetadata(symbol);
    if (meta == null) return null;

    final days = period.inDays <= 0 ? 30 : period.inDays.clamp(1, 365);
    final history = _assetDataService.generatePriceHistory(symbol: symbol, days: days);
    return history
        .map((p) => PriceHistoryPoint(
              date: (p as dynamic).date as DateTime,
              price: (p as dynamic).price as double,
            ))
        .toList();
  }



  /// Generate historical data using simulated data
  Future<List<PriceHistoryPoint>> _fetchHistoryFromAPI(
    String symbol,
    Duration period,
  ) async {
    // Use simulated history from AssetDataService
    final days = period.inDays <= 0 ? 30 : period.inDays.clamp(1, 365);
    final history = _assetDataService.generatePriceHistory(symbol: symbol, days: days);
    return history
        .map((p) => PriceHistoryPoint(
              date: (p as dynamic).date as DateTime,
              price: (p as dynamic).price as double,
            ))
        .toList();
  }

  /// Cache quote in SharedPreferences
  Future<void> _cacheQuote(StockQuote quote) async {
    if (_prefs == null) return;
    
    final key = 'quote_${quote.symbol}';
    await _prefs!.setString(key, jsonEncode(quote.toJson()));
  }

  /// Get cached quote from SharedPreferences
  Future<StockQuote?> _getCachedQuote(String symbol) async {
    if (_prefs == null) return null;
    
    final key = 'quote_$symbol';
    final cached = _prefs!.getString(key);
    if (cached == null) return null;
    
    try {
      final json = jsonDecode(cached) as Map<String, dynamic>;
      return StockQuote.fromCache(json);
    } catch (e) {
      debugPrint('Error parsing cached quote: $e');
      return null;
    }
  }

  /// Cache history in SharedPreferences
  Future<void> _cacheHistory(String key, List<PriceHistoryPoint> history) async {
    if (_prefs == null) return;
    
    final json = history.map((p) => p.toJson()).toList();
    await _prefs!.setString(key, jsonEncode(json));
  }

  /// Get cached history from SharedPreferences
  Future<List<PriceHistoryPoint>?> _getCachedHistory(String key) async {
    if (_prefs == null) return null;
    
    final cached = _prefs!.getString(key);
    if (cached == null) return null;
    
    try {
      final json = jsonDecode(cached) as List;
      return json.map((p) => PriceHistoryPoint.fromJson(p as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('Error parsing cached history: $e');
      return null;
    }
  }

  /// Generate mock quote when real API fails
  /// Uses deterministic algorithm based on symbol hash
  StockQuote _generateMockQuote(String symbol) {
    // Create deterministic price based on symbol hash
    final symbolHash = symbol.hashCode;
    final basePrice = 50.0 + (symbolHash.abs() % 500); // Price between ₦50-₦550
    
    // Use current time to add some variation
    final now = DateTime.now();
    final timeVariation = (now.hour * 60 + now.minute) % 100;
    final currentPrice = basePrice + (timeVariation * 0.1);
    
    // Calculate change from previous close (simulate small movement)
    final previousClose = currentPrice * (0.98 + (symbolHash.abs() % 5) * 0.01);
    final change = currentPrice - previousClose;
    final changePercent = previousClose > 0 ? (change / previousClose) * 100 : 0.0;
    
    return StockQuote(
      symbol: symbol,
      name: _getSymbolName(symbol),
      currentPrice: currentPrice,
      previousClose: previousClose,
      change: change,
      changePercent: changePercent,
      open: previousClose * 1.01,
      high: currentPrice * 1.02,
      low: currentPrice * 0.98,
      volume: 1000000 + (symbolHash.abs() % 5000000),
      marketCap: currentPrice * 1000000,
      peRatio: 15.0 + (symbolHash.abs() % 20),
      lastUpdated: now,
      isDelayed: true, // Mock data is always delayed
      delayMinutes: 15, // Standard 15-minute delay for mock data
    );
  }

  /// Get friendly name for symbol
  String _getSymbolName(String symbol) {
    final nameMap = {
      'DANGCEM': 'Dangote Cement',
      'GTCO': 'Guaranty Trust Bank',
      'MTNN': 'MTN Nigeria',
      'NESTLE': 'Nestle Nigeria',
      'ZENITHBANK': 'Zenith Bank',
      'UBA': 'United Bank for Africa',
      'ACCESS': 'Access Bank',
      'AAPL': 'Apple Inc.',
      'GOOGL': 'Alphabet Inc.',
      'MSFT': 'Microsoft Corporation',
      'TSLA': 'Tesla Inc.',
    };
    
    // Remove .LG suffix if present
    final cleanSymbol = symbol.replaceAll('.LG', '');
    return nameMap[cleanSymbol] ?? cleanSymbol;
  }

  /// Calculate delay in minutes from last update
  int _calculateDelayMinutes(DateTime lastUpdated) {
    final now = DateTime.now();
    final difference = now.difference(lastUpdated);
    return difference.inMinutes;
  }
}

/// Exception for market data errors
class MarketDataException implements Exception {
  final String message;
  MarketDataException(this.message);
  
  @override
  String toString() => 'MarketDataException: $message';
}
