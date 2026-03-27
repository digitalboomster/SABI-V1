import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../config/demo_flags.dart';
import '../di/service_locator.dart';
import '../interfaces/portfolio_repository.dart';
import '../../features/risk_profiling/services/risk_profile_repository.dart';
import '../../features/risk_profiling/models/risk_question.dart';
import '../../features/portfolio/repositories/firestore_portfolio_repository.dart';
import '../../features/portfolio/models/portfolio_holding.dart' as holdings;

/// Onboarding Status Enum
enum OnboardingStatus {
  notStarted,        // User authenticated but no risk profile
  profileComplete,   // Risk profile complete but no portfolio
  portfolioComplete, // Fully onboarded
}

/// Onboarding Service
/// Tracks user onboarding progress (risk profiling and portfolio creation)
class OnboardingService {
  final RiskProfileRepository _riskProfileRepository = RiskProfileRepository();
  final IPortfolioRepository _portfolioRepository = ServiceLocator().portfolioRepository;
  FirebaseAuth? get _authOrNull => kOfflineDemoMvp ? null : FirebaseAuth.instance;

  /// Check if user has completed onboarding
  Future<bool> hasCompletedOnboarding() async {
    try {
      final status = await getOnboardingStatus();
      return status == OnboardingStatus.portfolioComplete;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error checking onboarding status: $e');
      }
      return false;
    }
  }

  /// Get current onboarding status
  Future<OnboardingStatus> getOnboardingStatus() async {
    if (kOfflineDemoMvp) {
      return OnboardingStatus.portfolioComplete;
    }
    if (kAuthBypassForTesting) {
      return OnboardingStatus.portfolioComplete;
    }
    try {
      // Check if user is authenticated
      final user = _authOrNull?.currentUser;
      if (user == null) {
        return OnboardingStatus.notStarted;
      }

      // Check if risk profile exists (with timeout and error handling)
      RiskProfile? riskProfile;
      try {
        riskProfile = await _riskProfileRepository.getCurrentRiskProfile()
            .timeout(
              const Duration(seconds: 5),
              onTimeout: () {
                if (kDebugMode) {
                  debugPrint('Risk profile check timed out');
                }
                return null;
              },
            );
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error checking risk profile: $e');
        }
        // If Firestore is unavailable, we can't check - be lenient
        // Don't redirect user back if they've already completed risk profiling
        riskProfile = null;
      }

      if (riskProfile == null) {
        return OnboardingStatus.notStarted;
      }

      // Check if portfolio exists (with timeout and error handling)
      try {
        // Use async method if available (Firestore), otherwise use sync method (Mock)
        holdings.PortfolioSummary? portfolio;
        if (_portfolioRepository is FirestorePortfolioRepository) {
          portfolio = await (_portfolioRepository as FirestorePortfolioRepository)
              .getCurrentPortfolioAsync()
              .timeout(
                const Duration(seconds: 5),
                onTimeout: () {
                  if (kDebugMode) {
                    debugPrint('Portfolio check timed out');
                  }
                  return null;
                },
              );
        } else {
          // For MockPortfolioRepository, use sync method
          portfolio = _portfolioRepository.getCurrentPortfolio();
        }
        
        if (portfolio == null) {
          return OnboardingStatus.profileComplete;
        }

        return OnboardingStatus.portfolioComplete;
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error checking portfolio: $e');
        }
        // If Firestore is unavailable but we have a risk profile,
        // assume profileComplete (don't redirect back to risk profiling)
        // This allows users to proceed even if Firestore is temporarily down
        return OnboardingStatus.profileComplete;
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error getting onboarding status: $e');
      }
      // On error, be lenient - don't redirect users who might have completed onboarding
      // Return profileComplete to allow navigation to dashboard
      return OnboardingStatus.profileComplete;
    }
  }

  /// Check if user has completed risk profiling
  Future<bool> hasCompletedRiskProfiling() async {
    try {
      final status = await getOnboardingStatus();
      return status != OnboardingStatus.notStarted;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error checking risk profiling: $e');
      }
      return false;
    }
  }

  /// Check if user has created a portfolio
  Future<bool> hasCreatedPortfolio() async {
    try {
      final status = await getOnboardingStatus();
      return status == OnboardingStatus.portfolioComplete;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error checking portfolio: $e');
      }
      return false;
    }
  }

  /// Get current risk profile (for navigation purposes)
  Future<RiskProfile?> getCurrentRiskProfile() async {
    try {
      return await _riskProfileRepository.getCurrentRiskProfile();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error getting risk profile: $e');
      }
      return null;
    }
  }
}

