import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../config/demo_flags.dart';
import '../errors/app_exceptions.dart';
import '../utils/retry_handler.dart';

/// User Profile Service
/// Manages user profile data in Firestore
class UserProfileService {
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;

  FirebaseFirestore get _firebaseFirestore {
    try {
      _firestore ??= FirebaseFirestore.instance;
      return _firestore!;
    } catch (e) {
      throw AppError('Firebase is not initialized. Please restart the app.');
    }
  }

  FirebaseAuth get _firebaseAuth {
    try {
      _auth ??= FirebaseAuth.instance;
      return _auth!;
    } catch (e) {
      throw AppError('Firebase is not initialized. Please restart the app.');
    }
  }

  String get _userId => _firebaseAuth.currentUser?.uid ?? '';

  CollectionReference get _usersCollection => _firebaseFirestore.collection('users');

  DocumentReference get _userDoc {
    if (_userId.isEmpty) {
      throw AppError('User must be authenticated to access profile');
    }
    return _usersCollection.doc(_userId);
  }

  /// Create or update user profile
  /// Uses retry logic with exponential backoff for transient failures
  Future<void> createOrUpdateProfile({
    required String email,
    String? displayName,
    String? firstName,
    String? lastName,
    Map<String, dynamic>? additionalData,
    bool isBackground = false, // If true, failures are non-blocking
  }) async {
    if (kOfflineDemoMvp) return;
    if (kAuthBypassForTesting && _firebaseAuth.currentUser == null) return;
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw AppError('User must be authenticated');
    }

    final profileData = <String, dynamic>{
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
      'lastUpdated': FieldValue.serverTimestamp(),
      'lastLoginAt': FieldValue.serverTimestamp(),
    };

    if (displayName != null) {
      profileData['displayName'] = displayName;
    }

    if (firstName != null) {
      profileData['firstName'] = firstName;
    }

    if (lastName != null) {
      profileData['lastName'] = lastName;
    }

    if (additionalData != null) {
      profileData.addAll(additionalData);
    }

    // Set preferences defaults if not exists
    profileData['preferences'] = {
      'notifications': true,
      'emailNotifications': true,
      'darkMode': false,
    };

    if (isBackground) {
      // Non-blocking: Try to save but don't wait
      _userDoc.set(profileData, SetOptions(merge: true))
        .timeout(const Duration(seconds: 3))
        .catchError((e) {
          debugPrint('Profile save failed (background): $e');
        });
      return;
    }

    // Blocking: Use retry logic
    try {
      await RetryHandler.retryWithTimeout(
        operation: () => _userDoc.set(profileData, SetOptions(merge: true)),
        timeout: const Duration(seconds: 3),
        maxRetries: 2,
        operationName: 'Profile save',
      );
    } catch (e) {
      if (RetryHandler.isTransientError(e)) {
        // For transient errors, allow app to continue
        debugPrint('⚠️ Profile save failed (transient). Will retry later: $e');
      } else {
        throw AppError(
          'Failed to create/update profile: ${e.toString()}',
          originalError: e,
        );
      }
    }
  }

  /// Update last login timestamp
  Future<void> updateLastLogin() async {
    if (kOfflineDemoMvp) return;
    if (kAuthBypassForTesting && _firebaseAuth.currentUser == null) return;
    try {
      await _userDoc.update({
        'lastLoginAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Silently fail - not critical
      if (kDebugMode) {
        debugPrint('Failed to update last login: $e');
      }
    }
  }

  /// Get user profile
  Future<Map<String, dynamic>?> getProfile() async {
    if (kOfflineDemoMvp) return null;
    if (kAuthBypassForTesting && _firebaseAuth.currentUser == null) return null;
    try {
      final doc = await _userDoc.get();
      if (!doc.exists) return null;
      return doc.data() as Map<String, dynamic>?;
    } catch (e) {
      throw AppError(
        'Failed to get profile: ${e.toString()}',
        originalError: e,
      );
    }
  }

  /// Update user preferences
  Future<void> updatePreferences({
    bool? notifications,
    bool? emailNotifications,
    bool? darkMode,
  }) async {
    if (kOfflineDemoMvp) return;
    if (kAuthBypassForTesting && _firebaseAuth.currentUser == null) return;
    try {
      final updates = <String, dynamic>{};
      if (notifications != null) updates['preferences.notifications'] = notifications;
      if (emailNotifications != null) {
        updates['preferences.emailNotifications'] = emailNotifications;
      }
      if (darkMode != null) updates['preferences.darkMode'] = darkMode;

      if (updates.isNotEmpty) {
        updates['lastUpdated'] = FieldValue.serverTimestamp();
        await _userDoc.update(updates);
      }
    } catch (e) {
      throw AppError(
        'Failed to update preferences: ${e.toString()}',
        originalError: e,
      );
    }
  }

  /// Stream of user profile updates
  Stream<Map<String, dynamic>?> watchProfile() {
    if (kOfflineDemoMvp) {
      return Stream.value(null);
    }
    if (kAuthBypassForTesting && _firebaseAuth.currentUser == null) {
      return Stream.value(null);
    }
    return _userDoc.snapshots().map((doc) {
      if (!doc.exists) return null;
      return doc.data() as Map<String, dynamic>?;
    });
  }
}

