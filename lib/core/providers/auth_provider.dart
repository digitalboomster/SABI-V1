import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../config/app_config.dart';
import '../config/demo_flags.dart';
import '../services/auth_service.dart';
import '../errors/app_exceptions.dart';

/// Auth Provider - Global Authentication State Management
class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  User? _user;
  bool _isLoading = false;
  String? _errorMessage;
  /// Web shareable demo: signed in locally without Firebase.
  bool _webGuestDemo = false;
  /// Native test / TestFlight: skip Firebase email sign-in when [kAuthBypassForTesting].
  bool _authBypassSession = false;
  String? _bypassEmail;

  AuthProvider() {
    try {
      // Listen to auth state changes
      _authService.authStateChanges.listen((user) {
        _user = user;
        if (user != null) {
          _authBypassSession = false;
          _bypassEmail = null;
        }
        notifyListeners();
      });
      
      // Initialize with current user - but only if Firebase is ready
      // Wait a bit to ensure Firebase is initialized
      Future.delayed(const Duration(milliseconds: 100), () {
        try {
          _user = _authService.currentUser;
          // Only notify if user is actually null (not authenticated)
          // This prevents false positives
          if (_user == null) {
            notifyListeners();
          }
        } catch (e) {
          // Firebase not ready - user is not authenticated
          _user = null;
          if (kDebugMode) {
            debugPrint('⚠️ AuthProvider: Firebase not ready, user not authenticated');
          }
        }
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ AuthProvider initialization error: $e');
      }
      // Firebase may not be initialized yet - ensure user is null
      _user = null;
    }
  }

  /// Current user
  User? get user => _user;

  /// Current user ID
  String? get userId {
    if (_webGuestDemo) return 'web-demo';
    if (_authBypassSession) return AppConfig.authBypassFirestoreUid;
    return _user?.uid;
  }

  /// Email for UI when using auth bypass (Firebase [user] is null).
  String? get accountEmail =>
      _authBypassSession ? _bypassEmail : _user?.email;

  /// Check if user is authenticated
  /// Returns true only if user exists AND has a valid UID
  bool get isAuthenticated {
    if (_webGuestDemo || _authBypassSession) return true;
    return _user != null && _user!.uid.isNotEmpty;
  }

  /// Web / Appetize demo: treat as signed in for mock data + navigation (no Firebase).
  void signInAsWebGuestDemo() {
    if (!kOfflineDemoMvp) return;
    _webGuestDemo = true;
    _user = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// Loading state
  bool get isLoading => _isLoading;

  /// Error message
  String? get errorMessage => _errorMessage;

  bool _credentialsOkForBypass(String email, String password) {
    final e = email.trim();
    if (e.isEmpty || !e.contains('@')) return false;
    final parts = e.split('@');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
      return false;
    }
    return password.length >= 6;
  }

  /// Sign in with email and password
  Future<bool> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      if (kAuthBypassForTesting) {
        if (!_credentialsOkForBypass(email, password)) {
          _setError(
            'Use any email like test@test.com and a password of at least 6 characters.',
          );
          _setLoading(false);
          return false;
        }
        _authBypassSession = true;
        _bypassEmail = email.trim();
        _user = null;
        _setLoading(false);
        notifyListeners();
        return true;
      }

      await _authService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _authBypassSession = false;
      _bypassEmail = null;
      _user = _authService.currentUser;
      _setLoading(false);
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _setError(e.message);
      _setLoading(false);
      notifyListeners();
      if (kDebugMode) {
        debugPrint('Sign in error (AppException): ${e.message}');
      }
      return false;
    } catch (e, stackTrace) {
      _setError('An unexpected error occurred: ${e.toString()}');
      _setLoading(false);
      notifyListeners();
      if (kDebugMode) {
        debugPrint('Sign in error: $e');
        debugPrint('Stack trace: $stackTrace');
      }
      return false;
    }
  }

  /// Sign up with email and password
  Future<bool> signUpWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      if (kAuthBypassForTesting) {
        if (!_credentialsOkForBypass(email, password)) {
          _setError(
            'Use any email like test@test.com and a password of at least 6 characters.',
          );
          _setLoading(false);
          return false;
        }
        _authBypassSession = true;
        _bypassEmail = email.trim();
        _user = null;
        _setLoading(false);
        notifyListeners();
        return true;
      }

      await _authService.signUpWithEmailAndPassword(
        email: email,
        password: password,
      );
      _authBypassSession = false;
      _bypassEmail = null;
      _user = _authService.currentUser;
      _setLoading(false);
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _setError(e.message);
      _setLoading(false);
      notifyListeners();
      if (kDebugMode) {
        debugPrint('Sign up error (AppException): ${e.message}');
      }
      return false;
    } catch (e, stackTrace) {
      _setError('An unexpected error occurred: ${e.toString()}');
      _setLoading(false);
      notifyListeners();
      if (kDebugMode) {
        debugPrint('Sign up error: $e');
        debugPrint('Stack trace: $stackTrace');
      }
      return false;
    }
  }

  /// Sign in with Google
  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    _clearError();

    try {
      await _authService.signInWithGoogle();
      _user = _authService.currentUser;
      _setLoading(false);
      return true;
    } on AppException catch (e) {
      _setError(e.message);
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred: ${e.toString()}');
      _setLoading(false);
      if (kDebugMode) {
        debugPrint('Sign in error: $e');
      }
      return false;
    }
  }

  /// Sign out
  Future<bool> signOut() async {
    _setLoading(true);
    _clearError();

    try {
      _webGuestDemo = false;
      _authBypassSession = false;
      _bypassEmail = null;
      await _authService.signOut();
      _user = null;
      _setLoading(false);
      return true;
    } on AppException catch (e) {
      _setError(e.message);
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred: ${e.toString()}');
      _setLoading(false);
      if (kDebugMode) {
        debugPrint('Sign in error: $e');
      }
      return false;
    }
  }

  /// Send password reset email
  Future<bool> sendPasswordResetEmail(String email) async {
    _setLoading(true);
    _clearError();

    try {
      await _authService.sendPasswordResetEmail(email);
      _setLoading(false);
      return true;
    } on AppException catch (e) {
      _setError(e.message);
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred: ${e.toString()}');
      _setLoading(false);
      if (kDebugMode) {
        debugPrint('Sign in error: $e');
      }
      return false;
    }
  }

  /// Update display name
  Future<bool> updateDisplayName(String displayName) async {
    _setLoading(true);
    _clearError();

    try {
      await _authService.updateDisplayName(displayName);
      _user = _authService.currentUser;
      _setLoading(false);
      return true;
    } on AppException catch (e) {
      _setError(e.message);
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred: ${e.toString()}');
      _setLoading(false);
      if (kDebugMode) {
        debugPrint('Sign in error: $e');
      }
      return false;
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}

