import 'package:firebase_auth/firebase_auth.dart';

import '../config/demo_flags.dart';
import '../interfaces/portfolio_repository.dart';
import '../interfaces/insights_repository.dart';
import '../interfaces/savings_repository.dart';
import '../../features/portfolio/repositories/firestore_portfolio_repository.dart';
import '../../features/portfolio/repositories/mock_portfolio_repository.dart';
import '../../features/insights/repositories/firestore_insights_repository.dart';
import '../../features/insights/repositories/mock_insights_repository.dart';
import '../../features/goals/repositories/goals_repository.dart';
import '../../features/goals/repositories/mock_goals_repository.dart';
import '../../features/savings/repositories/savings_repository.dart';
import '../../features/savings/repositories/mock_savings_repository.dart';
import '../services/market_data_service.dart';
import '../../features/portfolio/services/trading_service.dart';
import '../../features/portfolio/services/portfolio_update_service.dart';
import '../../features/portfolio/services/portfolio_optimization_service.dart';
import '../../features/portfolio/services/auto_rebalancing_service.dart';
import '../../features/portfolio/services/advanced_analytics_service.dart';
import '../../features/tax_optimization/services/tax_optimization_service.dart';
import '../../features/demo/services/demo_mode_service.dart';
import '../../features/insights/services/enhanced_predictive_alerts_service.dart';
import '../../features/savings/services/savings_wallet_service.dart';
import '../../features/savings/services/ai_savings_recommendation_service.dart';
import '../../features/savings/services/emotional_transaction_service.dart';
import '../../features/savings/services/goal_shortfall_predictor_service.dart';
import '../../features/savings/services/savings_rebalancing_service.dart';
import '../../features/savings/services/transaction_analysis_service.dart';
import '../../features/savings/services/transaction_nudge_service.dart';
import '../../features/savings/products/goal_pots/goal_pot_service.dart';
import '../../features/portfolio/services/virtual_wallet_service.dart';
import '../services/openai_service.dart';
import '../services/ai_orchestration_service.dart';
import '../services/ai_test_service.dart';
import '../services/onboarding_service.dart';

/// Service Locator for Dependency Injection
/// Centralized service registration and retrieval
class ServiceLocator {
  static final ServiceLocator _instance = ServiceLocator._internal();
  factory ServiceLocator() => _instance;
  ServiceLocator._internal();

  // Lazy initialization
  IPortfolioRepository? _portfolioRepository;
  IInsightsRepository? _insightsRepository;
  IGoalsRepository? _goalsRepository;
  ISavingsRepository? _savingsRepository;
  MarketDataService? _marketDataService;
  TradingService? _tradingService;
  PortfolioUpdateService? _portfolioUpdateService;
  PortfolioOptimizationService? _portfolioOptimizationService;
  AutoRebalancingService? _autoRebalancingService;
  AdvancedAnalyticsService? _advancedAnalyticsService;
  TaxOptimizationService? _taxOptimizationService;
  DemoModeService? _demoModeService;
  EnhancedPredictiveAlertsService? _enhancedPredictiveAlertsService;
  SavingsWalletService? _savingsWalletService;
  AISavingsRecommendationService? _aiSavingsRecommendationService;
  EmotionalTransactionService? _emotionalTransactionService;
  GoalShortfallPredictorService? _goalShortfallPredictorService;
  SavingsRebalancingService? _savingsRebalancingService;
  TransactionAnalysisService? _transactionAnalysisService;
  TransactionNudgeService? _transactionNudgeService;
  OpenAIService? _openAIService;
  AIOrchestrationService? _aiOrchestrationService;
  AITestService? _aiTestService;
  OnboardingService? _onboardingService;

  /// Get or create Portfolio Repository
  /// For demo/presentation mode we always use the in-memory mock repository
  /// so portfolio creation never depends on Firebase or external market data.
  IPortfolioRepository get portfolioRepository {
    _portfolioRepository ??= kOfflineDemoMvp || kAuthBypassForTesting
        ? MockPortfolioRepository()
        : (FirebaseAuth.instance.currentUser == null
            ? MockPortfolioRepository()
            : FirestorePortfolioRepository());
    return _portfolioRepository!;
  }

  /// Get or create Insights Repository
  /// Uses FirestoreInsightsRepository for production, falls back to mock for testing
  IInsightsRepository get insightsRepository {
    _insightsRepository ??= kOfflineDemoMvp || kAuthBypassForTesting
        ? MockInsightsRepository()
        : FirestoreInsightsRepository();
    return _insightsRepository!;
  }

  /// Get or create Goals Repository
  /// Uses FirestoreGoalsRepository for production
  IGoalsRepository get goalsRepository {
    _goalsRepository ??= kOfflineDemoMvp || kAuthBypassForTesting
        ? MockGoalsRepository()
        : FirestoreGoalsRepository();
    return _goalsRepository!;
  }

  /// Get or create Savings Repository
  /// Uses SavingsRepository for production
  ISavingsRepository get savingsRepository {
    _savingsRepository ??= kOfflineDemoMvp || kAuthBypassForTesting
        ? MockSavingsRepository()
        : SavingsRepository();
    return _savingsRepository!;
  }

  /// Get or create Market Data Service
  MarketDataService get marketDataService {
    _marketDataService ??= MarketDataService();
    return _marketDataService!;
  }

