/// Base Exception for App Errors
abstract class AppException implements Exception {
  final String message;
  final Object? originalError;

  const AppException(this.message, {this.originalError});

  @override
  String toString() => message;
}

/// Network-related exceptions
class NetworkException extends AppException {
  const NetworkException(super.message, {super.originalError});
}

/// Portfolio-related exceptions
class PortfolioException extends AppException {
  const PortfolioException(super.message, {super.originalError});
}

/// Insights-related exceptions
class InsightsException extends AppException {
  const InsightsException(super.message, {super.originalError});
}

/// Authentication exceptions
class AuthException extends AppException {
  const AuthException(super.message, {super.originalError});
}

/// Generic application exception
class AppError extends AppException {
  const AppError(super.message, {super.originalError});
}

