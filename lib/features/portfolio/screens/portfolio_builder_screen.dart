import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'dart:math' as math;
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../../risk_profiling/services/risk_profile_repository.dart';
import '../models/portfolio_allocation.dart';
import '../services/portfolio_service.dart';
import '../../xai/screens/xai_dashboard_screen.dart';
import '../../stress_testing/screens/stress_test_screen.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/portfolio_provider.dart';
import '../../navigation/main_navigation.dart';
import '../services/virtual_wallet_service.dart';

/// Portfolio Builder Screen
/// Shows AI-optimized portfolio recommendations based on risk profile
class PortfolioBuilderScreen extends StatefulWidget {
  final RiskProfile? riskProfile;
  final bool fromSavingsMilestone;
  final double? milestoneAmount;

  const PortfolioBuilderScreen({
    super.key,
    this.riskProfile,
    this.fromSavingsMilestone = false,
    this.milestoneAmount,
  });

  @override
  State<PortfolioBuilderScreen> createState() => _PortfolioBuilderScreenState();
}

class _PortfolioBuilderScreenState extends State<PortfolioBuilderScreen> {
  PortfolioRecommendation? _recommendation;
  bool _isLoading = true;
  String? _errorMessage;
  final PortfolioService _portfolioService = PortfolioService();
  final RiskProfileRepository _riskProfileRepo = RiskProfileRepository();
  bool _isMockMode = true; // Mock mode by default
  bool _isShariahFiltered = false;
  RiskProfile? _loadedRiskProfile;

  /// Non-null profile for API calls and child screens (web demo may have no Firestore profile).
  RiskProfile get _effectiveRiskProfile {
    return _loadedRiskProfile ??
        widget.riskProfile ??
        RiskProfile(
          overallRiskScore: 0.5,
          riskCategory: 'Moderate',
          dimensionScores: {},
          detectedBiases: [],
          personalizedRecommendation: 'Balanced portfolio recommended',
        );
  }

  @override
  void initState() {
    super.initState();
    _initializeRiskProfile().then((_) {
      _loadRecommendation().then((_) {
        // Auto-create portfolio for demo after recommendation loads
        if (_recommendation != null && mounted && !widget.fromSavingsMilestone) {
          Future.delayed(const Duration(seconds: 1), () {
            if (mounted) {
              _autoCreatePortfolioForDemo();
            }
          });
        }
      });
    });
  }

  Future<void> _initializeRiskProfile() async {
    if (widget.riskProfile != null) {
      _loadedRiskProfile = widget.riskProfile;
      return;
    }
    // Try to load from repository
    try {
      final profile = await _riskProfileRepo.getCurrentRiskProfile();
      if (profile != null) {
        setState(() {
          _loadedRiskProfile = profile;
        });
      } else {
        // Create default moderate profile if none exists
        _loadedRiskProfile = RiskProfile(
          overallRiskScore: 0.5,
          riskCategory: 'Moderate',
          dimensionScores: {},
          detectedBiases: [],
          personalizedRecommendation: 'Balanced portfolio recommended',
        );
      }
    } catch (e) {
      // Create default moderate profile on error
      _loadedRiskProfile = RiskProfile(
        overallRiskScore: 0.5,
        riskCategory: 'Moderate',
        dimensionScores: {},
        detectedBiases: [],
        personalizedRecommendation: 'Balanced portfolio recommended',
      );
    }
  }
  
  /// Auto-create portfolio for demo presentation
  Future<void> _autoCreatePortfolioForDemo() async {
    if (_recommendation == null) return;
    
    try {
      final portfolioProvider = context.read<PortfolioProvider>();
      final walletService = VirtualWalletService();
      final wallet = await walletService.getOrCreateWallet();
      final initialInvestment = wallet.availableCash > 100000 
          ? wallet.availableCash * 0.9 
          : 2000000.0; // Default ₦2M
      
      await portfolioProvider.createPortfolio(
        recommendation: _recommendation!,
        initialInvestment: initialInvestment,
      );
      
      // Navigate to portfolio after creation
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const MainNavigation(initialIndex: 1),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      debugPrint('Auto-create portfolio failed: $e');
      // User can still manually create
    }
  }

  Future<void> _loadRecommendation() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Get user ID from auth provider
      final userId = Provider.of<AuthProvider>(context, listen: false).userId;
      
