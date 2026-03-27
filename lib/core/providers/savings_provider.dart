import 'dart:async';
import 'package:flutter/foundation.dart';
import '../interfaces/savings_repository.dart';
import '../models/load_state.dart';
import '../../features/savings/models/savings_product.dart';
import '../../features/savings/repositories/savings_repository.dart';
import '../../features/savings/services/ai_savings_recommendation_service.dart';
import '../../features/savings/services/goal_shortfall_predictor_service.dart';
import '../../features/savings/services/savings_rebalancing_service.dart';
import '../config/demo_flags.dart';
import '../di/service_locator.dart';

/// Savings Provider - State Management for Savings
/// Follows PortfolioProvider pattern for consistency
class SavingsProvider extends ChangeNotifier {
  final ISavingsRepository _repository;
  final AISavingsRecommendationService _aiRecommendationService;
  final GoalShortfallPredictorService _shortfallPredictor;
  final SavingsRebalancingService _rebalancingService;
  
  LoadState<List<SavingsProduct>> _productsState = const LoadingState();
  LoadState<double> _totalSavingsState = const LoadingState();
  LoadState<List<Map<String, dynamic>>> _transactionsState = const LoadingState();
  LoadState<List<SavingsRecommendation>> _recommendationsState = const LoadingState();
  
  StreamSubscription<List<SavingsProduct>>? _productsSubscription;

  SavingsProvider({
    ISavingsRepository? repository,
    AISavingsRecommendationService? aiRecommendationService,
    GoalShortfallPredictorService? shortfallPredictor,
    SavingsRebalancingService? rebalancingService,
  })  : _repository = repository ?? ServiceLocator().savingsRepository,
        _aiRecommendationService = aiRecommendationService ?? 
            ServiceLocator().aiSavingsRecommendationService,
        _shortfallPredictor = shortfallPredictor ?? 
            ServiceLocator().goalShortfallPredictorService,
        _rebalancingService = rebalancingService ?? 
            ServiceLocator().savingsRebalancingService;

  @override
  void dispose() {
    _productsSubscription?.cancel();
    super.dispose();
  }

  /// Start watching products stream for real-time updates
  void _startWatchingProducts() {
    if (_productsSubscription != null) return;
    if (kOfflineDemoMvp) return;
    if (_repository is! SavingsRepository) return;
    
    try {
      _productsSubscription = _repository.watchProducts().listen(
        (products) {
          _productsState = SuccessState(products);
          _updateTotalSavings(products);
          notifyListeners();
        },
        onError: (error) {
          _productsState = ErrorState(
            'Failed to watch products',
            error: error,
          );
          notifyListeners();
        },
      );
    } catch (e) {
      debugPrint('🔥 Savings products watch failed: $e');
    }
  }

  /// Current products state
  LoadState<List<SavingsProduct>> get productsState => _productsState;

  /// Current products (if loaded)
  List<SavingsProduct> get currentProducts => 
      _productsState is SuccessState<List<SavingsProduct>>
          ? (_productsState as SuccessState<List<SavingsProduct>>).data
          : [];

  /// Total savings state
  LoadState<double> get totalSavingsState => _totalSavingsState;

  /// Current total savings
  double get totalSavings => 
      _totalSavingsState is SuccessState<double>
          ? (_totalSavingsState as SuccessState<double>).data
          : 0.0;

  /// Transactions state
  LoadState<List<Map<String, dynamic>>> get transactionsState => _transactionsState;

  /// Current transactions
  List<Map<String, dynamic>> get currentTransactions => 
      _transactionsState is SuccessState<List<Map<String, dynamic>>>
          ? (_transactionsState as SuccessState<List<Map<String, dynamic>>>).data
          : [];

  /// Recommendations state
  LoadState<List<SavingsRecommendation>> get recommendationsState => _recommendationsState;

  /// Current recommendations
  List<SavingsRecommendation> get currentRecommendations => 
      _recommendationsState is SuccessState<List<SavingsRecommendation>>
          ? (_recommendationsState as SuccessState<List<SavingsRecommendation>>).data
          : [];

