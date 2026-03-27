import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_input_field.dart';
import '../../budget/models/budget_archetype.dart';
import '../../budget/services/budget_archetype_service.dart';
import '../../portfolio/screens/portfolio_builder_screen.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../widgets/onboarding_step_frame.dart';

/// Budget Archetype Screen
/// AI-powered classification of user's financial persona for budget customization
class BudgetArchetypeScreen extends StatefulWidget {
  final RiskProfile? riskProfile;
  
  const BudgetArchetypeScreen({super.key, this.riskProfile});

  @override
  State<BudgetArchetypeScreen> createState() => _BudgetArchetypeScreenState();
}

class _BudgetArchetypeScreenState extends State<BudgetArchetypeScreen> {
  final BudgetArchetypeService _archetypeService = BudgetArchetypeService();
  final PageController _pageController = PageController();
  int _currentQuestionIndex = 0;
  bool _isClassifying = false;
  BudgetArchetype? _classifiedArchetype;

  final List<ArchetypeQuestion> _questions = [
    ArchetypeQuestion(
      question: 'How would you describe your income?',
      options: [
        'Fixed salary - same amount every month',
        'Variable - changes month to month',
        'Mixed - salary plus side income',
        'Irregular - freelancing or gig work',
      ],
    ),
    ArchetypeQuestion(
      question: 'How many recurring obligations do you have?',
      options: [
        'Few (1-2) - mostly essentials',
        'Some (3-5) - essentials plus a few extras',
        'Many (6+) - family support, multiple commitments',
        'Varies - depends on the month',
      ],
    ),
    ArchetypeQuestion(
      question: 'How do you prefer to budget?',
      options: [
        'Strict categories - I like clear limits',
        'Flexible - I need room to adjust',
        'Protected essentials - lock important items',
        'Adaptive - changes with my income',
      ],
    ),
  ];

  final List<String> _responses = [];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _classifyArchetype() async {
    if (_responses.length < _questions.length) return;

    setState(() => _isClassifying = true);

    try {
      final archetype = await _archetypeService.classifyArchetype(
        responses: _responses,
      );

      if (mounted) {
        setState(() {
          _classifiedArchetype = archetype;
          _isClassifying = false;
        });

        // Show result and navigate
        _showResultAndNavigate(archetype);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isClassifying = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error classifying archetype: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showResultAndNavigate(BudgetArchetype archetype) {
    final config = BudgetArchetypeConfig.getConfig(archetype);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkSurface
            : AppColors.neutral0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: Text(
          'Your Budget Profile',
          style: AppTypography.titleLarge,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              config.icon,
              style: const TextStyle(fontSize: 48),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              config.description,
              style: AppTypography.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            OriginButton(
              text: 'Continue',
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (context) => PortfolioBuilderScreen(
                          riskProfile: widget.riskProfile ?? RiskProfile(
                            userId: null,
                            overallRiskScore: 0.5,
                            dimensionScores: {},
                            riskCategory: 'Moderate',
                            detectedBiases: [],
                            personalizedRecommendation: '',
                          ),
                    ),
                  ),
                );
              },
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  void _selectOption(String option) {
    setState(() {
      if (_currentQuestionIndex < _responses.length) {
        _responses[_currentQuestionIndex] = option;
      } else {
        _responses.add(option);
      }
    });

    // Move to next question or classify
    if (_currentQuestionIndex < _questions.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _classifyArchetype();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      body: SafeArea(
        child: _isClassifying
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Analyzing your financial profile...',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                padding: EdgeInsets.only(
                  left: AppSpacing.screenPadding,
                  right: AppSpacing.screenPadding,
                  top: AppSpacing.xl,
                  bottom: AppSpacing.xxl + AppSpacing.buttonHeight,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: OnboardingStepFrame(
                      currentStep: 8,
                      totalSteps: 8,
                      title: 'Tell us about your finances',
                      subtitle:
                          'We\'ll customize your budget experience based on your income and spending patterns.',
                      heroIcon: Icons.account_balance_wallet_outlined,
                      personaMessage:
                          'Understanding your financial situation helps me give you better budget recommendations. This takes just a minute.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: 400,
                            child: PageView.builder(
                              controller: _pageController,
                              onPageChanged: (index) {
                                setState(() => _currentQuestionIndex = index);
                              },
                              itemCount: _questions.length,
                              itemBuilder: (context, index) {
                                final question = _questions[index];
                                return _buildQuestion(question, isDark, index);
                              },
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              _questions.length,
                              (index) => Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xs,
                                ),
                                width: index == _currentQuestionIndex ? 24 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: index == _currentQuestionIndex
                                      ? (isDark
                                          ? AppColors.gold
                                          : AppColors.charcoal)
                                      : (isDark
                                          ? AppColors.darkBorder
                                          : AppColors.borderLight),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildQuestion(ArchetypeQuestion question, bool isDark, int index) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          question.question,
          style: AppTypography.headlineSmall.copyWith(
            color: isDark
                ? AppColors.darkTextPrimary
                : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ...question.options.map((option) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: OriginCard(
                onTap: () => _selectOption(option),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        option,
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }
}

class ArchetypeQuestion {
  final String question;
  final List<String> options;

  ArchetypeQuestion({
    required this.question,
    required this.options,
  });
}
