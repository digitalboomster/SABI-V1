import 'dart:async';
import 'dart:math';
import '../errors/app_exceptions.dart';

/// Retry configuration
class RetryConfig {
  final int maxAttempts;
  final Duration initialDelay;
  final Duration maxDelay;
  final double backoffMultiplier;
  final bool Function(Object)? shouldRetry;

  const RetryConfig({
    this.maxAttempts = 3,
    this.initialDelay = const Duration(seconds: 1),
    this.maxDelay = const Duration(seconds: 30),
    this.backoffMultiplier = 2.0,
    this.shouldRetry,
  });

  /// Default retry config for network calls
  static const RetryConfig network = RetryConfig(
    maxAttempts: 3,
    initialDelay: Duration(seconds: 1),
    maxDelay: Duration(seconds: 30),
    backoffMultiplier: 2.0,
  );

  /// Retry config for API calls with longer delays
  static const RetryConfig api = RetryConfig(
    maxAttempts: 3,
    initialDelay: Duration(seconds: 2),
    maxDelay: Duration(seconds: 60),
    backoffMultiplier: 2.0,
  );
}

/// Retry Helper - Provides retry logic with exponential backoff
class RetryHelper {
  /// Execute a function with retry logic
  static Future<T> retry<T>({
    required Future<T> Function() operation,
    RetryConfig config = RetryConfig.network,
    String? operationName,
  }) async {
    int attempt = 0;
    Duration delay = config.initialDelay;
    final random = Random();

    while (attempt < config.maxAttempts) {
      try {
        return await operation();
      } catch (e) {
        attempt++;

        // Check if we should retry this error
        if (config.shouldRetry != null && !config.shouldRetry!(e)) {
          rethrow;
        }

        // Check if it's a retriable error
        if (!_isRetriableError(e)) {
          rethrow;
        }

        // If this was the last attempt, throw
        if (attempt >= config.maxAttempts) {
          rethrow;
        }

        // Calculate delay with jitter to avoid thundering herd
        final jitter = Duration(
          milliseconds: random.nextInt(500),
        );
        final totalDelay = Duration(
          milliseconds: (delay.inMilliseconds * config.backoffMultiplier)
              .round()
              .clamp(0, config.maxDelay.inMilliseconds),
        ) + jitter;

        // Wait before retrying
        await Future.delayed(totalDelay);

        // Update delay for next iteration
        delay = Duration(
          milliseconds: (delay.inMilliseconds * config.backoffMultiplier)
              .round()
              .clamp(0, config.maxDelay.inMilliseconds),
        );
      }
    }

    throw Exception('Retry failed after ${config.maxAttempts} attempts');
  }

  /// Check if an error is retriable
  static bool _isRetriableError(Object error) {
    // Retry on network errors and timeouts
    if (error is NetworkException) {
      return true;
    }

    // Retry on 5xx server errors
    if (error is AppException) {
      final message = error.message.toLowerCase();
      return message.contains('timeout') ||
          message.contains('connection') ||
          message.contains('500') ||
          message.contains('502') ||
          message.contains('503') ||
          message.contains('504');
    }

    // Don't retry on client errors (4xx)
    return false;
  }

  /// Execute operation with retry and timeout
  static Future<T> retryWithTimeout<T>({
    required Future<T> Function() operation,
    RetryConfig config = RetryConfig.network,
    Duration timeout = const Duration(seconds: 30),
    String? operationName,
  }) async {
    return retry<T>(
      operation: () async {
        return await operation().timeout(
          timeout,
          onTimeout: () {
            throw NetworkException(
              'Operation timed out after ${timeout.inSeconds} seconds',
            );
          },
        );
      },
      config: config,
      operationName: operationName,
    );
  }
}

