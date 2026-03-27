import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_card.dart';
import '../../portfolio/services/virtual_wallet_service.dart';
import '../../risk_profiling/screens/risk_profiling_chat_screen.dart';
import '../widgets/onboarding_step_frame.dart';

/// Starting Capital Selection Screen
/// Allows users to choose their initial virtual capital (₦10k, ₦50k, ₦100k, etc.)
/// Inspired by Investopedia simulator - users start with virtual money
class StartingCapitalScreen extends StatefulWidget {
  const StartingCapitalScreen({super.key});

  @override
  State<StartingCapitalScreen> createState() => _StartingCapitalScreenState();
}

class _StartingCapitalScreenState extends State<StartingCapitalScreen> {
  double? _selectedCapital;
  final List<double> _capitalOptions = [10000, 50000, 100000, 250000, 500000];
  final VirtualWalletService _walletService = VirtualWalletService();
  bool _isLoading = false;

  Future<void> _initializeWallet() async {
    if (_selectedCapital == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Initialize wallet (now resilient to Firestore failures)
      await _walletService.getOrCreateWallet(
        startingCapital: _selectedCapital!,
      );
      
      if (mounted) {
        // After wallet initialization, navigate to Risk Profiling
        // Pass starting capital to influence risk assessment
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => RiskProfilingChatScreen(
              startingCapital: _selectedCapital!,
            ),
          ),
        );
      }
    } catch (e) {
      // Even if there's an error, try to continue with local wallet
      debugPrint('⚠️ Wallet initialization error (but continuing): $e');
      
      if (mounted) {
        // Try to navigate anyway - wallet service should have created local wallet
        // Only show error if it's not a Firestore availability issue
        if (!e.toString().contains('unavailable') && 
            !e.toString().contains('timeout')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Wallet initialized locally. Will sync when online.'),
              backgroundColor: AppColors.warning,
              duration: const Duration(seconds: 3),
            ),
          );
        }
        
        // Navigate to Risk Profiling even if Firestore is down
        // Pass starting capital to influence risk assessment
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => RiskProfilingChatScreen(
              startingCapital: _selectedCapital!,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral50,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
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
                currentStep: 7,
                totalSteps: 7,
                title: 'Choose your starting stack',
                subtitle:
                    'Pick how much virtual capital Bee should manage in practice mode. You can reset this anytime.',
                heroIcon: Icons.savings_outlined,
                personaMessage:
                    'I recommend starting with a number that feels meaningful enough to respect, yet safe enough to experiment with. Ready when you are.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildCoachCard(isDark),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Select a starting balance',
                      style: AppTypography.headlineSmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'We’ll initialize your virtual wallet with this amount so you can experience the full product with real context.',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ..._capitalOptions.map(
                      (amount) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _CapitalOptionTile(
                          amount: amount,
                          isSelected: _selectedCapital == amount,
                          isDark: isDark,
                          onTap: () =>
                              setState(() => _selectedCapital = amount),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    OriginCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      backgroundColor:
                          isDark ? AppColors.darkSurface : AppColors.surfaceMuted,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.xs),
                            decoration: BoxDecoration(
                              color: (isDark
                                      ? AppColors.brandMint
                                      : AppColors.brandPrimary)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.lock_open_rounded,
                              color: isDark
                                  ? AppColors.brandMint
                                  : AppColors.brandPrimary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Switch anytime',
                                  style: AppTypography.titleSmall.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Reset your mock capital or top up when you graduate to the next tier.',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    OriginButton(
                      text: 'Launch my practice fund',
                      onPressed: _selectedCapital == null || _isLoading
                          ? null
                          : _initializeWallet,
                      isFullWidth: true,
                      isLoading: _isLoading,
                      backgroundColor: _selectedCapital == null
                          ? AppColors.neutral400
                          : AppColors.brandPrimary,
                      textColor: AppColors.neutral0,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: _selectedCapital == null || _isLoading
                          ? null
                          : _initializeWallet,
                      child: Text(
                        'Maybe later',
                        style: AppTypography.labelMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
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

  Widget _buildCoachCard(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      backgroundColor: isDark ? AppColors.darkSurfaceElevated : AppColors.neutral0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Practice mode tips',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Choose a virtual balance that feels meaningful enough to pay attention to, but safe enough to learn. We will personalize your plan right after this step.',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _CoachHabitPill(
                  icon: Icons.repeat,
                title: 'Stay consistent',
                subtitle: 'Treat practice deposits like real money',
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _CoachHabitPill(
                  icon: Icons.auto_awesome,
                title: 'Diversify early',
                subtitle: 'Mix assets so you feel comfortable scaling up',
                  isDark: isDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CapitalOptionTile extends StatelessWidget {
  final double amount;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _CapitalOptionTile({
    required this.amount,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  String get _label {
    switch (amount.toInt()) {
      case 10000:
        return 'Starter · build consistency';
      case 50000:
        return 'Recommended · steady balance';
      case 100000:
        return 'Advanced · more flexibility';
      case 250000:
        return 'Serious mode · bold growth';
      case 500000:
        return 'Proving ground · elite focus';
      default:
        return 'Custom tier';
    }
  }

  double get _progress => (amount / 500000).clamp(0.1, 1.0);

  @override
  Widget build(BuildContext context) {
    final Color accent =
        isSelected ? (isDark ? AppColors.brandMint : AppColors.brandPrimary) : AppColors.borderLight;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: OriginCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        backgroundColor: isSelected
            ? (isDark ? AppColors.darkSurface : AppColors.neutral0)
            : (isDark ? AppColors.darkSurface : AppColors.surfaceHigh),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: accent, width: 2),
                    color: isSelected ? accent : Colors.transparent,
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    '₦${NumberFormat('#,##0').format(amount)}',
                    style: AppTypography.titleLarge.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                ),
                if (isSelected)
                  Container(
                     padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Coach pick',
                      style: AppTypography.labelSmall.copyWith(color: accent),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _label,
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: _progress,
                minHeight: 8,
                backgroundColor:
                    (isDark ? AppColors.darkBorder : AppColors.borderLight).withValues(alpha: 0.4),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoachHabitPill extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDark;

  const _CoachHabitPill({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: isDark ? AppColors.darkSurface : AppColors.surfaceMuted,
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.borderLight),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color:
                  (isDark ? AppColors.brandMint : AppColors.brandPrimary).withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.labelMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

