import 'dart:async';
import 'package:flutter/foundation.dart';

/// Retry Handler with Exponential Backoff
/// Handles transient failures with smart retry logic
class RetryHandler {
  /// Execute a function with retry logic
  /// Returns the result of the function, or throws the last error after max retries
  static Future<T> retry<T>({
    required Future<T> Function() operation,
    int maxRetries = 3,
    Duration initialDelay = const Duration(seconds: 1),
    double backoffMultiplier = 2.0,
    Duration maxDelay = const Duration(seconds: 10),
    bool Function(dynamic error)? shouldRetry,
    String? operationName,
  }) async {
    int attempt = 0;
    Duration delay = initialDelay;
    Exception? lastError;

    while (attempt <= maxRetries) {
      try {
        return await operation();
      } catch (e) {
        lastError = e is Exception ? e : Exception(e.toString());
        
        // Check if we should retry this error
        if (shouldRetry != null && !shouldRetry(e)) {
          rethrow;
        }

        // Don't retry on the last attempt
        if (attempt >= maxRetries) {
          debugPrint('❌ $operationName failed after ${attempt + 1} attempts: $e');
          rethrow;
        }

        attempt++;
        debugPrint('⚠️ $operationName failed (attempt $attempt/${maxRetries + 1}). Retrying in ${delay.inSeconds}s...');

        // Wait before retrying with exponential backoff
        await Future.delayed(delay);

        // Calculate next delay with exponential backoff
        delay = Duration(
          milliseconds: (delay.inMilliseconds * backoffMultiplier).ceil(),
        );
        if (delay > maxDelay) {
          delay = maxDelay;
        }
      }
    }

    throw lastError ?? Exception('Operation failed');
  }

  /// Execute with timeout and retry
  static Future<T> retryWithTimeout<T>({
    required Future<T> Function() operation,
    Duration timeout = const Duration(seconds: 5),
    int maxRetries = 2,
    String? operationName,
  }) async {
    return retry<T>(
      operation: () async {
        return await operation().timeout(
          timeout,
          onTimeout: () {
            throw TimeoutException('$operationName timed out after ${timeout.inSeconds}s');
          },
        );
      },
      maxRetries: maxRetries,
      initialDelay: const Duration(milliseconds: 500),
      shouldRetry: (error) => error is TimeoutException || 
                              error.toString().contains('unavailable') ||
                              error.toString().contains('timeout') ||
                              error.toString().contains('connection'),
      operationName: operationName,
    );
  }

  /// Check if error is transient (should retry)
  static bool isTransientError(dynamic error) {
    final errorString = error.toString().toLowerCase();
    return errorString.contains('unavailable') ||
           errorString.contains('timeout') ||
           errorString.contains('network') ||
           errorString.contains('connection') ||
           errorString.contains('retry') ||
           errorString.contains('socket');
  }
}

