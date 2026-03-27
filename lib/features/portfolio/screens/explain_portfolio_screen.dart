import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/asset_allocation_donut_chart.dart';
import '../../xai/services/ai_explanation_service.dart';
import '../models/portfolio_allocation.dart';
import '../models/portfolio_holding.dart';
import '../services/portfolio_service.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../../risk_profiling/services/risk_profile_repository.dart';
import '../../../core/providers/portfolio_provider.dart';

/// Explain Portfolio Screen
/// Shows AI-generated 3-paragraph narrative, teachable moment, and quiz
class ExplainPortfolioScreen extends StatefulWidget {
  final String? portfolioId;

  const ExplainPortfolioScreen({
    super.key,
    this.portfolioId,
  });

  @override
  State<ExplainPortfolioScreen> createState() => _ExplainPortfolioScreenState();
}

class _ExplainPortfolioScreenState extends State<ExplainPortfolioScreen> {
  final AIExplanationService _aiService = AIExplanationService();
  final RiskProfileRepository _riskProfileRepository = RiskProfileRepository();
  
  bool _isLoading = true;
  String? _narrative;
  String? _teachableMoment;
  String? _quizQuestion;
  List<String>? _quizOptions;
  String? _quizAnswer;
  String? _selectedQuizAnswer;
  PortfolioRecommendation? _portfolio;
  RiskProfile? _riskProfile;

  @override
  void initState() {
    super.initState();
    _loadPortfolioExplanation();
  }

  Future<void> _loadPortfolioExplanation() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load risk profile
      final riskProfile = await _riskProfileRepository.getCurrentRiskProfile();
      
      // Get portfolio from provider or create a mock recommendation
      final portfolioProvider = Provider.of<PortfolioProvider>(context, listen: false);
      final portfolioSummary = portfolioProvider.currentPortfolio;
      
      // Convert PortfolioSummary to PortfolioRecommendation
      PortfolioRecommendation? portfolioRec;
      if (portfolioSummary != null) {
        // Create recommendation from current portfolio
        final allocations = portfolioSummary.holdings.map((holding) {
          return PortfolioAllocation(
            assetClass: holding.type,
            percentage: holding.allocation,
            description: '${holding.name} allocation',
            icon: 'stock',
          );
        }).toList();
        
        portfolioRec = PortfolioRecommendation(
          riskCategory: riskProfile?.riskCategory ?? 'Moderate',
          allocations: allocations,
          rationale: 'Portfolio based on your current holdings',
          expectedReturn: 8.0, // Default
          expectedVolatility: 12.0, // Default
        );
      } else {
        // Create a default recommendation if no portfolio exists
        portfolioRec = PortfolioRecommendation(
          riskCategory: riskProfile?.riskCategory ?? 'Moderate',
          allocations: [
            const PortfolioAllocation(
              assetClass: 'Equities',
              percentage: 50,
              description: 'Stock allocation',
              icon: 'stock',
            ),
            const PortfolioAllocation(
              assetClass: 'Bonds',
              percentage: 30,
              description: 'Bond allocation',
              icon: 'bond',
            ),
            const PortfolioAllocation(
              assetClass: 'Money Market',
              percentage: 20,
              description: 'Cash allocation',
              icon: 'cash',
            ),
          ],
          rationale: 'Balanced portfolio allocation',
          expectedReturn: 8.0,
          expectedVolatility: 12.0,
        );
      }

