/// Result Type for Functional Error Handling
/// Either contains success value [T] or failure error [E]
sealed class Result<T, E> {
  const Result();
}

/// Success result with data
class Success<T, E> extends Result<T, E> {
  final T value;
  const Success(this.value);
}

/// Failure result with error
class Failure<T, E> extends Result<T, E> {
  final E error;
  const Failure(this.error);
}

/// Extension methods for Result
extension ResultExtension<T, E> on Result<T, E> {
  /// Check if result is success
  bool get isSuccess => this is Success<T, E>;

  /// Check if result is failure
  bool get isFailure => this is Failure<T, E>;

  /// Get value if success, null otherwise
  T? get valueOrNull => switch (this) {
        Success(value: final v) => v,
        Failure() => null,
      };

  /// Get error if failure, null otherwise
  E? get errorOrNull => switch (this) {
        Failure(error: final e) => e,
        Success() => null,
      };

  /// Map success value
  Result<U, E> map<U>(U Function(T) mapper) => switch (this) {
        Success(value: final v) => Success(mapper(v)),
        Failure(error: final e) => Failure(e),
      };

  /// Map error value
  Result<T, U> mapError<U>(U Function(E) mapper) => switch (this) {
        Success(value: final v) => Success(v),
        Failure(error: final e) => Failure(mapper(e)),
      };

  /// Fold to a single value
  R fold<R>(R Function(E) onFailure, R Function(T) onSuccess) => switch (this) {
        Success(value: final v) => onSuccess(v),
        Failure(error: final e) => onFailure(e),
      };
}

