/// Backend API Service - Handles calls to FastAPI backend
import 'package:flutter/foundation.dart';
import 'api_client.dart';
import 'mode_router.dart';

class BackendApiService {
  final ApiClient _apiClient = ApiClient();
  final ModeRouter _modeRouter = ModeRouter();

  /// Create risk profile using backend LLM
  /// POST /api/v1/risk/profile
  Future<Map<String, dynamic>> createRiskProfile({
    required String userId,
    required List<Map<String, String>> messages,
  }) async {
    try {
      final response = await _apiClient.post(
        '/api/v1/risk/profile',
        body: {
          'user_id': userId,
          'messages': messages,
        },
      );
      return response;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Backend API Error (risk/profile): $e');
      }
      rethrow;
    }
  }

  /// Construct portfolio using backend AI engine
  /// POST /api/v1/portfolio/construct
  Future<Map<String, dynamic>> constructPortfolio({
    required String userId,
    required String riskPersona,
    required List<Map<String, dynamic>> goals,
    bool shariah = false,
  }) async {
    try {
      final response = await _apiClient.post(
        '/api/v1/portfolio/construct',
        body: {
          'user_id': userId,
          'risk_persona': riskPersona,
          'goals': goals,
          'options': {
            'shariah': shariah,
          },
        },
      );
      return response;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Backend API Error (portfolio/construct): $e');
      }
      rethrow;
    }
  }
}