  /// Load all products
  Future<void> loadProducts({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _productsState is SuccessState<List<SavingsProduct>>) {
      return;
    }
    
    _productsState = const LoadingState();
    notifyListeners();

    try {
      final products = await _repository.getAllProducts();
      bool usingDemoFallback = false;
      List<SavingsProduct> normalizedProducts = products;

      if (products.isEmpty) {
        await seedDemoData();
        final seededProducts = await _repository.getAllProducts();
        if (seededProducts.isEmpty) {
          normalizedProducts = _getDemoProducts();
          usingDemoFallback = true;
        } else {
          normalizedProducts = seededProducts;
        }
      } else if (_shouldUseDemoFallback(products)) {
        normalizedProducts = _getDemoProducts();
        usingDemoFallback = true;
      }

      _productsState = SuccessState(normalizedProducts);
      _updateTotalSavings(normalizedProducts);

      if (!usingDemoFallback) {
        _startWatchingProducts();
      }
    } catch (e) {
      // If Firestore fails, use demo data directly
      debugPrint('Firestore error, using demo data: $e');
      final demoProducts = _getDemoProducts();
      _productsState = SuccessState(demoProducts);
      _updateTotalSavings(demoProducts);
    }
    
    notifyListeners();
  }

  /// Get demo products directly (for presentation when Firestore unavailable)
  List<SavingsProduct> _getDemoProducts() {
    final now = DateTime.now();
    return [
      FlexiSaveProduct(
        id: 'flexisave-1',
        userId: 'demo-user',
        balance: 450000.0,
        createdAt: now.subtract(const Duration(days: 120)),
      ),
      GoalPotProduct(
        id: 'goalpot-1',
        userId: 'demo-user',
        balance: 2500000.0,
        goalName: 'House Down Payment',
        targetAmount: 5000000.0,
        targetDate: now.add(const Duration(days: 180)),
        createdAt: now.subtract(const Duration(days: 90)),
      ),
      GoalPotProduct(
        id: 'goalpot-2',
        userId: 'demo-user',
        balance: 800000.0,
        goalName: 'Emergency Fund',
        targetAmount: 1000000.0,
        targetDate: now.add(const Duration(days: 60)),
        createdAt: now.subtract(const Duration(days: 45)),
      ),
      VaultProduct(
        id: 'vault-1',
        userId: 'demo-user',
        balance: 1500000.0,
        lockDurationDays: 90,
        earlyBreakPenalty: 0.02,
        interestRate: 0.12,
        createdAt: now.subtract(const Duration(days: 60)),
        maturityDate: now.add(const Duration(days: 30)),
      ),
      SmartSaveProduct(
        id: 'smartsave-1',
        userId: 'demo-user',
        balance: 320000.0,
        createdAt: now.subtract(const Duration(days: 75)),
      ),
      SavvyDollarProduct(
        id: 'savvydollar-1',
        userId: 'demo-user',
        balance: 2500.0,
        createdAt: now.subtract(const Duration(days: 100)),
      ),
      GoldNestProduct(
        id: 'goldnest-1',
        userId: 'demo-user',
        balance: 15.5,
        createdAt: now.subtract(const Duration(days: 50)),
      ),
      AutoRoundProduct(
        id: 'autoround-1',
        userId: 'demo-user',
        balance: 125000.0,
        createdAt: now.subtract(const Duration(days: 30)),
      ),
      GroupGoalProduct(
        id: 'groupgoal-1',
        userId: 'demo-user',
        balance: 600000.0,
        createdAt: now.subtract(const Duration(days: 40)),
      ),
      ChallengeSaveProduct(
        id: 'challenge-1',
        userId: 'demo-user',
        balance: 45000.0,
        createdAt: now.subtract(const Duration(days: 20)),
      ),
      MudarabahProduct(
        id: 'mudarabah-1',
        userId: 'demo-user',
        balance: 1800000.0,
        createdAt: now.subtract(const Duration(days: 150)),
        metadata: {
          'profitShareRatio': 0.7,
          'annualReturnRate': 0.12,
        },
      ),
    ];
  }