      if (riskProfile == null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Risk profile not found. Please complete risk profiling first.')),
          );
        }
        return;
      }

      _portfolio = portfolioRec;
      _riskProfile = riskProfile;

      // Generate AI explanation
      final explanation = await _aiService.generatePortfolioExplanation(
        riskProfile: riskProfile,
        portfolio: portfolioRec!,
      );

      // Generate teachable moment
      final teachable = await _aiService.generateTeachableMoment(
        portfolio: portfolioRec!,
        riskProfile: riskProfile,
      );

      // Generate quiz question
      final quiz = await _aiService.generateQuizQuestion(
        portfolio: portfolioRec!,
        riskProfile: riskProfile,
      );

      if (mounted) {
        setState(() {
          _narrative = explanation;
          _teachableMoment = teachable['content'] as String?;
          _quizQuestion = quiz['question'] as String?;
          _quizOptions = (quiz['options'] as List?)?.cast<String>();
          _quizAnswer = quiz['answer'] as String?;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading portfolio explanation: $e');
      if (mounted) {
        // Fallback mock content
        setState(() {
          _narrative = 'Your mix spreads risk: stocks for growth, bonds for stability, and cash for liquidity.';
          _teachableMoment = 'Diversifying across asset types smooths returns and reduces drawdowns.';
          _quizQuestion = 'Why keep some bonds in a growth portfolio?';
          _quizOptions = const [
            'To lower volatility and cushion drops',
            'To maximize upside',
            'To remove all risk',
          ];
          _quizAnswer = 'To lower volatility and cushion drops';
          _isLoading = false;
        });
      }
    }
  }

  void _handleApplySuggestion() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Suggestion applied!')),
    );
    Navigator.of(context).pop();
  }

  void _handleQuizAnswer(String answer) {
    setState(() {
      _selectedQuizAnswer = answer;
    });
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
        title: Text(
          'Explain My Portfolio',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Visual Portfolio Breakdown
                    if (_portfolio != null) ...[
                      // Allocation Chart
                      OriginCard(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        child: Column(
                          children: [
                            Text(
                              'Allocation',
                              style: AppTypography.titleLarge.copyWith(
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AssetAllocationDonutChart(
                              allocations: _portfolio!.allocations.map((alloc) {
                                return AssetAllocationData(
                                  assetClass: alloc.assetClass,
                                  percentage: alloc.percentage,
                                  value: 0, // Not needed for display
                                  color: _getAllocationColor(alloc.assetClass),
                                );
                              }).toList(),
                              size: 220,
                              showLegend: true,
                              showCenterText: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Key Metrics Grid
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        mainAxisSpacing: AppSpacing.md,
                        crossAxisSpacing: AppSpacing.md,
                        childAspectRatio: 1.4,
                        children: [
                          _buildMetricCard(isDark, 'Expected Return', '${_portfolio!.expectedReturn.toStringAsFixed(1)}%', Icons.trending_up, AppColors.success),
                          _buildMetricCard(isDark, 'Volatility', '${_portfolio!.expectedVolatility.toStringAsFixed(1)}%', Icons.show_chart, AppColors.warning),
                          _buildMetricCard(isDark, 'Risk Level', _portfolio!.riskCategory, Icons.shield_outlined, AppColors.brandPrimary),
                          _buildMetricCard(isDark, 'Asset Classes', '${_portfolio!.allocations.length}', Icons.pie_chart, AppColors.brandMint),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxl),

                      // Allocation Breakdown (Visual List)
                      Text(
                        'Breakdown',
                        style: AppTypography.titleLarge.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ..._portfolio!.allocations.map((alloc) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: OriginCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: _getAllocationColor(alloc.assetClass),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Text(
                                    alloc.assetClass,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${alloc.percentage.toStringAsFixed(1)}%',
                                  style: AppTypography.titleMedium.copyWith(
                                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: AppSpacing.xxl),
                    ],

                    // Visual Key Insight - Minimal
                    if (_teachableMoment != null) ...[
                      OriginCard(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.brandPrimary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.lightbulb_outline,
                                color: AppColors.brandPrimary,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: Text(
                                _teachableMoment!.split('.').first, // First sentence only
                                style: AppTypography.labelMedium.copyWith(
                                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                    ],

                    // Quiz Question
                    if (_quizQuestion != null && _quizOptions != null) ...[
                      Row(
                        children: [
                          Icon(
                            Icons.quiz_outlined,
                            color: isDark ? AppColors.gold : AppColors.charcoal,
                            size: 24,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            'Test Your Knowledge',
                            style: AppTypography.titleLarge.copyWith(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      OriginCard(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _quizQuestion!,
                              style: AppTypography.titleMedium.copyWith(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            ..._quizOptions!.map((option) {
                              final isSelected = _selectedQuizAnswer == option;
                              final isCorrect = option == _quizAnswer;
                              final showResult = _selectedQuizAnswer != null;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                                child: GestureDetector(
                                  onTap: showResult ? null : () => _handleQuizAnswer(option),
                                  child: Container(
                                    padding: const EdgeInsets.all(AppSpacing.md),
                                    decoration: BoxDecoration(
                                      color: showResult
                                          ? (isCorrect
                                              ? AppColors.success.withOpacity(0.1)
                                              : (isSelected
                                                  ? AppColors.error.withOpacity(0.1)
                                                  : (isDark
                                                      ? AppColors.darkSurface
                                                      : AppColors.white)))
                                          : (isSelected
                                              ? AppColors.gold.withOpacity(0.2)
                                              : (isDark
                                                  ? AppColors.darkSurface
                                                  : AppColors.white)),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: showResult
                                            ? (isCorrect
                                                ? AppColors.success
                                                : (isSelected
                                                    ? AppColors.error
                                                    : (isDark
                                                        ? AppColors.darkBorder
                                                        : AppColors.borderLight)))
                                            : (isSelected
                                                ? AppColors.gold
                                                : (isDark
                                                    ? AppColors.darkBorder
                                                    : AppColors.borderLight)),
                                        width: isSelected || showResult ? 2 : 1,
                                      ),
                                    ),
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
                                        if (showResult && isCorrect)
                                          const Icon(
                                            Icons.check_circle,
                                            color: AppColors.success,
                                            size: 20,
                                          )
                                        else if (showResult && isSelected && !isCorrect)
                                          const Icon(
                                            Icons.cancel,
                                            color: AppColors.error,
                                            size: 20,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                            if (_selectedQuizAnswer != null && _quizAnswer != null) ...[
                              const SizedBox(height: AppSpacing.md),
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: _selectedQuizAnswer == _quizAnswer
                                      ? AppColors.success.withOpacity(0.1)
                                      : AppColors.error.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _selectedQuizAnswer == _quizAnswer
                                          ? Icons.check_circle
                                          : Icons.cancel,
                                      color: _selectedQuizAnswer == _quizAnswer
                                          ? AppColors.success
                                          : AppColors.error,
                                      size: 20,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        _selectedQuizAnswer == _quizAnswer
                                            ? 'Correct! Well done.'
                                            : 'Not quite. The correct answer is: $_quizAnswer',
                                        style: AppTypography.bodyMedium.copyWith(
                                          color: _selectedQuizAnswer == _quizAnswer
                                              ? AppColors.success
                                              : AppColors.error,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                    ],

                    // Apply Suggestion Button
                    OriginButton(
                      text: 'Apply Suggestion',
                      onPressed: _handleApplySuggestion,
                      backgroundColor: AppColors.gold,
                      textColor: AppColors.charcoal,
                      isFullWidth: true,
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildMetricCard(bool isDark, String title, String value, IconData icon, Color color) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const Spacer(),
          Text(
            value,
            style: AppTypography.headlineSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: AppTypography.labelSmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Color _getAllocationColor(String assetClass) {
    switch (assetClass.toLowerCase()) {
      case 'equities':
      case 'stocks':
        return AppColors.brandPrimary;
      case 'bonds':
      case 'fixed income':
        return AppColors.brandMint;
      case 'money market':
      case 'cash':
        return AppColors.brandAmber;
      case 'real estate':
        return AppColors.brandCoral;
      case 'commodities':
        return AppColors.brandLilac;
      default:
        return AppColors.textSecondary;
    }
  }
}