      final riskProfile = _loadedRiskProfile ?? widget.riskProfile;
      if (riskProfile == null) {
        throw Exception('Risk profile is required');
      }
      
      final recommendation = await _portfolioService.generateRecommendation(
        riskProfile,
        userId: userId,
        shariah: _isShariahFiltered,
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException('Portfolio generation timed out');
        },
      );
      
      if (mounted) {
        setState(() {
          _recommendation = recommendation;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        // Fallback to client-side recommendation on error
        try {
          final riskProfile = _loadedRiskProfile ?? widget.riskProfile;
          if (riskProfile == null) {
            throw Exception('Risk profile is required');
          }
          final fallback = await _portfolioService.generateRecommendation(
            riskProfile,
            userId: null, // Force client-side fallback
          );
          setState(() {
            _errorMessage = e.toString().replaceAll('Exception: ', '');
            _isLoading = false;
            _recommendation = fallback;
          });
        } catch (fallbackError) {
          setState(() {
            _errorMessage = 'Failed to generate portfolio: ${e.toString().replaceAll('Exception: ', '')}';
            _isLoading = false;
          });
        }
      }
    }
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
          'Your Portfolio',
          style: AppTypography.titleLarge.copyWith(
            color: isDark
                ? AppColors.darkTextPrimary
                : AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenPadding,
          ),
          child: _isLoading
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          color: AppColors.gold,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Generating your portfolio...',
                          style: AppTypography.bodyMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : _recommendation == null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 64,
                              color: AppColors.error,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              'Failed to generate portfolio',
                              style: AppTypography.titleMedium.copyWith(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                              ),
                            ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                _errorMessage!,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                            const SizedBox(height: AppSpacing.xxl),
                            OriginButton(
                              text: 'Retry',
                              onPressed: _loadRecommendation,
                              backgroundColor: AppColors.gold,
                              textColor: AppColors.charcoal,
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.lg),

              // Summary Card
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              Text(
                      'Ideal Portfolio Based on Your Risk & Goals',
                      style: AppTypography.titleLarge.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                ),
              ),
                    const SizedBox(height: AppSpacing.lg),
                    
                    // Mock vs Live toggle
                    Row(
                      children: [
                        Expanded(
                          child: _buildToggle(
                            label: 'Mock',
                            isSelected: _isMockMode,
                            isDark: isDark,
                            onTap: () {
                              setState(() {
                                _isMockMode = true;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _buildToggle(
                            label: 'Live',
                            isSelected: !_isMockMode,
                            isDark: isDark,
                            onTap: () {
                              setState(() {
                                _isMockMode = false;
                                // Show message that live mode is coming soon
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Live trading mode coming soon! Using mock mode for now.'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                                _isMockMode = true; // Revert to mock
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: AppSpacing.lg),
                    
                    // Shariah filter toggle
                    Row(
                      children: [
              Text(
                          'Shariah Filter',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                ),
              ),
                        const Spacer(),
                        Switch(
                          value: _isShariahFiltered,
                          onChanged: (value) async {
                            setState(() {
                              _isShariahFiltered = value;
                            });
                            // Reload recommendation with Shariah filter
                            if (value) {
                              setState(() {
                                _isLoading = true;
                              });
                              try {
                                final userId = Provider.of<AuthProvider>(context, listen: false).userId;
                                final recommendation = await _portfolioService.generateRecommendation(
                                  _effectiveRiskProfile,
                                  userId: userId,
                                  shariah: true,
                                );
                                setState(() {
                                  _recommendation = recommendation;
                                  _isLoading = false;
                                });
                              } catch (e) {
                                setState(() {
                                  _isLoading = false;
                                  _isShariahFiltered = false; // Revert on error
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Failed to apply Shariah filter: ${e.toString()}'),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                              }
                            } else {
                              // Reload without filter
                              _loadRecommendation();
                            }
                          },
                          activeColor: AppColors.brandPrimary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: AppSpacing.xxl),

              // Portfolio Allocation Card
              OriginCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Asset Breakdown',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    if (_recommendation != null) ...[
                    // Pie Chart Visualization
                    Center(
                      child: SizedBox(
                        width: 200,
                        height: 200,
                        child: CustomPaint(
                          painter: PortfolioPieChartPainter(
                            allocations: _recommendation!.allocations,
                            isDark: isDark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Allocation Details
                    ..._recommendation!.allocations.map((allocation) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _buildAllocationRow(allocation, isDark),
                      );
                    }),

                    const SizedBox(height: AppSpacing.lg),
                    const Divider(),
                    const SizedBox(height: AppSpacing.lg),

                      // Expected Return / Risk Meter
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                    Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                              Text(
                          'Expected Return',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              Text(
                          '${_recommendation!.expectedReturn.toStringAsFixed(1)}%',
                              style: AppTypography.titleMedium.copyWith(
                                color: AppColors.gold,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        // Risk Meter (visual bar)
                        Container(
                          height: 8,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.borderLight,
                        ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: (_recommendation?.expectedVolatility ?? 0.0) / 100,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.success,
                                    AppColors.warning,
                                    AppColors.error,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Risk: ${(_recommendation?.expectedVolatility ?? 0.0).toStringAsFixed(1)}%',
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Rationale Card
              OriginCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 24,
                          color: isDark ? AppColors.gold : AppColors.charcoal,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          'Why This Allocation?',
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (_recommendation != null)
                    Text(
                        _recommendation!.rationale.length > 150
                            ? '${_recommendation!.rationale.substring(0, 150)}...'
                            : _recommendation!.rationale,
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.xxl),

              // Action buttons
              OriginButton(
                text: 'Explain This Portfolio',
                onPressed: _recommendation != null ? () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => XAIDashboardScreen(
                        riskProfile: _effectiveRiskProfile,
                        portfolio: _recommendation!,
                      ),
                    ),
                  );
                } : null,
              ),
              const SizedBox(height: AppSpacing.md),
              OriginButton(
                text: 'Run Stress Test',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => StressTestScreen(
                        riskProfile: _effectiveRiskProfile,
                      ),
                    ),
                  );
                },
                isOutlined: true,
              ),
              const SizedBox(height: AppSpacing.md),
              OriginButton(
                text: 'Create Portfolio',
                onPressed: _isLoading ? null : () async {
                  if (_recommendation == null) return;
                  
                  setState(() {
                    _isLoading = true;
                  });

                  try {
                    final portfolioProvider = context.read<PortfolioProvider>();
                    
                    // Get user's wallet to determine available capital
                    final walletService = VirtualWalletService();
                    final wallet = await walletService.getOrCreateWallet();
                    final availableCapital = wallet.availableCash;
                    
                    // Use available capital or default to ₦1,500,000
                    final initialInvestment = availableCapital > 100000 
                        ? availableCapital * 0.9 // Use 90% of available cash
                        : 1500000.0; // Default: ₦1.5M
                    
                    // Create portfolio - wait for completion
                    await portfolioProvider.createPortfolio(
                      recommendation: _recommendation!,
                      initialInvestment: initialInvestment,
                    );

                    // Check if portfolio was created successfully
                    await Future.delayed(const Duration(milliseconds: 500));
                    final createdPortfolio = portfolioProvider.currentPortfolio;
                    
                    if (context.mounted) {
                      if (createdPortfolio != null) {
                        // Portfolio created successfully - navigate to Portfolio Screen
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Portfolio created successfully!'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                        
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (context) => const MainNavigation(initialIndex: 1), // Go to Portfolio tab
                          ),
                          (route) => false, // Clear all previous routes
                        );
                      } else {
                        // Portfolio creation may have failed or is still processing
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Portfolio creation in progress...'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                        
                        // Navigate anyway - portfolio will appear when ready
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (context) => const MainNavigation(),
                          ),
                          (route) => false,
                        );
                      }
                    }
                  } catch (e) {
                    if (context.mounted) {
                      setState(() {
                        _isLoading = false;
                      });
                      
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to create portfolio: ${e.toString()}'),
                          backgroundColor: AppColors.error,
                          duration: const Duration(seconds: 4),
                        ),
                      );
                    }
                  }
                },
                isLoading: _isLoading,
                backgroundColor: AppColors.brandPrimary,
                textColor: AppColors.neutral0,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAllocationRow(PortfolioAllocation allocation, bool isDark) {
    return _ExpandableAllocationRow(
      allocation: allocation,
      isDark: isDark,
    );
  }

  Widget _buildToggle({
    required String label,
    required bool isSelected,
    required bool isDark,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: AppSpacing.md,
        ),
      decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppColors.gold : AppColors.charcoal)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: isDark
                ? AppColors.darkBorder
                : AppColors.borderLight,
        ),
      ),
        child: Text(
            label,
          textAlign: TextAlign.center,
          style: AppTypography.bodyMedium.copyWith(
            color: isSelected
                ? (isDark ? AppColors.charcoal : Colors.white)
                : (isDark
                  ? AppColors.darkTextSecondary
                    : AppColors.textSecondary),
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
      ),
    );
  }
}

/// Expandable allocation row with holdings details
class _ExpandableAllocationRow extends StatefulWidget {
  final PortfolioAllocation allocation;
  final bool isDark;

  const _ExpandableAllocationRow({
    required this.allocation,
    required this.isDark,
  });

  @override
  State<_ExpandableAllocationRow> createState() =>
      _ExpandableAllocationRowState();
}

class _ExpandableAllocationRowState extends State<_ExpandableAllocationRow> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _isExpanded = !_isExpanded;
            });
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: (widget.isDark ? AppColors.darkSurface : AppColors.white)
                  .withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: widget.isDark
                    ? AppColors.darkBorder
                    : AppColors.borderLight,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                // Icon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: (widget.isDark ? AppColors.gold : AppColors.charcoal)
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      widget.allocation.icon,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),

                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.allocation.assetClass,
                        style: AppTypography.titleSmall.copyWith(
                          color: widget.isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        widget.allocation.description,
                        style: AppTypography.bodySmall.copyWith(
                          color: widget.isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      ),
                      if (widget.allocation.holdings != null)
                        Text(
                          '${widget.allocation.holdings!.length} holdings',
                          style: AppTypography.bodySmall.copyWith(
                            color: widget.isDark
                                ? AppColors.darkTextTertiary
                                : AppColors.textTertiary,
                            fontSize: 10,
                          ),
                        ),
                    ],
                  ),
                ),

                // Percentage & Expand Icon
                Row(
                  children: [
                    Text(
                      '${widget.allocation.percentage.toStringAsFixed(0)}%',
                      style: AppTypography.titleMedium.copyWith(
                        color: widget.isDark
                            ? AppColors.gold
                            : AppColors.charcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      _isExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: widget.isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Expanded Holdings
        if (_isExpanded && widget.allocation.holdings != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: (widget.isDark
                      ? AppColors.darkBackground
                      : AppColors.offWhite)
                  .withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: widget.isDark
                    ? AppColors.darkBorder
                    : AppColors.borderLight,
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Holdings',
                  style: AppTypography.labelMedium.copyWith(
                    color: widget.isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ...widget.allocation.holdings!.map((holding) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    holding.symbol,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: widget.isDark
                                          ? AppColors.darkTextPrimary
                                          : AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.xs,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: (widget.isDark
                                              ? AppColors.gold
                                              : AppColors.charcoal)
                                          .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      holding.type,
                                      style: AppTypography.bodySmall.copyWith(
                                        color: widget.isDark
                                            ? AppColors.darkTextTertiary
                                            : AppColors.textTertiary,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                holding.name,
                                style: AppTypography.bodySmall.copyWith(
                                  color: widget.isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${holding.allocation.toStringAsFixed(1)}%',
                          style: AppTypography.bodyMedium.copyWith(
                            color: widget.isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Custom painter for portfolio pie chart
class PortfolioPieChartPainter extends CustomPainter {
  final List<PortfolioAllocation> allocations;
  final bool isDark;

  PortfolioPieChartPainter({
    required this.allocations,
    required this.isDark,
  });

  final List<Color> _colors = [
    const Color(0xFF6366F1), // Indigo
    const Color(0xFF10B981), // Green
    const Color(0xFFF59E0B), // Amber
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;

    double startAngle = -math.pi / 2; // Start at top

    for (int i = 0; i < allocations.length; i++) {
      final allocation = allocations[i];
      final sweepAngle = (allocation.percentage / 100) * 2 * math.pi;

      final paint = Paint()
        ..color = _colors[i % _colors.length]
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      // Draw border
      final borderPaint = Paint()
        ..color = isDark ? AppColors.darkBackground : AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        borderPaint,
      );

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

