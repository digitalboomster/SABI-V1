import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:animations/animations.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../widgets/origin_button.dart';
import '../models/risk_question.dart';
import '../services/risk_profiling_service.dart';
import '../services/risk_profile_repository.dart';
import '../../portfolio/screens/portfolio_builder_screen.dart';
import '../../navigation/main_navigation.dart';

class RiskProfilingScreen extends StatefulWidget {
  const RiskProfilingScreen({super.key});

  @override
  State<RiskProfilingScreen> createState() => _RiskProfilingScreenState();
}

class _RiskProfilingScreenState extends State<RiskProfilingScreen>
    with SingleTickerProviderStateMixin {
  final RiskProfilingService _service = RiskProfilingService();
  final RiskProfileRepository _repository = RiskProfileRepository();
  final List<RiskQuestion> _questions = [];
  RiskQuestion? _currentQuestion;
  String? _selectedAnswerId;
  int _questionIndex = 0;
  bool _isCalculating = false;
  RiskProfile? _result;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _questions.addAll(_service.getInitialQuestions());
    _currentQuestion = _questions.first;

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleAnswerSelected(RiskAnswer answer) {
    setState(() {
      _selectedAnswerId = answer.id;
    });
  }

  void _handleContinue() {
    if (_selectedAnswerId == null || _currentQuestion == null) return;

    final selectedAnswer = _currentQuestion!.answers
        .firstWhere((a) => a.id == _selectedAnswerId);

    // Record answer
    _service.recordAnswer(_currentQuestion!.id, selectedAnswer);

    // Check if we have a next question
    final nextQuestion = _service.getNextQuestion(
      _currentQuestion!.id,
      _selectedAnswerId!,
      _questions,
    );

    if (nextQuestion == null) {
      // Calculate risk profile
      setState(() {
        _isCalculating = true;
        _questionIndex++;
      });

      Future.delayed(const Duration(milliseconds: 1500), () async {
        try {
          // Add timeout to prevent infinite loading
          // Get user ID from auth provider
          final userId = Provider.of<AuthProvider>(context, listen: false).userId ?? '';
          final profile = await _service.calculateRiskProfile(userId: userId).timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw TimeoutException('Risk profile calculation timed out. Please try again.');
            },
          );
          
          // Save to Firestore (non-blocking - don't wait if it times out)
          _repository.saveRiskProfile(profile).timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              debugPrint('Warning: Risk profile save timed out');
              return ''; // Return empty string on timeout
            },
          ).catchError((e) {
            debugPrint('Failed to save risk profile: $e');
          });
          
          if (mounted) {
            setState(() {
              _result = profile;
              _isCalculating = false;
            });
          }
        } catch (e) {
          if (!mounted) return;
          
          debugPrint('Risk profile calculation error: $e');
          
          // Show error and allow user to retry or continue with fallback
          setState(() {
            _isCalculating = false;
            // Create a fallback profile so user can continue
            _result = _service.calculateFallbackRiskProfile();
          });
        }
      });
    } else {
      // Move to next question
      setState(() {
        _currentQuestion = nextQuestion;
        _selectedAnswerId = null;
        _questionIndex++;
      });
      _animationController.reset();
      _animationController.forward();
    }
  }

  void _handleProceedToDashboard() {
    // Navigate directly to dashboard - don't check onboarding status
    // The risk profile is already saved, so user should be able to access dashboard
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) => const MainNavigation(),
      ),
      (route) => false, // Remove all previous routes
    );
  }

  void _handleViewPortfolio() {
    if (_result == null) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            PortfolioBuilderScreen(riskProfile: _result!),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeThroughTransition(
            animation: animation,
            secondaryAnimation: secondaryAnimation,
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _questionIndex == 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  }
                },
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenPadding,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.lg),

                // Progress indicator
                Row(
                  children: List.generate(7, (index) {
                    return Expanded(
                      child: Container(
                        margin: EdgeInsets.only(
                          right: index < 6 ? AppSpacing.xs : 0,
                        ),
                        height: 4,
                        decoration: BoxDecoration(
                          color: index <= _questionIndex
                              ? (isDark ? AppColors.gold : AppColors.charcoal)
                              : (isDark
                                  ? AppColors.darkBorder
                                  : AppColors.borderLight),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: AppSpacing.xxl),

                // AI Advisor Avatar/Icon
                Center(
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: (isDark ? AppColors.gold : AppColors.charcoal)
                          .withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.auto_awesome,
                      size: 40,
                      color: isDark ? AppColors.gold : AppColors.charcoal,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Content based on state
                if (_isCalculating)
                  _buildCalculatingView(isDark)
                else if (_result != null)
                  _buildResultView(_result!, isDark)
                else if (_currentQuestion != null)
                  _buildQuestionView(_currentQuestion!, isDark),

                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionView(RiskQuestion question, bool isDark) {
    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Question (serif headline)
              Text(
                question.question,
                style: AppTypography.displaySmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Answer options
              ...question.answers.map((answer) {
                final isSelected = _selectedAnswerId == answer.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: OriginButton(
                    text: answer.text,
                    onPressed: () => _handleAnswerSelected(answer),
                    isOutlined: !isSelected,
                    backgroundColor: isSelected
                        ? (isDark ? AppColors.gold : AppColors.charcoal)
                        : null,
                    textColor: isSelected
                        ? (isDark ? AppColors.charcoal : AppColors.white)
                        : null,
                  ),
                );
              }),

              const SizedBox(height: AppSpacing.xl),

              // Continue button
              if (_selectedAnswerId != null)
                OriginButton(
                  text: 'Continue',
                  onPressed: _handleContinue,
                )
              else
                OriginButton(
                  text: 'Select an option to continue',
                  onPressed: null,
                  isOutlined: true,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCalculatingView(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Analyzing your responses...',
          style: AppTypography.displaySmall.copyWith(
            color: isDark
                ? AppColors.darkTextPrimary
                : AppColors.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xl),
        Center(
          child: CircularProgressIndicator(
            color: isDark ? AppColors.gold : AppColors.charcoal,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Our AI is calculating your multi-dimensional risk profile',
          style: AppTypography.bodyMedium.copyWith(
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildResultView(RiskProfile profile, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Result headline
        Text(
          'Your Risk Profile',
          style: AppTypography.displaySmall.copyWith(
            color: isDark
                ? AppColors.darkTextPrimary
                : AppColors.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xl),

        // Risk category card
        Container(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          decoration: BoxDecoration(
            color: (isDark ? AppColors.darkSurface : AppColors.white)
                .withOpacity(0.98),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.borderLight,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withOpacity(0.3)
                    : Colors.black.withOpacity(0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
                spreadRadius: 0,
              ),
            ],
          ),
          child: Column(
            children: [
              // Risk Category
              Text(
                profile.riskCategory,
                style: AppTypography.displayMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              // Risk Score
              Text(
                'Risk Score: ${(profile.overallRiskScore * 100).toStringAsFixed(0)}%',
                style: AppTypography.bodyLarge.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Detected biases
              if (profile.detectedBiases.isNotEmpty) ...[
                Text(
                  'Detected Behavioral Patterns:',
                  style: AppTypography.titleSmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ...profile.detectedBiases.map((bias) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: isDark ? AppColors.gold : AppColors.charcoal,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              bias,
                              style: AppTypography.bodyMedium.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
                const SizedBox(height: AppSpacing.lg),
              ],

              // Recommendation
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.gold : AppColors.charcoal)
                      .withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      'Our Recommendation',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      profile.personalizedRecommendation,
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.xl),

        // Action buttons
        OriginButton(
          text: 'Proceed to Dashboard',
          onPressed: _handleProceedToDashboard,
        ),
        const SizedBox(height: AppSpacing.md),
        OriginButton(
          text: 'Build My Portfolio',
          onPressed: _handleViewPortfolio,
          isOutlined: true,
        ),
      ],
    );
  }
}

