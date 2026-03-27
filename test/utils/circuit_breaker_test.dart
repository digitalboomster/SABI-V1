import 'package:flutter_test/flutter_test.dart';
import 'package:savvy_bee_invest/core/utils/circuit_breaker.dart';
import 'package:savvy_bee_invest/core/errors/app_exceptions.dart';

void main() {
  group('CircuitBreaker', () {
    late CircuitBreaker breaker;

    setUp(() {
      breaker = CircuitBreaker(
        name: 'test',
        failureThreshold: 3,
        resetTimeout: const Duration(milliseconds: 100),
      );
    });

    test('should start in closed state', () {
      expect(breaker.state, CircuitState.closed);
      expect(breaker.isClosed, true);
    });

    test('should open after threshold failures', () async {
      // Execute failing operations
      for (var i = 0; i < 3; i++) {
        try {
          await breaker.execute(() async {
            throw NetworkException('Test error');
          });
        } catch (e) {
          // Expected to fail
        }
      }

      expect(breaker.state, CircuitState.open);
      expect(breaker.isOpen, true);
    });

    test('should reject requests when open', () async {
      // Open the circuit
      for (var i = 0; i < 3; i++) {
        try {
          await breaker.execute(() async {
            throw NetworkException('Test error');
          });
        } catch (e) {
          // Expected
        }
      }

      // Should reject immediately
      expect(() => breaker.execute(() async => 'success'),
          throwsA(isA<CircuitBreakerException>()));
    });

    test('should allow reset', () {
      breaker.reset();
      expect(breaker.state, CircuitState.closed);
    });
  });

  group('CircuitBreakerManager', () {
    test('should get or create breaker', () {
      final manager = CircuitBreakerManager();
      final breaker1 = manager.getBreaker('test1');
      final breaker2 = manager.getBreaker('test1');

      expect(breaker1, breaker2); // Same instance
    });

    test('should create different breakers for different names', () {
      final manager = CircuitBreakerManager();
      final breaker1 = manager.getBreaker('test1');
      final breaker2 = manager.getBreaker('test2');

      expect(breaker1, isNot(breaker2));
    });

    tearDown(() {
      CircuitBreakerManager().disposeAll();
    });
  });
}

