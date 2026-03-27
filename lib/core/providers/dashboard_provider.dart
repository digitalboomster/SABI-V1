import 'package:flutter/foundation.dart';
import '../models/load_state.dart';
import '../../features/portfolio_health/models/health_score.dart';
import '../../features/portfolio_health/services/health_score_service.dart';
import '../../features/risk_profiling/models/risk_question.dart';
import '../../features/portfolio/services/portfolio_service.dart';
import 'portfolio_provider.dart';

/// Dashboard Provider - State Management for Dashboard Data
class DashboardProvider extends ChangeNotifier {
  final PortfolioProvider _portfolioProvider;
  final HealthScoreService _healthScoreService = HealthScoreService();
  final PortfolioService _portfolioService = PortfolioService();
  
  LoadState<PortfolioHealthScore> _healthScoreState = const LoadingState();

  DashboardProvider(this._portfolioProvider);

  /// Current health score state
  LoadState<PortfolioHealthScore> get healthScoreState => _healthScoreState;

  /// Current health score (if loaded)
  PortfolioHealthScore? get currentHealthScore => 
      _healthScoreState is SuccessState<PortfolioHealthScore>
          ? (_healthScoreState as SuccessState<PortfolioHealthScore>).data
          : null;

  /// Load dashboard data (health score, etc.)
  Future<void> loadDashboardData() async {
    final portfolio = _portfolioProvider.currentPortfolio;
    
    if (portfolio == null) {
      _healthScoreState = const EmptyState();
      notifyListeners();
      return;
    }

    _healthScoreState = const LoadingState();
    notifyListeners();

    try {
      // Create mock risk profile for health score calculation
      // In real app, this would come from stored state
      final mockRiskProfile = RiskProfile(
        userId: null,
        overallRiskScore: 0.4,
        dimensionScores: {
          RiskQuestionType.riskTolerance: 0.4,
          RiskQuestionType.lossAversion: 0.5,
          RiskQuestionType.timeHorizon: 0.5,
        },
        riskCategory: 'Moderate',
        detectedBiases: ['Loss Aversion', 'Present Bias'],
        personalizedRecommendation: 'Your balanced portfolio is designed for long-term growth',
      );
      
      final portfolioRecommendation = await _portfolioService.generateRecommendation(mockRiskProfile);
      
      final healthScore = _healthScoreService.calculateHealthScore(
        riskProfile: mockRiskProfile,
        portfolio: portfolioRecommendation,
        currentValue: portfolio.totalValue,
        goalValue: portfolio.totalValue * 1.33, // 33% growth goal
      );
      
      _healthScoreState = SuccessState(healthScore);
    } catch (e) {
      _healthScoreState = ErrorState(
        'Failed to load health score',
        error: e,
      );
    }
    
    notifyListeners();
  }

  /// Refresh dashboard data
  Future<void> refreshDashboardData() async {
    await loadDashboardData();
  }
}

