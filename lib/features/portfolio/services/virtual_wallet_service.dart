import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/virtual_wallet.dart';
import '../../../core/config/demo_flags.dart';
import '../../../core/utils/retry_handler.dart';

/// Virtual Wallet Service
/// Manages virtual capital for Investopedia-style simulator
/// Uses local storage as fallback when Firestore is unavailable
class VirtualWalletService {
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;
  SharedPreferences? _prefs;
  static const String _localWalletKey = 'virtual_wallet_cache';

  FirebaseFirestore get _firebaseFirestore {
    if (kOfflineDemoMvp) {
      throw StateError('Firestore not used for virtual wallet in offline demo');
    }
    _firestore ??= FirebaseFirestore.instance;
    return _firestore!;
  }

  FirebaseAuth get _firebaseAuth {
    if (kOfflineDemoMvp) {
      throw StateError('Firebase Auth not used for virtual wallet in offline demo');
    }
    _auth ??= FirebaseAuth.instance;
    return _auth!;
  }

  static const String _webDemoUserId = 'web-demo';

  String get _userId => kOfflineDemoMvp ? _webDemoUserId : (_firebaseAuth.currentUser?.uid ?? '');

  Future<SharedPreferences> get _preferences async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  CollectionReference get _walletsCollection {
    if (_userId.isEmpty) {
      throw Exception('User must be authenticated to access virtual wallet');
    }
    return _firebaseFirestore.collection('virtual_wallets');
  }

  DocumentReference get _userWalletDoc {
    return _walletsCollection.doc(_userId);
  }

  /// Get cached wallet from local storage
  Future<VirtualWallet?> _getCachedWallet() async {
    try {
      final prefs = await _preferences;
      final cachedJson = prefs.getString('$_localWalletKey$_userId');
      if (cachedJson != null) {
        final cached = jsonDecode(cachedJson) as Map<String, dynamic>;
        return VirtualWallet.fromMap(cached);
      }
    } catch (e) {
      debugPrint('Error reading cached wallet: $e');
    }
    return null;
  }

  /// Cache wallet to local storage
  Future<void> _cacheWallet(VirtualWallet wallet) async {
    try {
      final prefs = await _preferences;
      await prefs.setString('$_localWalletKey$_userId', jsonEncode(wallet.toMap()));
    } catch (e) {
      debugPrint('Error caching wallet: $e');
    }
  }

