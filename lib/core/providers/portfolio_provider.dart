import 'dart:async';
import 'package:flutter/foundation.dart';
import '../interfaces/portfolio_repository.dart';
import '../models/load_state.dart';
import '../../features/portfolio/models/portfolio_allocation.dart';
import '../../features/portfolio/models/portfolio_holding.dart' as holdings;
import '../../features/portfolio/repositories/firestore_portfolio_repository.dart';
import '../../features/portfolio/services/portfolio_update_service.dart';
import '../../features/portfolio/services/virtual_wallet_service.dart';
import '../../features/risk_profiling/models/risk_question.dart';
import '../di/service_locator.dart';

/// Portfolio Provider - State Management for Portfolio
class PortfolioProvider extends ChangeNotifier {
  final IPortfolioRepository _repository;
  final PortfolioUpdateService _updateService = ServiceLocator().portfolioUpdateService;
  
  LoadState<holdings.PortfolioSummary> _portfolioState = const LoadingState();
  LoadState<PortfolioRecommendation> _recommendationState = const LoadingState();
  StreamSubscription<holdings.PortfolioSummary?>? _portfolioSubscription;

  PortfolioProvider({IPortfolioRepository? repository})
      : _repository = repository ?? ServiceLocator().portfolioRepository;

  /// Directly set portfolio (for demo/presentation mode)
  /// Use this when portfolio is created externally and needs to be injected
  void setPortfolioDirectly(holdings.PortfolioSummary portfolio) {
    _portfolioState = SuccessState(portfolio);
    notifyListeners();
    debugPrint('✅ Portfolio set directly in provider: ₦${portfolio.totalValue.toStringAsFixed(2)}');
  }

  @override
  void dispose() {
    _portfolioSubscription?.cancel();
    super.dispose();
  }

  /// Start watching portfolio stream for real-time updates
  void _startWatchingPortfolio() {
    if (_portfolioSubscription != null) return;
    if (_repository is! FirestorePortfolioRepository) return;
    
    final firestoreRepo = _repository as FirestorePortfolioRepository;
    try {
      _portfolioSubscription = firestoreRepo.watchPortfolio().listen(
        (portfolio) {
          if (portfolio == null) {
            _portfolioState = const EmptyState();
          } else {
            _portfolioState = SuccessState(portfolio);
            // Start periodic updates when portfolio is loaded
            _updateService.startPeriodicUpdates();
          }
          notifyListeners();
        },
        onError: (error) {
          _portfolioState = ErrorState(
            'Failed to watch portfolio',
            error: error,
          );
          notifyListeners();
        },
      );
    } catch (e) {
      debugPrint('🔥 Portfolio watch failed: $e');
    }
  }

  /// Current portfolio state
  LoadState<holdings.PortfolioSummary> get portfolioState => _portfolioState;

  /// Current portfolio (if loaded)
  holdings.PortfolioSummary? get currentPortfolio => 
      _portfolioState is SuccessState<holdings.PortfolioSummary>
          ? (_portfolioState as SuccessState<holdings.PortfolioSummary>).data
          : null;

  /// Portfolio recommendation state
  LoadState<PortfolioRecommendation> get recommendationState => _recommendationState;

