import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
// import 'package:google_sign_in/google_sign_in.dart';  // Temporarily disabled
import '../config/demo_flags.dart';
import '../errors/app_exceptions.dart';

/// Authentication Service
/// Handles Firebase Auth operations
class AuthService {
  FirebaseAuth? _auth;
  
  FirebaseAuth get _firebaseAuth {
    if (kOfflineDemoMvp) {
      throw AppError('Sign-in is disabled in this offline demo build.');
    }
    try {
      _auth ??= FirebaseAuth.instance;
      return _auth!;
    } catch (e) {
      throw AppError('Firebase is not initialized. Please restart the app.');
    }
  }
  // final GoogleSignIn _googleSignIn = GoogleSignIn();  // Temporarily disabled

  /// Get current user
  User? get currentUser => kOfflineDemoMvp ? null : _firebaseAuth.currentUser;

  /// Get current user ID
  String? get userId => kOfflineDemoMvp ? null : _firebaseAuth.currentUser?.uid;

  /// Check if user is authenticated
  bool get isAuthenticated =>
      kOfflineDemoMvp ? false : _firebaseAuth.currentUser != null;

  /// Auth state stream
  Stream<User?> get authStateChanges =>
      kOfflineDemoMvp ? Stream<User?>.empty() : _firebaseAuth.authStateChanges();

  /// Sign in with email and password
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      // Check if Firebase is initialized
      if (_auth == null) {
        try {
          _auth = FirebaseAuth.instance;
        } catch (e) {
          throw AppError('Firebase is not initialized. Please restart the app.');
        }
      }
      
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw AppError('Sign in failed: ${e.toString()}', originalError: e);
    }
  }

  /// Sign up with email and password
  Future<UserCredential> signUpWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      // Check if Firebase is initialized
      if (_auth == null) {
        try {
          _auth = FirebaseAuth.instance;
        } catch (e) {
          throw AppError('Firebase is not initialized. Please restart the app.');
        }
      }
      
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw AppError('Sign up failed: ${e.toString()}', originalError: e);
    }
  }

  /// Sign in with Google
  /// Temporarily disabled due to dependency conflict
  Future<UserCredential> signInWithGoogle() async {
    throw AppError('Google Sign-In is temporarily disabled. Please use email/password sign-in.');
    // try {
    //   final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    //   if (googleUser == null) {
    //     throw AppError('Google sign in was cancelled');
    //   }

    //   final GoogleSignInAuthentication googleAuth =
    //       await googleUser.authentication;

    //   final credential = GoogleAuthProvider.credential(
    //     accessToken: googleAuth.accessToken,
    //     idToken: googleAuth.idToken,
    //   );

    //   return await _auth.signInWithCredential(credential);
    // } on FirebaseAuthException catch (e) {
    //   throw _handleAuthException(e);
    // } catch (e) {
    //   throw AppError('Google sign in failed: ${e.toString()}', originalError: e);
    // }
  }

  /// Sign out
  Future<void> signOut() async {
    if (kOfflineDemoMvp) {
      return;
    }
    try {
      await _firebaseAuth.signOut();
      // await _googleSignIn.signOut();  // Temporarily disabled
    } catch (e) {
      throw AppError('Sign out failed: ${e.toString()}', originalError: e);
    }
  }

  /// Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw AppError(
        'Failed to send password reset email: ${e.toString()}',
        originalError: e,
      );
    }
  }

  /// Update user display name
  Future<void> updateDisplayName(String displayName) async {
    try {
      await _firebaseAuth.currentUser?.updateDisplayName(displayName);
      await _firebaseAuth.currentUser?.reload();
    } catch (e) {
      throw AppError(
        'Failed to update display name: ${e.toString()}',
        originalError: e,
      );
    }
  }

  /// Delete user account
  Future<void> deleteAccount() async {
    try {
      await _firebaseAuth.currentUser?.delete();
    } catch (e) {
      throw AppError(
        'Failed to delete account: ${e.toString()}',
        originalError: e,
      );
    }
  }

  /// Handle Firebase Auth exceptions
  AppException _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return AuthException('No account found with this email');
      case 'wrong-password':
        return AuthException('Incorrect password');
      case 'email-already-in-use':
        return AuthException('An account already exists with this email');
      case 'weak-password':
        return AuthException('Password is too weak');
      case 'invalid-email':
        return AuthException('Invalid email address');
      case 'user-disabled':
        return AuthException('This account has been disabled');
      case 'too-many-requests':
        return AuthException('Too many requests. Please try again later');
      case 'operation-not-allowed':
        return AuthException('This operation is not allowed');
      case 'network-request-failed':
        return AuthException('Network error. Please check your connection');
      default:
        return AuthException(e.message ?? 'Authentication failed');
    }
  }
}

