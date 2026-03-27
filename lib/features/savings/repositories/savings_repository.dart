import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../../core/interfaces/savings_repository.dart';
import '../models/savings_product.dart';
import '../../portfolio/services/virtual_wallet_service.dart';

/// Savings Repository Implementation
/// Handles all data access for savings products using Firestore
class SavingsRepository implements ISavingsRepository {
  final VirtualWalletService _walletService;
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;

  SavingsRepository({VirtualWalletService? walletService})
      : _walletService = walletService ?? VirtualWalletService();

  FirebaseFirestore get _firebaseFirestore {
    _firestore ??= FirebaseFirestore.instance;
    return _firestore!;
  }

  FirebaseAuth get _firebaseAuth {
    _auth ??= FirebaseAuth.instance;
    return _auth!;
  }

  String get _userId {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw Exception('User must be authenticated');
    }
    return user.uid;
  }

  CollectionReference get _savingsProductsCollection {
    return _firebaseFirestore
        .collection('users')
        .doc(_userId)
        .collection('savings_products');
  }

  CollectionReference get _savingsTransactionsCollection {
    return _firebaseFirestore
        .collection('users')
        .doc(_userId)
        .collection('savings_transactions');
  }

  @override
  Future<List<SavingsProduct>> getAllProducts() async {
    try {
      final snapshot = await _savingsProductsCollection.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) throw Exception('Document data is null');
        return SavingsProduct.fromFirestore(data, doc.id);
      }).toList();
    } catch (e) {
      debugPrint('Error getting savings products: $e');
      return [];
    }
  }

  @override
  Future<SavingsProduct?> getProduct(String productId) async {
    try {
      final doc = await _savingsProductsCollection.doc(productId).get();
      if (!doc.exists) return null;
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) return null;
      return SavingsProduct.fromFirestore(data, doc.id);
    } catch (e) {
      debugPrint('Error getting product: $e');
      return null;
    }
  }

  @override
  Future<List<SavingsProduct>> getProductsByType(SavingsProductType type) async {
    final allProducts = await getAllProducts();
    return allProducts.where((p) => p.type == type).toList();
  }

  @override
  Future<SavingsProduct> createProduct(SavingsProduct product) async {
    try {
      await _savingsProductsCollection.doc(product.id).set(product.toFirestoreMap());
      return product;
    } catch (e) {
      debugPrint('Error creating product: $e');
      rethrow;
    }
  }

  @override
  Future<void> updateProduct(SavingsProduct product) async {
    try {
      await _savingsProductsCollection.doc(product.id).update({
        ...product.toFirestoreMap(),
        'lastUpdated': Timestamp.now(),
      });
    } catch (e) {
      debugPrint('Error updating product: $e');
      rethrow;
    }
  }

  @override
  Future<void> deleteProduct(String productId) async {
    try {
      await _savingsProductsCollection.doc(productId).delete();
    } catch (e) {
      debugPrint('Error deleting product: $e');
      rethrow;
    }
  }

  @override
  Future<double> getTotalSavings() async {
    final products = await getAllProducts();
    double total = 0.0;
    for (final product in products) {
      total += product.balance;
    }
    return total;
  }

  @override
  Future<void> depositToProduct(
    String productId,
    double amount, {
    String? intent,
    String? emotionalTag,
    String? category,
  }) async {
    try {
      final product = await getProduct(productId);
      if (product == null) throw Exception('Product not found');

      final newBalance = product.balance + amount;
      
      // Update product balance
      await _savingsProductsCollection.doc(productId).update({
        'balance': newBalance,
        'lastUpdated': Timestamp.now(),
      });

      // Record transaction
      await _recordTransaction(
        productId: productId,
        type: 'deposit',
        amount: amount,
        currency: _getCurrencyForProduct(product.type),
        intent: intent,
        emotionalTag: emotionalTag,
        category: category,
      );

      // Update base wallet if FlexiSave
      if (product.type == SavingsProductType.flexisave) {
        await _walletService.addCash(amount);
      }
    } catch (e) {
      debugPrint('Error depositing to product: $e');
      rethrow;
    }
  }

  @override
  Future<void> withdrawFromProduct(
    String productId,
    double amount, {
    String? intent,
  }) async {
    try {
      final product = await getProduct(productId);
      if (product == null) throw Exception('Product not found');

      if (product.balance < amount) {
        throw Exception('Insufficient balance');
      }

      double actualAmount = amount;
      
      // Check if vault is locked
      if (product is VaultProduct && product.status == SavingsProductStatus.locked) {
        // Apply early break penalty
        final penalty = amount * product.earlyBreakPenalty;
        actualAmount = amount - penalty;
      }

      final newBalance = product.balance - actualAmount;
      
      // Update product balance
      await _savingsProductsCollection.doc(productId).update({
        'balance': newBalance,
        'lastUpdated': Timestamp.now(),
      });

      // Record transaction
      await _recordTransaction(
        productId: productId,
        type: 'withdraw',
        amount: actualAmount,
        currency: _getCurrencyForProduct(product.type),
        intent: intent,
      );

      // Update base wallet if FlexiSave
      if (product.type == SavingsProductType.flexisave) {
        await _walletService.withdrawCash(actualAmount);
      }
    } catch (e) {
      debugPrint('Error withdrawing from product: $e');
      rethrow;
    }
  }

  @override
  Future<void> transferBetweenProducts(
    String fromProductId,
    String toProductId,
    double amount,
  ) async {
    try {
      await withdrawFromProduct(fromProductId, amount, intent: 'Transfer');
      await depositToProduct(toProductId, amount, intent: 'Transfer');
    } catch (e) {
      debugPrint('Error transferring between products: $e');
      rethrow;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getProductTransactions(
    String productId, {
    int limit = 50,
  }) async {
    try {
      final snapshot = await _savingsTransactionsCollection
          .where('productId', isEqualTo: productId)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) return <String, dynamic>{'id': doc.id};
        return <String, dynamic>{
          'id': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      debugPrint('Error getting transactions: $e');
      return [];
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getAllTransactions({int limit = 100}) async {
    try {
      final snapshot = await _savingsTransactionsCollection
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) return <String, dynamic>{'id': doc.id};
        return <String, dynamic>{
          'id': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      debugPrint('Error getting all transactions: $e');
      return [];
    }
  }

  @override
  Stream<List<SavingsProduct>> watchProducts() {
    return _savingsProductsCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) throw Exception('Document data is null');
        return SavingsProduct.fromFirestore(data, doc.id);
      }).toList();
    });
  }

  @override
  Stream<List<Map<String, dynamic>>> watchProductTransactions(String productId) {
    return _savingsTransactionsCollection
        .where('productId', isEqualTo: productId)
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) return <String, dynamic>{'id': doc.id};
        return <String, dynamic>{
          'id': doc.id,
          ...data,
        };
      }).toList();
    });
  }

  /// Record transaction
  Future<void> _recordTransaction({
    required String productId,
    required String type,
    required double amount,
    required String currency,
    String? intent,
    String? emotionalTag,
    String? category,
  }) async {
    try {
      await _savingsTransactionsCollection.add({
        'userId': _userId,
        'productId': productId,
        'type': type,
        'amount': amount,
        'currency': currency,
        'intent': intent,
        'emotionalTag': emotionalTag,
        'category': category,
        'timestamp': Timestamp.now(),
        'metadata': {},
      });
    } catch (e) {
      debugPrint('Error recording transaction: $e');
    }
  }

  String _getCurrencyForProduct(SavingsProductType type) {
    switch (type) {
      case SavingsProductType.savvydollar:
        return 'USD';
      case SavingsProductType.goldnest:
        return 'XAU';
      default:
        return 'NGN';
    }
  }
}

