/// Generic Loading State Wrapper
/// Provides type-safe state management for async operations
sealed class LoadState<T> {
  const LoadState();
}

/// Initial/Loading State
class LoadingState<T> extends LoadState<T> {
  const LoadingState();
}

/// Success State with data
class SuccessState<T> extends LoadState<T> {
  final T data;
  const SuccessState(this.data);
}

/// Error State with error message
class ErrorState<T> extends LoadState<T> {
  final String message;
  final Object? error;
  const ErrorState(this.message, {this.error});
}

/// Empty State (no data available)
class EmptyState<T> extends LoadState<T> {
  const EmptyState();
}