  /// Get or create Trading Service
  TradingService get tradingService {
    _tradingService ??= TradingService();
    return _tradingService!;
  }

  /// Get or create Portfolio Update Service
  PortfolioUpdateService get portfolioUpdateService {
    _portfolioUpdateService ??= PortfolioUpdateService();
    return _portfolioUpdateService!;
  }

  /// Get or create Portfolio Optimization Service
  PortfolioOptimizationService get portfolioOptimizationService {
    _portfolioOptimizationService ??= PortfolioOptimizationService();
    return _portfolioOptimizationService!;
  }

  /// Get or create Auto-Rebalancing Service
  AutoRebalancingService get autoRebalancingService {
    _autoRebalancingService ??= AutoRebalancingService();
    return _autoRebalancingService!;
  }

  /// Get or create Advanced Analytics Service
  AdvancedAnalyticsService get advancedAnalyticsService {
    _advancedAnalyticsService ??= AdvancedAnalyticsService();
    return _advancedAnalyticsService!;
  }

  /// Get or create Tax Optimization Service
  TaxOptimizationService get taxOptimizationService {
    _taxOptimizationService ??= TaxOptimizationService();
    return _taxOptimizationService!;
  }

  /// Get or create Demo Mode Service
  DemoModeService get demoModeService {
    _demoModeService ??= DemoModeService();
    return _demoModeService!;
  }

  /// Get or create Enhanced Predictive Alerts Service
  EnhancedPredictiveAlertsService get enhancedPredictiveAlertsService {
    _enhancedPredictiveAlertsService ??= EnhancedPredictiveAlertsService();
    return _enhancedPredictiveAlertsService!;
  }

  /// Get or create OpenAI Service
  OpenAIService get openAIService {
    _openAIService ??= OpenAIService();
    return _openAIService!;
  }

  /// Get or create AI Orchestration Service
  AIOrchestrationService get aiOrchestrationService {
    _aiOrchestrationService ??= AIOrchestrationService(
      openAIService: _openAIService ?? openAIService,
    );
    return _aiOrchestrationService!;
  }

  /// Get or create AI Test Service
  AITestService get aiTestService {
    _aiTestService ??= AITestService();
    return _aiTestService!;
  }

  /// Get or create Onboarding Service
  OnboardingService get onboardingService {
    _onboardingService ??= OnboardingService();
    return _onboardingService!;
  }

  /// Get or create Savings Wallet Service
  SavingsWalletService get savingsWalletService {
    _savingsWalletService ??= SavingsWalletService(
      VirtualWalletService(),
    );
    return _savingsWalletService!;
  }

  /// Get or create AI Savings Recommendation Service
  AISavingsRecommendationService get aiSavingsRecommendationService {
    _aiSavingsRecommendationService ??= AISavingsRecommendationService(
      savingsWalletService,
    );
    return _aiSavingsRecommendationService!;
  }

  /// Get or create Emotional Transaction Service
  EmotionalTransactionService get emotionalTransactionService {
    _emotionalTransactionService ??= EmotionalTransactionService(
      transactionAnalysisService,
      savingsWalletService,
    );
    return _emotionalTransactionService!;
  }

  /// Get or create Goal Shortfall Predictor Service
  GoalShortfallPredictorService get goalShortfallPredictorService {
    _goalShortfallPredictorService ??= GoalShortfallPredictorService(
      GoalPotService(savingsWalletService),
    );
    return _goalShortfallPredictorService!;
  }

  /// Get or create Savings Rebalancing Service
  SavingsRebalancingService get savingsRebalancingService {
    _savingsRebalancingService ??= SavingsRebalancingService(
      savingsWalletService,
      virtualWalletService,
      AutoRebalancingService(),
    );
    return _savingsRebalancingService!;
  }

  /// Get or create Transaction Analysis Service
  TransactionAnalysisService get transactionAnalysisService {
    _transactionAnalysisService ??= TransactionAnalysisService();
    return _transactionAnalysisService!;
  }

  /// Get or create Transaction Nudge Service
  TransactionNudgeService get transactionNudgeService {
    _transactionNudgeService ??= TransactionNudgeService(
      savingsWalletService,
      GoalPotService(savingsWalletService),
    );
    return _transactionNudgeService!;
  }

  /// Get or create Virtual Wallet Service
  VirtualWalletService get virtualWalletService {
    return VirtualWalletService();
  }

  /// Reset all services (for testing)
  void reset() {
    _portfolioRepository = null;
    _insightsRepository = null;
    _goalsRepository = null;
    _savingsRepository = null;
    _marketDataService = null;
    _tradingService = null;
    _portfolioUpdateService = null;
    _portfolioOptimizationService = null;
    _autoRebalancingService = null;
    _advancedAnalyticsService = null;
    _taxOptimizationService = null;
    _demoModeService = null;
    _enhancedPredictiveAlertsService = null;
    _savingsWalletService = null;
    _aiSavingsRecommendationService = null;
    _emotionalTransactionService = null;
    _goalShortfallPredictorService = null;
    _savingsRebalancingService = null;
    _transactionAnalysisService = null;
    _transactionNudgeService = null;
    _openAIService = null;
    _aiOrchestrationService = null;
    _aiTestService = null;
    _onboardingService = null;
  }
}

