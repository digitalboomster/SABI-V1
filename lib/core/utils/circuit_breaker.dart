import 'dart:async';
import '../errors/app_exceptions.dart';

/// Circuit breaker states
enum CircuitState {
  closed, // Normal operation
  open, // Failing, reject requests immediately
  halfOpen, // Testing if service recovered
}

/// Circuit breaker for protecting services from cascading failures
class CircuitBreaker {
  final String name;
  final int failureThreshold;
  final Duration timeout;
  final Duration resetTimeout;

  int _failureCount = 0;
  CircuitState _state = CircuitState.closed;
  DateTime? _lastFailureTime;
  Timer? _resetTimer;

  CircuitBreaker({
    required this.name,
    this.failureThreshold = 5,
    this.timeout = const Duration(seconds: 60),
    this.resetTimeout = const Duration(seconds: 30),
  });

  /// Get current state
  CircuitState get state => _state;

  /// Check if circuit is open
  bool get isOpen => _state == CircuitState.open;

  /// Check if circuit is closed
  bool get isClosed => _state == CircuitState.closed;

  /// Check if circuit is half-open
  bool get isHalfOpen => _state == CircuitState.halfOpen;

  /// Execute operation with circuit breaker protection
  Future<T> execute<T>(Future<T> Function() operation) async {
    // If circuit is open, check if we should attempt half-open
    if (_state == CircuitState.open) {
      if (_lastFailureTime != null &&
          DateTime.now().difference(_lastFailureTime!) > resetTimeout) {
        _state = CircuitState.halfOpen;
      } else {
        throw CircuitBreakerException(
          'Circuit breaker is open for $name. Service unavailable.',
        );
      }
    }

    try {
      final result = await operation().timeout(
        timeout,
        onTimeout: () {
          throw NetworkException('Operation timed out');
        },
      );

      // Success - reset failure count and close circuit
      _onSuccess();
      return result;
    } catch (e) {
      _onFailure();
      rethrow;
    }
  }

  /// Handle successful operation
  void _onSuccess() {
    _failureCount = 0;
    _state = CircuitState.closed;
    _lastFailureTime = null;
    _resetTimer?.cancel();
    _resetTimer = null;
  }

  /// Handle failed operation
  void _onFailure() {
    _failureCount++;
    _lastFailureTime = DateTime.now();

    if (_state == CircuitState.halfOpen) {
      // Half-open test failed, open circuit again
      _state = CircuitState.open;
      _scheduleReset();
    } else if (_failureCount >= failureThreshold) {
      // Threshold reached, open circuit
      _state = CircuitState.open;
      _scheduleReset();
    }
  }

  /// Schedule circuit reset
  void _scheduleReset() {
    _resetTimer?.cancel();
    _resetTimer = Timer(resetTimeout, () {
      _state = CircuitState.halfOpen;
      _failureCount = 0;
    });
  }

  /// Reset circuit breaker manually
  void reset() {
    _failureCount = 0;
    _state = CircuitState.closed;
    _lastFailureTime = null;
    _resetTimer?.cancel();
    _resetTimer = null;
  }

  /// Dispose resources
  void dispose() {
    _resetTimer?.cancel();
    _resetTimer = null;
  }
}

/// Circuit breaker exception
class CircuitBreakerException extends AppException {
  const CircuitBreakerException(super.message, {super.originalError});
}

/// Circuit breaker manager - manages multiple circuit breakers
class CircuitBreakerManager {
  static final CircuitBreakerManager _instance = CircuitBreakerManager._internal();
  factory CircuitBreakerManager() => _instance;
  CircuitBreakerManager._internal();

  final Map<String, CircuitBreaker> _breakers = {};

  /// Get or create circuit breaker for a service
  CircuitBreaker getBreaker(String name, {
    int failureThreshold = 5,
    Duration timeout = const Duration(seconds: 60),
    Duration resetTimeout = const Duration(seconds: 30),
  }) {
    if (!_breakers.containsKey(name)) {
      _breakers[name] = CircuitBreaker(
        name: name,
        failureThreshold: failureThreshold,
        timeout: timeout,
        resetTimeout: resetTimeout,
      );
    }
    return _breakers[name]!;
  }

  /// Reset all circuit breakers
  void resetAll() {
    for (final breaker in _breakers.values) {
      breaker.reset();
    }
  }

  /// Dispose all circuit breakers
  void disposeAll() {
    for (final breaker in _breakers.values) {
      breaker.dispose();
    }
    _breakers.clear();
  }
}