  /// Load total savings
  Future<void> loadTotalSavings() async {
    _totalSavingsState = const LoadingState();
    notifyListeners();

    try {
      final total = await _repository.getTotalSavings();
      _totalSavingsState = SuccessState(total);
    } catch (e) {
      _totalSavingsState = ErrorState(
        'Failed to load total savings',
        error: e,
      );
    }
    
    notifyListeners();
  }

  /// Load transactions
  Future<void> loadTransactions({String? productId, int limit = 100}) async {
    _transactionsState = const LoadingState();
    notifyListeners();

    try {
      final transactions = productId != null
          ? await _repository.getProductTransactions(productId, limit: limit)
          : await _repository.getAllTransactions(limit: limit);
      _transactionsState = SuccessState(transactions);
    } catch (e) {
      _transactionsState = ErrorState(
        'Failed to load transactions',
        error: e,
      );
    }
    
    notifyListeners();
  }

  /// Create product
  Future<void> createProduct(SavingsProduct product) async {
    try {
      await _repository.createProduct(product);
      await loadProducts(forceRefresh: true);
    } catch (e) {
      debugPrint('Error creating product: $e');
      rethrow;
    }
  }

  /// Update product
  Future<void> updateProduct(SavingsProduct product) async {
    try {
      await _repository.updateProduct(product);
      await loadProducts(forceRefresh: true);
    } catch (e) {
      debugPrint('Error updating product: $e');
      rethrow;
    }
  }

  /// Delete product
  Future<void> deleteProduct(String productId) async {
    try {
      await _repository.deleteProduct(productId);
      await loadProducts(forceRefresh: true);
    } catch (e) {
      debugPrint('Error deleting product: $e');
      rethrow;
    }
  }

  /// Deposit to product
  Future<void> depositToProduct(
    String productId,
    double amount, {
    String? intent,
    String? emotionalTag,
    String? category,
  }) async {
    try {
      await _repository.depositToProduct(
        productId,
        amount,
        intent: intent,
        emotionalTag: emotionalTag,
        category: category,
      );
      await loadProducts(forceRefresh: true);
      await loadTransactions();
    } catch (e) {
      debugPrint('Error depositing to product: $e');
      rethrow;
    }
  }

  /// Withdraw from product
  Future<void> withdrawFromProduct(
    String productId,
    double amount, {
    String? intent,
  }) async {
    try {
      await _repository.withdrawFromProduct(productId, amount, intent: intent);
      await loadProducts(forceRefresh: true);
      await loadTransactions();
    } catch (e) {
      debugPrint('Error withdrawing from product: $e');
      rethrow;
    }
  }

  /// Transfer between products
  Future<void> transferBetweenProducts(
    String fromProductId,
    String toProductId,
    double amount,
  ) async {
    try {
      await _repository.transferBetweenProducts(fromProductId, toProductId, amount);
      await loadProducts(forceRefresh: true);
      await loadTransactions();
    } catch (e) {
      debugPrint('Error transferring between products: $e');
      rethrow;
    }
  }

  /// Generate AI recommendations
  Future<void> generateRecommendations({
    required double monthlyIncome,
    required double monthlyExpenses,
    required List<Map<String, dynamic>> transactionHistory,
  }) async {
    _recommendationsState = const LoadingState();
    notifyListeners();

    try {
      final recommendations = await _aiRecommendationService.generateRecommendations(
        monthlyIncome: monthlyIncome,
        monthlyExpenses: monthlyExpenses,
        transactionHistory: transactionHistory,
      );
      _recommendationsState = SuccessState(recommendations);
    } catch (e) {
      _recommendationsState = ErrorState(
        'Failed to generate recommendations',
        error: e,
      );
    }
    
    notifyListeners();
  }

  /// Get product by ID
  SavingsProduct? getProductById(String productId) {
    return currentProducts.firstWhere(
      (p) => p.id == productId,
      orElse: () => throw Exception('Product not found'),
    );
  }

  /// Get products by type
  List<SavingsProduct> getProductsByType(SavingsProductType type) {
    return currentProducts.where((p) => p.type == type).toList();
  }

  bool _shouldUseDemoFallback(List<SavingsProduct> products) {
    if (products.isEmpty) return true;
    final total = products.fold<double>(0, (sum, product) => sum + product.balance);
    return products.length < 5 || total < 1000000;
  }

