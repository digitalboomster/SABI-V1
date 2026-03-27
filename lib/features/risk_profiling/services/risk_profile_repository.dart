import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../../core/config/demo_flags.dart';
import '../../../core/errors/app_exceptions.dart';
import '../models/risk_question.dart';

/// Risk Profile Repository
/// Manages risk profile storage in Firestore
class RiskProfileRepository {
  /// Web demo: in-memory profile (no Firebase).
  static RiskProfile? _webDemoProfile;
  static final StreamController<RiskProfile?> _webDemoProfileCtrl =
      StreamController<RiskProfile?>.broadcast();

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

  CollectionReference get _riskProfilesCollection {
    if (_userId.isEmpty) {
      throw AppError('User must be authenticated to save risk profile');
    }
    return _firebaseFirestore.collection('users').doc(_userId).collection('riskProfiles');
  }

  /// Save risk profile to Firestore
  Future<String> saveRiskProfile(RiskProfile profile) async {
    if (kOfflineDemoMvp) {
      _webDemoProfile = profile;
      _webDemoProfileCtrl.add(profile);
      if (kDebugMode) {
        debugPrint('✅ Risk profile saved (offline demo memory)');
      }
      return 'web-demo';
    }
    try {
      final docRef = await _riskProfilesCollection.add(_riskProfileToMap(profile));
      
      // Also save as "current" profile for easy access
      await _riskProfilesCollection.doc('current').set(_riskProfileToMap(profile));
      
      // Note: OnboardingService automatically detects risk profile existence
      // No need to explicitly mark as complete - the service checks for profile existence
      if (kDebugMode) {
        debugPrint('✅ Risk profile saved - onboarding service will detect it automatically');
      }
      
      return docRef.id;
    } catch (e) {
      throw AppError(
        'Failed to save risk profile: ${e.toString()}',
        originalError: e,
      );
    }
  }

  /// Get current risk profile
  Future<RiskProfile?> getCurrentRiskProfile() async {
    if (kOfflineDemoMvp) {
      return _webDemoProfile;
    }
    try {
      final doc = await _riskProfilesCollection.doc('current').get();
      if (!doc.exists) return null;
      return _riskProfileFromDocument(doc);
    } catch (e) {
      throw AppError(
        'Failed to get risk profile: ${e.toString()}',
        originalError: e,
      );
    }
  }

  /// Stream of current risk profile updates
  Stream<RiskProfile?> watchCurrentRiskProfile() {
    if (kOfflineDemoMvp) {
      return Stream<RiskProfile?>.multi((controller) {
        controller.add(_webDemoProfile);
        final sub = _webDemoProfileCtrl.stream.listen(
          controller.add,
          onError: controller.addError,
          onDone: controller.close,
        );
        controller.onCancel = () => sub.cancel();
      });
    }
    return _riskProfilesCollection.doc('current').snapshots().map((doc) {
      if (!doc.exists) return null;
      return _riskProfileFromDocument(doc);
    });
  }

  /// Convert RiskProfile to Firestore map
  Map<String, dynamic> _riskProfileToMap(RiskProfile profile) {
    return {
      'userId': _userId,
      'overallRiskScore': profile.overallRiskScore,
      'riskCategory': profile.riskCategory, // Already a String
      'dimensionScores': profile.dimensionScores.map((key, value) => 
        MapEntry(key.toString().split('.').last, value)
      ),
      'detectedBiases': profile.detectedBiases,
      'personalizedRecommendation': profile.personalizedRecommendation,
      'createdAt': FieldValue.serverTimestamp(),
      'lastUpdated': FieldValue.serverTimestamp(),
    };
  }

  /// Convert Firestore document to RiskProfile
  RiskProfile _riskProfileFromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    // Convert dimensionScores from String keys back to RiskQuestionType enum keys
    final dimensionScoresMap = <RiskQuestionType, double>{};
    if (data['dimensionScores'] != null) {
      final scores = data['dimensionScores'] as Map;
      scores.forEach((key, value) {
        try {
          final questionType = RiskQuestionType.values.firstWhere(
            (e) => e.toString().split('.').last == key.toString(),
            orElse: () => RiskQuestionType.riskTolerance,
          );
          dimensionScoresMap[questionType] = (value as num).toDouble();
        } catch (e) {
          // Skip invalid keys
        }
      });
    }
    
    return RiskProfile(
      userId: data['userId'] as String?,
      overallRiskScore: (data['overallRiskScore'] ?? 0.0).toDouble(),
      riskCategory: data['riskCategory'] as String? ?? 'Moderate',
      dimensionScores: dimensionScoresMap,
      detectedBiases: List<String>.from(data['detectedBiases'] ?? []),
      personalizedRecommendation: data['personalizedRecommendation'] ?? '',
    );
  }
}

