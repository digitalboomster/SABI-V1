/// ModeRouter - Routes API calls between Game Mode (simulate) and Live Mode (partner)
/// Central concept: Single UI/flow, dual backend routing via feature flag
import 'package:flutter/foundation.dart';

enum AppMode {
  game, // Uses /simulate/* endpoints
  live, // Uses /partner/* endpoints
}

class ModeRouter {
  static final ModeRouter _instance = ModeRouter._internal();
  factory ModeRouter() => _instance;
  ModeRouter._internal();

  AppMode _currentMode = AppMode.game;
  
  /// Get current mode
  AppMode get currentMode => _currentMode;
  
  /// Set mode (from settings/dev toggle)
  void setMode(AppMode mode) {
    _currentMode = mode;
    if (kDebugMode) {
      debugPrint('ModeRouter: Switched to ${mode.name} mode');
    }
  }
  
  /// Route endpoint based on current mode
  /// Example: /api/v1/trade -> /api/v1/simulate/trade (game) or /api/v1/partner/execute (live)
  String routeEndpoint(String baseEndpoint) {
    switch (_currentMode) {
      case AppMode.game:
        // Map to simulate endpoints
        if (baseEndpoint.contains('/trade') || baseEndpoint.contains('/execute')) {
          return baseEndpoint.replaceFirst('/api/v1/', '/api/v1/simulate/');
        }
        return baseEndpoint;
        
      case AppMode.live:
        // Map to partner endpoints
        if (baseEndpoint.contains('/trade') || baseEndpoint.contains('/execute')) {
          return baseEndpoint.replaceFirst('/api/v1/', '/api/v1/partner/');
        }
        return baseEndpoint;
    }
  }
  
  /// Get base API URL
  String get baseUrl {
    // TODO: Load from config
    const base = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:8000');
    return base;
  }
  
  /// Build full URL
  String buildUrl(String endpoint) {
    final routed = routeEndpoint(endpoint);
    if (routed.startsWith('http')) {
      return routed;
    }
    return '$baseUrl$routed';
  }
  
  /// Check if in game mode
  bool get isGameMode => _currentMode == AppMode.game;
  
  /// Check if in live mode
  bool get isLiveMode => _currentMode == AppMode.live;
}

