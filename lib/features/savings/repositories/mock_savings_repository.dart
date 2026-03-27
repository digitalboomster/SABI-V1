import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/interfaces/savings_repository.dart';
import '../models/savings_product.dart';
import '../../portfolio/services/virtual_wallet_service.dart';

/// In-memory savings + transactions for web demo (parity with demo product mix).
class MockSavingsRepository implements ISavingsRepository {
  MockSavingsRepository({VirtualWalletService? walletService})
      : _walletService = walletService ?? VirtualWalletService() {
    _products.addAll(_buildDemoProducts());
  }

  final VirtualWalletService _walletService;
  final List<SavingsProduct> _products = [];
  final List<Map<String, dynamic>> _transactions = [];
  final StreamController<List<SavingsProduct>> _productCtrl =
      StreamController<List<SavingsProduct>>.broadcast();

  static const String _demoUserId = 'web-demo';

  List<SavingsProduct> _buildDemoProducts() {
    final now = DateTime.now();
    return [
      FlexiSaveProduct(
        id: 'flexisave-1',
        userId: _demoUserId,
        balance: 450000.0,
        createdAt: now.subtract(const Duration(days: 120)),
      ),
      GoalPotProduct(
        id: 'goalpot-1',
        userId: _demoUserId,
        balance: 2500000.0,
        goalName: 'House Down Payment',
        targetAmount: 5000000.0,
        targetDate: now.add(const Duration(days: 180)),
        createdAt: now.subtract(const Duration(days: 90)),
      ),
      GoalPotProduct(
        id: 'goalpot-2',
        userId: _demoUserId,
        balance: 800000.0,
        goalName: 'Emergency Fund',
        targetAmount: 1000000.0,
        targetDate: now.add(const Duration(days: 60)),
        createdAt: now.subtract(const Duration(days: 45)),
      ),
      VaultProduct(
        id: 'vault-1',
        userId: _demoUserId,
        balance: 1500000.0,
        lockDurationDays: 90,
        earlyBreakPenalty: 0.02,
        interestRate: 0.12,
        createdAt: now.subtract(const Duration(days: 60)),
        maturityDate: now.add(const Duration(days: 30)),
      ),
      SmartSaveProduct(
        id: 'smartsave-1',
        userId: _demoUserId,
        balance: 320000.0,
        createdAt: now.subtract(const Duration(days: 75)),
        metadata: const {'isActive': false, 'aggressiveness': 'medium'},
      ),
      SavvyDollarProduct(
        id: 'savvydollar-1',
        userId: _demoUserId,
        balance: 2500.0,
        createdAt: now.subtract(const Duration(days: 100)),
      ),
      GoldNestProduct(
        id: 'goldnest-1',
        userId: _demoUserId,
        balance: 15.5,
        createdAt: now.subtract(const Duration(days: 50)),
      ),
      AutoRoundProduct(
        id: 'autoround-1',
        userId: _demoUserId,
        balance: 125000.0,
        createdAt: now.subtract(const Duration(days: 30)),
      ),
      GroupGoalProduct(
        id: 'groupgoal-1',
        userId: _demoUserId,
        balance: 600000.0,
        createdAt: now.subtract(const Duration(days: 40)),
      ),
      ChallengeSaveProduct(
        id: 'challenge-1',
        userId: _demoUserId,
        balance: 45000.0,
        createdAt: now.subtract(const Duration(days: 20)),
      ),
      MudarabahProduct(
        id: 'mudarabah-1',
        userId: _demoUserId,
        balance: 1800000.0,
        createdAt: now.subtract(const Duration(days: 150)),
        metadata: const {
          'profitShareRatio': 0.7,
          'annualReturnRate': 0.12,
        },
      ),
    ];
  }

  void _emitProducts() {
    if (!_productCtrl.isClosed) {
      _productCtrl.add(List.unmodifiable(_products));
    }
  }

  int _indexOf(String id) => _products.indexWhere((p) => p.id == id);

  Future<void> _recordTransaction({
    required String productId,
    required String type,
    required double amount,
    required String currency,
    String? intent,
    String? emotionalTag,
    String? category,
  }) async {
    _transactions.insert(0, {
      'id': 'tx-${_transactions.length}',
      'userId': _demoUserId,
      'productId': productId,
      'type': type,
      'amount': amount,
      'currency': currency,
      'intent': intent,
      'emotionalTag': emotionalTag,
      'category': category,
      'timestamp': Timestamp.now(),
      'metadata': <String, dynamic>{},
    });
  }

  String _currencyFor(SavingsProductType type) {
    switch (type) {
      case SavingsProductType.savvydollar:
        return 'USD';
      case SavingsProductType.goldnest:
        return 'XAU';
      default:
        return 'NGN';
    }
  }

  @override
  Future<List<SavingsProduct>> getAllProducts() async =>
      List.unmodifiable(_products);

  @override
  Future<SavingsProduct?> getProduct(String productId) async {
    final i = _indexOf(productId);
    return i < 0 ? null : _products[i];
  }

  @override
  Future<List<SavingsProduct>> getProductsByType(SavingsProductType type) async {
    return _products.where((p) => p.type == type).toList();
  }

  @override
  Future<SavingsProduct> createProduct(SavingsProduct product) async {
    _products.add(product);
    _emitProducts();
    return product;
  }

  @override
  Future<void> updateProduct(SavingsProduct product) async {
    final i = _indexOf(product.id);
    if (i >= 0) {
      _products[i] = product;
      _emitProducts();
    }
  }

  @override
  Future<void> deleteProduct(String productId) async {
    _products.removeWhere((p) => p.id == productId);
    _emitProducts();
  }

