import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// AI Cache Service - Caches AI responses to reduce API costs
class AICacheService {
  static const String _cachePrefix = 'ai_cache_';
  static const Duration _defaultTTL = Duration(hours: 24);

  /// Get cached AI response
  Future<String?> getCachedResponse(String cacheKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString('$_cachePrefix$cacheKey');

      if (cachedData == null) return null;

      final cacheEntry = CacheEntry.fromJson(jsonDecode(cachedData));

      // Check if cache is expired
      if (DateTime.now().difference(cacheEntry.timestamp) > _defaultTTL) {
        await prefs.remove('$_cachePrefix$cacheKey');
        return null;
      }

      return cacheEntry.response;
    } catch (e) {
      // Cache error - don't break the app
      return null;
    }
  }

  /// Cache AI response
  Future<void> cacheResponse(String cacheKey, String response) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheEntry = CacheEntry(
        response: response,
        timestamp: DateTime.now(),
      );

      await prefs.setString(
        '$_cachePrefix$cacheKey',
        jsonEncode(cacheEntry.toJson()),
      );
    } catch (e) {
      // Cache error - don't break the app
    }
  }

  /// Generate cache key from prompt and context
  String generateCacheKey({
    required String prompt,
    Map<String, dynamic>? context,
  }) {
    final buffer = StringBuffer();
    buffer.write(prompt);
    if (context != null) {
      // Include relevant context fields that affect the response
      if (context.containsKey('riskCategory')) {
        buffer.write(context['riskCategory']);
      }
      if (context.containsKey('persona')) {
        buffer.write(context['persona']);
      }
      if (context.containsKey('portfolioValue')) {
        buffer.write(context['portfolioValue'].toString());
      }
    }

    final bytes = utf8.encode(buffer.toString());
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Clear all cached responses
  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys()
          .where((key) => key.startsWith(_cachePrefix))
          .toList();

      for (final key in keys) {
        await prefs.remove(key);
      }
    } catch (e) {
      // Ignore cache errors
    }
  }

  /// Clear expired cache entries
  Future<void> clearExpiredCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys()
          .where((key) => key.startsWith(_cachePrefix))
          .toList();

      for (final key in keys) {
        final cachedData = prefs.getString(key);
        if (cachedData != null) {
          try {
            final cacheEntry = CacheEntry.fromJson(jsonDecode(cachedData));
            if (DateTime.now().difference(cacheEntry.timestamp) > _defaultTTL) {
              await prefs.remove(key);
            }
          } catch (e) {
            // Remove invalid cache entries
            await prefs.remove(key);
          }
        }
      }
    } catch (e) {
      // Ignore cache errors
    }
  }
}

/// Cache Entry Model
class CacheEntry {
  final String response;
  final DateTime timestamp;

  const CacheEntry({
    required this.response,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'response': response,
        'timestamp': timestamp.toIso8601String(),
      };

  factory CacheEntry.fromJson(Map<String, dynamic> json) => CacheEntry(
        response: json['response'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
      );
}