  /// Load current portfolio
  Future<void> loadPortfolio({bool forceRefresh = false}) async {
    // If we already have a portfolio and not forcing refresh, keep it
    if (!forceRefresh &&
        _portfolioState is SuccessState<holdings.PortfolioSummary>) {
      return;
    }
    
    // If forcing refresh, check repository first before clearing state
    if (forceRefresh && _portfolioState is SuccessState<holdings.PortfolioSummary>) {
      // Quick check: if repository has portfolio, just update state without clearing
      if (_repository.hasPortfolio()) {
        try {
          if (_repository is FirestorePortfolioRepository) {
            final firestoreRepo = _repository as FirestorePortfolioRepository;
            final portfolio = await firestoreRepo.getCurrentPortfolioAsync();
            if (portfolio != null) {
              _portfolioState = SuccessState(portfolio);
              notifyListeners();
              return;
            }
          } else {
            final portfolio = _repository.getCurrentPortfolio();
            if (portfolio != null) {
              _portfolioState = SuccessState(portfolio);
              notifyListeners();
              debugPrint('✅ Portfolio refreshed from mock repository: ₦${portfolio.totalValue.toStringAsFixed(2)}');
              return;
            }
          }
        } catch (e) {
          debugPrint('⚠️ Error refreshing portfolio: $e');
          // Continue to full reload below
        }
      }
    }
    
    _portfolioState = const LoadingState();
    notifyListeners();

    try {
      // Try async method first (for Firestore)
      if (_repository is FirestorePortfolioRepository) {
        final firestoreRepo = _repository as FirestorePortfolioRepository;
        final portfolio = await firestoreRepo.getCurrentPortfolioAsync();
        
        if (portfolio == null) {
          _portfolioState = const EmptyState();
        } else {
          _portfolioState = SuccessState(portfolio);
          // Start periodic updates when portfolio is loaded
          _updateService.startPeriodicUpdates();
        }
        
        // Start watching for real-time updates once user is authenticated
        _startWatchingPortfolio();
      } else {
        // For mock repository, use sync method
        // Force a small delay to ensure portfolio is set after creation
        await Future.delayed(const Duration(milliseconds: 100));
        final portfolio = _repository.getCurrentPortfolio();
        
        if (portfolio == null) {
          _portfolioState = const EmptyState();
          debugPrint('⚠️ No portfolio found in mock repository');
        } else {
          _portfolioState = SuccessState(portfolio);
          debugPrint('✅ Portfolio loaded from mock repository: ₦${portfolio.totalValue.toStringAsFixed(2)}');
        }
      }
    } catch (e) {
      _portfolioState = ErrorState(
        'Failed to load portfolio',
        error: e,
      );
      debugPrint('❌ Error loading portfolio: $e');
    }
    
    notifyListeners();
  }

  /// Create portfolio from recommendation
  Future<void> createPortfolio({
    required PortfolioRecommendation recommendation,
    required double initialInvestment,
  }) async {
    _portfolioState = const LoadingState();
    notifyListeners();

    try {
      // Create portfolio in repository
      final portfolio = await _repository.createPortfolioFromRecommendation(
        recommendation: recommendation,
        initialInvestment: initialInvestment,
      );
      
      // Update wallet to reflect investment (deduct cash, update invested amount)
      try {
        final walletService = VirtualWalletService();
        final wallet = await walletService.getOrCreateWallet();
        
        // Deduct cash and update invested amount
        final newCash = wallet.availableCash - initialInvestment;
        if (newCash < 0) {
          throw Exception('Insufficient funds to create portfolio');
        }
        
        // Update wallet: deduct cash and increase invested amount
        await walletService.updateAvailableCash(newCash);
        await walletService.updateInvestedAmount(wallet.investedAmount + initialInvestment);
      } catch (e) {
        // Log wallet update error but don't fail portfolio creation
        debugPrint('⚠️ Wallet update error during portfolio creation: $e');
        // Portfolio is still created, wallet will sync later
      }
      
      _portfolioState = SuccessState(portfolio);
    } catch (e) {
      _portfolioState = ErrorState(
        'Failed to create portfolio: ${e.toString()}',
        error: e,
      );
    }
    
    notifyListeners();
  }

  /// Generate portfolio recommendation
  Future<void> generateRecommendation(RiskProfile riskProfile) async {
    _recommendationState = const LoadingState();
    notifyListeners();

    try {
      final recommendation = await _repository.generateRecommendation(riskProfile);
      _recommendationState = SuccessState(recommendation);
    } catch (e) {
      _recommendationState = ErrorState(
        'Failed to generate recommendation',
        error: e,
      );
    }
    
    notifyListeners();
  }

  /// Get performance for timeframe
  List<holdings.PerformanceDataPoint> getPerformanceForTimeframe(
    String timeframe,
  ) {
    final portfolio = currentPortfolio;
    if (portfolio == null) return [];

    return _repository.getPerformanceForTimeframe(
      portfolio.performanceData,
      timeframe,
    );
  }

  /// Clear portfolio
  void clearPortfolio() {
    _repository.clearPortfolio();
    _portfolioState = const EmptyState();
    notifyListeners();
  }
}