  /// Update total savings from products list
  void _updateTotalSavings(List<SavingsProduct> products) {
    double total = 0.0;
    for (final product in products) {
      total += product.balance;
    }
    _totalSavingsState = SuccessState(total);
  }

  /// Seed demo data for presentation
  /// This populates the app with realistic data so it looks like it's been used
  Future<void> seedDemoData({String userId = 'demo-user'}) async {
    try {
      final now = DateTime.now();
      
      // Create diverse products with balances
      final products = [
        // FlexiSave - instant access
        FlexiSaveProduct(
          id: 'flexisave-1',
          userId: userId,
          balance: 450000.0,
          createdAt: now.subtract(const Duration(days: 120)),
        ),
        
        // Goal Pot - House Down Payment
        GoalPotProduct(
          id: 'goalpot-1',
          userId: userId,
          balance: 2500000.0,
          goalName: 'House Down Payment',
          targetAmount: 5000000.0,
          targetDate: now.add(const Duration(days: 180)),
          createdAt: now.subtract(const Duration(days: 90)),
        ),
        
        // Goal Pot - Emergency Fund
        GoalPotProduct(
          id: 'goalpot-2',
          userId: userId,
          balance: 800000.0,
          goalName: 'Emergency Fund',
          targetAmount: 1000000.0,
          targetDate: now.add(const Duration(days: 60)),
          createdAt: now.subtract(const Duration(days: 45)),
        ),
        
        // Vault - Locked Savings
        VaultProduct(
          id: 'vault-1',
          userId: userId,
          balance: 1500000.0,
          lockDurationDays: 90,
          earlyBreakPenalty: 0.02,
          interestRate: 0.12,
          createdAt: now.subtract(const Duration(days: 60)),
          maturityDate: now.add(const Duration(days: 30)),
        ),
        
        // SmartSave - AI Automated
        SmartSaveProduct(
          id: 'smartsave-1',
          userId: userId,
          balance: 320000.0,
          createdAt: now.subtract(const Duration(days: 75)),
        ),
        
        // SavvyDollar - USD Savings
        SavvyDollarProduct(
          id: 'savvydollar-1',
          userId: userId,
          balance: 2500.0, // $2,500 USD
          createdAt: now.subtract(const Duration(days: 100)),
        ),
        
        // GoldNest - Gold Savings
        GoldNestProduct(
          id: 'goldnest-1',
          userId: userId,
          balance: 15.5, // 15.5 grams of gold
          createdAt: now.subtract(const Duration(days: 50)),
        ),
        
        // AutoRound - Round-up Savings
        AutoRoundProduct(
          id: 'autoround-1',
          userId: userId,
          balance: 125000.0,
          createdAt: now.subtract(const Duration(days: 30)),
        ),
        
        // Group Goal - Collaborative Savings
        GroupGoalProduct(
          id: 'groupgoal-1',
          userId: userId,
          balance: 600000.0,
          createdAt: now.subtract(const Duration(days: 40)),
        ),
        
        // Challenge Save
        ChallengeSaveProduct(
          id: 'challenge-1',
          userId: userId,
          balance: 45000.0,
          createdAt: now.subtract(const Duration(days: 20)),
        ),
        
        // Mudarabah - Islamic Finance
        MudarabahProduct(
          id: 'mudarabah-1',
          userId: userId,
          balance: 1800000.0,
          createdAt: now.subtract(const Duration(days: 150)),
          metadata: {
            'profitShareRatio': 0.7,
            'annualReturnRate': 0.12,
          },
        ),
      ];

      // Create products in repository
      for (final product in products) {
        try {
          await _repository.createProduct(product);
        } catch (e) {
          // Product might already exist, that's okay
          debugPrint('Product ${product.id} might already exist: $e');
        }
      }

      // Reload to show the new data
      await loadProducts(forceRefresh: true);
      await loadTransactions();
      
      debugPrint('✅ Demo data seeded successfully');
    } catch (e) {
      debugPrint('❌ Error seeding demo data: $e');
      rethrow;
    }
  }
}