  @override
  Future<double> getTotalSavings() async {
    double total = 0;
    for (final p in _products) {
      total += p.balance;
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
    final i = _indexOf(productId);
    if (i < 0) throw Exception('Product not found');
    final product = _products[i];
    final updated = _copyWithBalance(product, product.balance + amount);
    _products[i] = updated;
    await _recordTransaction(
      productId: productId,
      type: 'deposit',
      amount: amount,
      currency: _currencyFor(product.type),
      intent: intent,
      emotionalTag: emotionalTag,
      category: category,
    );
    if (product.type == SavingsProductType.flexisave) {
      await _walletService.addCash(amount);
    }
    _emitProducts();
  }

  @override
  Future<void> withdrawFromProduct(
    String productId,
    double amount, {
    String? intent,
  }) async {
    final i = _indexOf(productId);
    if (i < 0) throw Exception('Product not found');
    final product = _products[i];
    if (product.balance < amount) throw Exception('Insufficient balance');
    var actual = amount;
    if (product is VaultProduct && product.status == SavingsProductStatus.locked) {
      final penalty = amount * product.earlyBreakPenalty;
      actual = amount - penalty;
    }
    _products[i] = _copyWithBalance(product, product.balance - actual);
    await _recordTransaction(
      productId: productId,
      type: 'withdraw',
      amount: actual,
      currency: _currencyFor(product.type),
      intent: intent,
    );
    if (product.type == SavingsProductType.flexisave) {
      await _walletService.withdrawCash(actual);
    }
    _emitProducts();
  }

  @override
  Future<void> transferBetweenProducts(
    String fromProductId,
    String toProductId,
    double amount,
  ) async {
    await withdrawFromProduct(fromProductId, amount, intent: 'Transfer');
    await depositToProduct(toProductId, amount, intent: 'Transfer');
  }

  @override
  Future<List<Map<String, dynamic>>> getProductTransactions(
    String productId, {
    int limit = 50,
  }) async {
    return _transactions
        .where((t) => t['productId'] == productId)
        .take(limit)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  @override
  Future<List<Map<String, dynamic>>> getAllTransactions({int limit = 100}) async {
    return _transactions.take(limit).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  Stream<List<SavingsProduct>> watchProducts() async* {
    yield List.unmodifiable(_products);
    yield* _productCtrl.stream;
  }

  @override
  Stream<List<Map<String, dynamic>>> watchProductTransactions(String productId) {
    return Stream.periodic(const Duration(seconds: 30), (_) {
      return _transactions
          .where((t) => t['productId'] == productId)
          .take(50)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }).take(1);
  }

  SavingsProduct _copyWithBalance(SavingsProduct product, double balance) {
    switch (product.type) {
      case SavingsProductType.flexisave:
        final p = product as FlexiSaveProduct;
        return FlexiSaveProduct(
          id: p.id,
          userId: p.userId,
          balance: balance,
          interestRate: p.interestRate,
          createdAt: p.createdAt,
          metadata: p.metadata,
        );
      case SavingsProductType.goalPot:
        final p = product as GoalPotProduct;
        return GoalPotProduct(
          id: p.id,
          userId: p.userId,
          balance: balance,
          goalName: p.goalName,
          targetAmount: p.targetAmount,
          targetDate: p.targetDate,
          interestRate: p.interestRate,
          createdAt: p.createdAt,
          metadata: p.metadata,
        );
      case SavingsProductType.vault:
        final p = product as VaultProduct;
        return VaultProduct(
          id: p.id,
          userId: p.userId,
          balance: balance,
          lockDurationDays: p.lockDurationDays,
          earlyBreakPenalty: p.earlyBreakPenalty,
          interestRate: p.interestRate,
          createdAt: p.createdAt,
          maturityDate: p.maturityDate,
          metadata: p.metadata,
        );
      case SavingsProductType.smartsave:
        final p = product as SmartSaveProduct;
        return SmartSaveProduct(
          id: p.id,
          userId: p.userId,
          balance: balance,
          createdAt: p.createdAt,
          metadata: p.metadata,
        );
      case SavingsProductType.savvydollar:
        final p = product as SavvyDollarProduct;
        return SavvyDollarProduct(
          id: p.id,
          userId: p.userId,
          balance: balance,
          createdAt: p.createdAt,
          metadata: p.metadata,
        );
      case SavingsProductType.goldnest:
        final p = product as GoldNestProduct;
        return GoldNestProduct(
          id: p.id,
          userId: p.userId,
          balance: balance,
          createdAt: p.createdAt,
          metadata: p.metadata,
        );
      case SavingsProductType.groupGoal:
        final p = product as GroupGoalProduct;
        return GroupGoalProduct(
          id: p.id,
          userId: p.userId,
          balance: balance,
          createdAt: p.createdAt,
          metadata: p.metadata,
        );
      case SavingsProductType.autoround:
        final p = product as AutoRoundProduct;
        return AutoRoundProduct(
          id: p.id,
          userId: p.userId,
          balance: balance,
          createdAt: p.createdAt,
          metadata: p.metadata,
        );
      case SavingsProductType.challenge:
        final p = product as ChallengeSaveProduct;
        return ChallengeSaveProduct(
          id: p.id,
          userId: p.userId,
          balance: balance,
          createdAt: p.createdAt,
          metadata: p.metadata,
        );
      case SavingsProductType.mudarabah:
        final p = product as MudarabahProduct;
        return MudarabahProduct(
          id: p.id,
          userId: p.userId,
          balance: balance,
          createdAt: p.createdAt,
          metadata: p.metadata,
        );
    }
  }
}
