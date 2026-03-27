import 'package:flutter_test/flutter_test.dart';
import 'package:savvy_bee_invest/core/utils/retry_helper.dart';
import 'package:savvy_bee_invest/core/errors/app_exceptions.dart';

void main() {
  group('RetryHelper', () {
    test('should succeed on first attempt', () async {
      var attempts = 0;
      final result = await RetryHelper.retry(
        operation: () async {
          attempts++;
          return 'success';
        },
      );

      expect(result, 'success');
      expect(attempts, 1);
    });

    test('should retry on retriable errors', () async {
      var attempts = 0;
      
      try {
        await RetryHelper.retry(
          operation: () async {
            attempts++;
            throw NetworkException('Network error');
          },
          config: RetryConfig.network.copyWith(maxAttempts: 3),
        );
        fail('Should have thrown');
      } catch (e) {
        expect(e, isA<NetworkException>());
        expect(attempts, 3); // Should have retried 3 times
      }
    });

    test('should not retry non-retriable errors', () async {
      var attempts = 0;
      
      try {
        await RetryHelper.retry(
          operation: () async {
            attempts++;
            throw Exception('Non-retriable error');
          },
        );
        fail('Should have thrown');
      } catch (e) {
        expect(attempts, 1); // Should not retry
      }
    });
  });

  group('RetryConfig', () {
    test('should create network config with defaults', () {
      const config = RetryConfig.network;
      expect(config.maxAttempts, 3);
      expect(config.initialDelay, const Duration(seconds: 1));
    });

    test('should create API config with longer delays', () {
      const config = RetryConfig.api;
      expect(config.maxAttempts, 3);
      expect(config.initialDelay, const Duration(seconds: 2));
    });
  });
}

// Extension to allow copying RetryConfig
extension RetryConfigExtension on RetryConfig {
  RetryConfig copyWith({
    int? maxAttempts,
    Duration? initialDelay,
    Duration? maxDelay,
    double? backoffMultiplier,
  }) {
    return RetryConfig(
      maxAttempts: maxAttempts ?? this.maxAttempts,
      initialDelay: initialDelay ?? this.initialDelay,
      maxDelay: maxDelay ?? this.maxDelay,
      backoffMultiplier: backoffMultiplier ?? this.backoffMultiplier,
      shouldRetry: shouldRetry,
    );
  }
}