  /// Check if wallet exists without creating it
  Future<bool> hasWallet() async {
    if (!kOfflineDemoMvp && _userId.isEmpty) return false;

    if (kOfflineDemoMvp) {
      return await _getCachedWallet() != null;
    }

    try {
      // Check Firestore first
      final doc = await _userWalletDoc.get().timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw Exception('Timeout'),
      );
      
      if (doc.exists) return true;
      
      // Check local cache
      final cached = await _getCachedWallet();
      return cached != null;
    } catch (e) {
      // Check local cache as fallback
      final cached = await _getCachedWallet();
      return cached != null;
    }
  }

  /// Get wallet without creating (returns null if doesn't exist)
  Future<VirtualWallet?> getWallet() async {
    if (!kOfflineDemoMvp && _userId.isEmpty) return null;

    if (kOfflineDemoMvp) {
      return _getCachedWallet();
    }

    try {
      // Try Firestore first
      final doc = await _userWalletDoc.get().timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw Exception('Timeout'),
      );
      
      if (doc.exists) {
        final wallet = VirtualWallet.fromMap(doc.data() as Map<String, dynamic>);
        await _cacheWallet(wallet);
        return wallet;
      }
      
      // Check local cache
      final cached = await _getCachedWallet();
      return cached;
    } catch (e) {
      // Fallback to local cache
      return await _getCachedWallet();
    }
  }

  /// Get or create virtual wallet for current user
  /// Uses local storage as fallback when Firestore is unavailable
  /// NOTE: Only use this when you explicitly want to create a wallet (e.g., during onboarding)
  Future<VirtualWallet> getOrCreateWallet({double startingCapital = 100000}) async {
    if (kOfflineDemoMvp) {
      final cached = await _getCachedWallet();
      if (cached != null) return cached;
      final wallet =
          VirtualWallet.initial(_webDemoUserId, startingCapital: startingCapital);
      await _cacheWallet(wallet);
      return wallet;
    }

    if (_userId.isEmpty) {
      throw Exception('User must be authenticated to access virtual wallet');
    }

    // Try Firestore first
    try {
      final doc = await _userWalletDoc.get().timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          throw Exception('Firestore timeout');
        },
      );
      
      if (doc.exists) {
        final wallet = VirtualWallet.fromMap(doc.data() as Map<String, dynamic>);
        // Cache for offline use
        await _cacheWallet(wallet);
        return wallet;
      } else {
        // Create new wallet in Firestore
        final wallet = VirtualWallet.initial(_userId, startingCapital: startingCapital);
        try {
          await _userWalletDoc.set(wallet.toFirestoreMap()).timeout(
            const Duration(seconds: 5),
            onTimeout: () {
              throw Exception('Firestore timeout');
            },
          );
          // Cache for offline use
          await _cacheWallet(wallet);
          return wallet;
        } catch (firestoreError) {
          // Firestore failed, but create wallet locally and continue
          debugPrint('⚠️ Firestore unavailable, using local wallet: $firestoreError');
          await _cacheWallet(wallet);
          return wallet;
        }
      }
    } catch (e) {
      debugPrint('⚠️ Firestore error, falling back to local storage: $e');
      
      // Fallback to local storage
      final cached = await _getCachedWallet();
      if (cached != null) {
        debugPrint('✅ Using cached wallet from local storage');
        return cached;
      }
      
      // Create new wallet locally if no cache exists
      debugPrint('📦 Creating new wallet locally (Firestore unavailable)');
      final wallet = VirtualWallet.initial(_userId, startingCapital: startingCapital);
      await _cacheWallet(wallet);
      
      // Try to sync to Firestore in background (non-blocking)
      _syncToFirestore(wallet).catchError((e) {
        debugPrint('⚠️ Background Firestore sync failed: $e');
      });
      
      return wallet;
    }
  }

  /// Sync wallet to Firestore in background (non-blocking)
  /// Uses retry logic with exponential backoff
  Future<void> _syncToFirestore(VirtualWallet wallet) async {
    if (kOfflineDemoMvp) return;
    try {
      await RetryHandler.retryWithTimeout(
        operation: () => _userWalletDoc.set(wallet.toFirestoreMap()),
        timeout: const Duration(seconds: 5), // Reduced from 10s
        maxRetries: 2,
        operationName: 'Wallet sync',
      );
      debugPrint('✅ Wallet synced to Firestore');
    } catch (e) {
      // Silently fail - will retry on next operation
      debugPrint('⚠️ Firestore sync failed (will retry later): $e');
    }
  }

  /// Get wallet stream (real-time updates)
  Stream<VirtualWallet?> watchWallet() {
    if (kOfflineDemoMvp) {
      return Stream.fromFuture(getWallet());
    }
    return _userWalletDoc.snapshots().map((doc) {
      if (!doc.exists) return null;
      return VirtualWallet.fromMap(doc.data() as Map<String, dynamic>);
    });
  }

  /// Update available cash
  Future<void> updateAvailableCash(double newAmount) async {
    try {
      final wallet = await getOrCreateWallet();
      final updated = wallet.copyWith(
        availableCash: newAmount,
        totalValue: newAmount + wallet.investedAmount,
        lastUpdated: DateTime.now(),
      );
      
      // Update local cache first
      await _cacheWallet(updated);
      
      if (kOfflineDemoMvp) return;

      // Try to sync to Firestore (non-blocking)
      try {
        await _userWalletDoc.update(updated.toFirestoreMap()).timeout(
          const Duration(seconds: 5),
        );
      } catch (firestoreError) {
        debugPrint('⚠️ Firestore update failed, using local cache: $firestoreError');
        // Continue with local cache - will sync later
      }
    } catch (e) {
      debugPrint('Error updating cash: $e');
      // Don't rethrow - allow app to continue with cached data
    }
  }

  /// Update invested amount (when positions change)
  Future<void> updateInvestedAmount(double newAmount) async {
    try {
      final wallet = await getOrCreateWallet();
      final updated = wallet.copyWith(
        investedAmount: newAmount,
        totalValue: wallet.availableCash + newAmount,
        lastUpdated: DateTime.now(),
      );
      
      // Update local cache first
      await _cacheWallet(updated);

      if (kOfflineDemoMvp) return;
      
      // Try to sync to Firestore (non-blocking)
      try {
        await _userWalletDoc.update(updated.toFirestoreMap()).timeout(
          const Duration(seconds: 5),
        );
      } catch (firestoreError) {
        debugPrint('⚠️ Firestore update failed, using local cache: $firestoreError');
        // Continue with local cache - will sync later
      }
    } catch (e) {
      debugPrint('Error updating invested amount: $e');
      // Don't rethrow - allow app to continue
    }
  }

  /// Add cash to wallet (deposit)
  Future<void> addCash(double amount) async {
    try {
      final wallet = await getOrCreateWallet();
      final newCash = wallet.availableCash + amount;
      await updateAvailableCash(newCash);
    } catch (e) {
      debugPrint('Error adding cash: $e');
      // Don't rethrow - allow app to continue
    }
  }

  /// Withdraw cash from wallet
  Future<void> withdrawCash(double amount) async {
    try {
      final wallet = await getOrCreateWallet();
      if (wallet.availableCash < amount) {
        throw Exception('Insufficient cash balance');
      }
      final newCash = wallet.availableCash - amount;
      await updateAvailableCash(newCash);
    } catch (e) {
      debugPrint('Error withdrawing cash: $e');
      rethrow; // Re-throw insufficient balance errors
    }
  }

  /// Reset wallet to initial state
  Future<void> resetWallet({double startingCapital = 100000}) async {
    try {
      final wallet = VirtualWallet.initial(_userId, startingCapital: startingCapital);
      
      // Update local cache first
      await _cacheWallet(wallet);

      if (kOfflineDemoMvp) return;
      
      // Try to sync to Firestore (non-blocking)
      try {
        await _userWalletDoc.set(wallet.toFirestoreMap()).timeout(
          const Duration(seconds: 5),
        );
      } catch (firestoreError) {
        debugPrint('⚠️ Firestore reset failed, using local cache: $firestoreError');
        // Continue with local cache
      }
    } catch (e) {
      debugPrint('Error resetting wallet: $e');
      // Don't rethrow - wallet is reset locally
    }
  }
}

