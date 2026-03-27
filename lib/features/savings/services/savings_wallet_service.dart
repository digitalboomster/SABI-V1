import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../../core/config/demo_flags.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/interfaces/savings_repository.dart';
import '../../portfolio/services/virtual_wallet_service.dart';
import '../models/savings_product.dart';

/// Extended Wallet Service for Savings Products
/// Extends existing VirtualWalletService to support multiple savings products
class SavingsWalletService {
  final VirtualWalletService _baseWallet;
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;

  SavingsWalletService(this._baseWallet);

  ISavingsRepository get _webRepo => ServiceLocator().savingsRepository;

  FirebaseFirestore get _firebaseFirestore {
    if (kOfflineDemoMvp) {
      throw StateError('Firestore not used for savings wallet in offline demo');
    }
    _firestore ??= FirebaseFirestore.instance;
    return _firestore!;
  }

  FirebaseAuth get _firebaseAuth {
    if (kOfflineDemoMvp) {
      throw StateError('Firebase Auth not used for savings wallet in offline demo');
    }
    _auth ??= FirebaseAuth.instance;
    return _auth!;
  }

  String get _userId =>
      kOfflineDemoMvp ? 'web-demo' : (_firebaseAuth.currentUser?.uid ?? '');

  CollectionReference get _savingsProductsCollection {
    if (_userId.isEmpty) {
      throw Exception('User must be authenticated');
    }
    return _firebaseFirestore
        .collection('users')
        .doc(_userId)
        .collection('savings_products');
  }

  CollectionReference get _savingsTransactionsCollection {
    if (_userId.isEmpty) {
      throw Exception('User must be authenticated');
    }
    return _firebaseFirestore
        .collection('users')
        .doc(_userId)
        .collection('savings_transactions');
  }

  /// Get all savings products for user
  Future<List<SavingsProduct>> getAllProducts() async {
    if (kOfflineDemoMvp) {
      return _webRepo.getAllProducts();
    }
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

  /// Get product by ID
  Future<SavingsProduct?> getProduct(String productId) async {
    if (kOfflineDemoMvp) {
      return _webRepo.getProduct(productId);
    }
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

  /// Get products by type
  Future<List<SavingsProduct>> getProductsByType(SavingsProductType type) async {
    if (kOfflineDemoMvp) {
      return _webRepo.getProductsByType(type);
    }
    final allProducts = await getAllProducts();
    return allProducts.where((p) => p.type == type).toList();
  }

  /// Create new savings product
  Future<SavingsProduct> createProduct(SavingsProduct product) async {
    if (kOfflineDemoMvp) {
      return _webRepo.createProduct(product);
    }
    try {
      await _savingsProductsCollection.doc(product.id).set(product.toFirestoreMap());
      return product;
    } catch (e) {
      debugPrint('Error creating product: $e');
      rethrow;
    }
  }

  /// Update product balance
  Future<void> updateProductBalance(String productId, double newBalance) async {
    try {
      await _savingsProductsCollection.doc(productId).update({
        'balance': newBalance,
        'lastUpdated': Timestamp.now(),
      });
    } catch (e) {
      debugPrint('Error updating product balance: $e');
      rethrow;
    }
  }

  /// Deposit to product
  Future<void> depositToProduct(String productId, double amount, {String? intent, String? emotionalTag}) async {
    if (kOfflineDemoMvp) {
      await _webRepo.depositToProduct(
        productId,
        amount,
        intent: intent,
        emotionalTag: emotionalTag,
      );
      return;
    }
    try {
      final product = await getProduct(productId);
      if (product == null) throw Exception('Product not found');

      final newBalance = product.balance + amount;
      await updateProductBalance(productId, newBalance);

      // Record transaction
      await _recordTransaction(
        productId: productId,
        type: 'deposit',
        amount: amount,
        currency: _getCurrencyForProduct(product.type),
        intent: intent,
        emotionalTag: emotionalTag,
      );

      // Update base wallet if FlexiSave
      if (product.type == SavingsProductType.flexisave) {
        await _baseWallet.addCash(amount);
      }
    } catch (e) {
      debugPrint('Error depositing to product: $e');
      rethrow;
    }
  }

  /// Withdraw from product
  Future<void> withdrawFromProduct(String productId, double amount, {String? intent}) async {
    if (kOfflineDemoMvp) {
      await _webRepo.withdrawFromProduct(productId, amount, intent: intent);
      return;
    }
    try {
      final product = await getProduct(productId);
      if (product == null) throw Exception('Product not found');

      if (product.balance < amount) {
        throw Exception('Insufficient balance');
      }

      // Check if vault is locked
      if (product is VaultProduct && product.status == SavingsProductStatus.locked) {
        // Apply early break penalty
        final penalty = amount * product.earlyBreakPenalty;
        amount = amount - penalty;
      }

      final newBalance = product.balance - amount;
      await updateProductBalance(productId, newBalance);

      // Record transaction
      await _recordTransaction(
        productId: productId,
        type: 'withdraw',
        amount: amount,
        currency: _getCurrencyForProduct(product.type),
        intent: intent,
      );

      // Update base wallet if FlexiSave
      if (product.type == SavingsProductType.flexisave) {
        await _baseWallet.withdrawCash(amount);
      }
    } catch (e) {
      debugPrint('Error withdrawing from product: $e');
      rethrow;
    }
  }

  /// Transfer between products
  Future<void> transferBetweenProducts(String fromProductId, String toProductId, double amount) async {
    try {
      await withdrawFromProduct(fromProductId, amount, intent: 'Transfer to ${_getProductName(toProductId)}');
      await depositToProduct(toProductId, amount, intent: 'Transfer from ${_getProductName(fromProductId)}');
    } catch (e) {
      debugPrint('Error transferring between products: $e');
      rethrow;
    }
  }

  /// Get total savings across all products
  Future<double> getTotalSavings() async {
    final products = await getAllProducts();
    double total = 0.0;
    for (final product in products) {
      total += product.balance;
    }
    return total;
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

  /// Get transactions for product
  Future<List<Map<String, dynamic>>> getProductTransactions(String productId, {int limit = 50}) async {
    if (kOfflineDemoMvp) {
      return _webRepo.getProductTransactions(productId, limit: limit);
    }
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

  Future<String> _getProductName(String productId) async {
    final product = await getProduct(productId);
    return product?.getSummary().productName ?? 'Product';
  }

  /// Stream of all products (real-time updates)
  Stream<List<SavingsProduct>> watchProducts() {
    if (kOfflineDemoMvp) {
      return _webRepo.watchProducts();
    }
    return _savingsProductsCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) throw Exception('Document data is null');
        return SavingsProduct.fromFirestore(data, doc.id);
      }).toList();
    });
  }
}

