import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Application Configuration
/// Manages environment variables and app settings
class AppConfig {
  static const String _defaultApiKey = ''; // Empty for safety

  /// Initialize configuration (load .env file)
  static Future<void> initialize() async {
    try {
      await dotenv.load(fileName: '.env');
      if (kDebugMode) {
        final openAiKey = openAiApiKey;
        debugPrint('📋 AppConfig initialized:');
        debugPrint('   OpenAI: ${openAiKey.isNotEmpty ? "✅ Configured (${openAiKey.substring(0, 7)}...)" : "❌ Not configured"}');
      }
    } catch (e) {
      // .env file not found - use defaults or throw error
      if (kDebugMode) {
        debugPrint('⚠️ Warning: .env file not found. Using defaults.');
        debugPrint('   OpenAI: ${isOpenAiConfigured ? "✅ Configured" : "❌ Not configured"}');
      }
    }
  }

  /// Get OpenAI API Key from environment variables
  static String get openAiApiKey {
    return dotenv.env['OPENAI_API_KEY'] ?? _defaultApiKey;
  }

  /// Check if OpenAI API key is configured
  static bool get isOpenAiConfigured {
    final key = openAiApiKey;
    return key.isNotEmpty && key != _defaultApiKey;
  }

  /// When [.env] has `AUTH_BYPASS=true` (or `1` / `yes`), email/password sign-in skips Firebase.
  static bool get isAuthBypassEnabled {
    try {
      final v = dotenv.env['AUTH_BYPASS']?.toLowerCase().trim();
      return v == 'true' || v == '1' || v == 'yes';
    } catch (_) {
      return false;
    }
  }

  /// Stable Firestore-oriented id when bypassing Firebase Auth (no signed-in Firebase user).
  static const String authBypassFirestoreUid = 'testflight-bypass';

  /// OpenAI API Base URL
  static const String openAiBaseUrl = 'https://api.openai.com/v1';

  /// OpenAI Model to use
  static const String openAiModel = 'gpt-4o-mini'; // Cost-effective, fast

  /// Default temperature for AI responses
  static const double defaultTemperature = 0.7;

  /// Max tokens for AI responses (to control costs)
  static const int defaultMaxTokens = 500;

  
  /// Cache TTL for market data (5 minutes for prices, 1 hour for historical)
  static const Duration priceCacheTTL = Duration(minutes: 5);
  static const Duration historyCacheTTL = Duration(hours: 1);
  
  /// Price delay threshold (15 minutes = delayed)
  static const int priceDelayThresholdMinutes = 15;

  /// Trading Simulator Settings
  static const double defaultInitialCashBalance = 100000.0; // ₦100,000 default starting cash
  static const Duration priceUpdateInterval = Duration(minutes: 5); // Update prices every 5 minutes
}

