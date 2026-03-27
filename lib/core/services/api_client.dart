/// API Client - Makes HTTP requests with ModeRouter routing
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'mode_router.dart';

class ApiClient {
  final ModeRouter _modeRouter = ModeRouter();
  
  /// Make GET request
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? headers,
    Map<String, dynamic>? queryParams,
  }) async {
    final url = _buildUrl(endpoint, queryParams);
    
    if (kDebugMode) {
      debugPrint('API GET: $url');
    }
    
    final response = await http.get(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
        ...?headers,
      },
    );
    
    return _handleResponse(response);
  }
  
  /// Make POST request
  Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final url = _modeRouter.buildUrl(endpoint);
    
    if (kDebugMode) {
      debugPrint('API POST: $url');
      if (body != null) {
        debugPrint('Body: ${jsonEncode(body)}');
      }
    }
    
    final response = await http.post(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
        ...?headers,
      },
      body: body != null ? jsonEncode(body) : null,
    );
    
    return _handleResponse(response);
  }
  
  /// Build URL with query params
  String _buildUrl(String endpoint, Map<String, dynamic>? queryParams) {
    final url = _modeRouter.buildUrl(endpoint);
    if (queryParams == null || queryParams.isEmpty) {
      return url;
    }
    
    final uri = Uri.parse(url);
    final params = Map<String, String>.from(uri.queryParameters);
    queryParams.forEach((key, value) {
      params[key] = value.toString();
    });
    
    return uri.replace(queryParameters: params).toString();
  }
  
  /// Handle HTTP response
  Map<String, dynamic> _handleResponse(http.Response response) {
    if (kDebugMode) {
      debugPrint('API Response: ${response.statusCode}');
    }
    
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) {
        return {};
      }
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw ApiException(
        statusCode: response.statusCode,
        message: response.body,
      );
    }
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;
  
  ApiException({required this.statusCode, required this.message});
  
  @override
  String toString() => 'ApiException: $statusCode - $message';
}

