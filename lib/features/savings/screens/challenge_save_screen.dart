import 'package:flutter/material.dart' hide Badge;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/providers/savings_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../models/savings_product.dart';
import '../products/challenge_save/challenge_save_service.dart';
import '../services/savings_wallet_service.dart';
import '../products/flexisave/flexisave_service.dart';

/// Challenge Save Screen
/// Gamified savings with challenges, streaks, and badges
class ChallengeSaveScreen extends StatefulWidget {
  const ChallengeSaveScreen({super.key});

  @override
  State<ChallengeSaveScreen> createState() => _ChallengeSaveScreenState();
}

class _ChallengeSaveScreenState extends State<ChallengeSaveScreen> {
  final ChallengeSaveService _challengeService = ChallengeSaveService(
    ServiceLocator().savingsWalletService,
    FlexiSaveService(ServiceLocator().savingsWalletService),
  );
  Challenge? _activeChallenge;
  int _currentStreak = 0;
  List<Badge> _badges = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadChallengeData();
  }

  Future<void> _loadChallengeData() async {
    setState(() => _isLoading = true);
    try {
      final activeChallenge = await _challengeService.getActiveChallenge();
      final streak = await _challengeService.getCurrentStreak();
      final badges = await _challengeService.getBadges();
      setState(() {
        _activeChallenge = activeChallenge;
        _currentStreak = streak;
        _badges = badges;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _startChallenge(Challenge challenge) async {
    try {
      await _challengeService.startChallenge(challenge);
      await _loadChallengeData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Started: ${challenge.name}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error starting challenge: $e')),
        );
      }
    }
  }

  Future<void> _recordContribution(double amount) async {
    try {
      await _challengeService.recordContribution(amount);
      await _loadChallengeData();
      final provider = Provider.of<SavingsProvider>(context, listen: false);
      await provider.loadProducts(forceRefresh: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Contribution recorded! 🔥')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error recording contribution: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormatter = NumberFormat.currency(symbol: '₦', decimalDigits: 0);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Challenge Save',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadChallengeData,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Streak Card
                      _buildStreakCard(isDark),
                      const SizedBox(height: AppSpacing.lg),

                      // Badges
                      if (_badges.isNotEmpty) ...[
                        _buildBadgesSection(_badges, isDark),
                        const SizedBox(height: AppSpacing.lg),
                      ],

                      // Active Challenge
                      if (_activeChallenge != null)
                        _buildActiveChallenge(_activeChallenge!, isDark, currencyFormatter)
                      else
                        _buildChallengeSelector(isDark),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildStreakCard(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '🔥',
                style: const TextStyle(fontSize: 48),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Streak',
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '$_currentStreak days',
                    style: AppTypography.displayMedium.copyWith(
                      color: AppColors.gold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            _currentStreak >= 30
                ? '🔥 Month Master! Keep it up!'
                : _currentStreak >= 7
                    ? '💪 Week Warrior! You\'re on fire!'
                    : _currentStreak > 0
                        ? 'Keep going! Every day counts!'
                        : 'Start your streak today!',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBadgesSection(List<Badge> badges, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Badges Earned',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: badges.map((badge) => OriginCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    Text(
                      badge.icon,
                      style: const TextStyle(fontSize: 32),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      badge.name,
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      badge.description,
                      style: AppTypography.labelSmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )).toList(),
        ),
      ],
    );
  }

  Widget _buildActiveChallenge(
    Challenge challenge,
    bool isDark,
    NumberFormat currencyFormatter,
  ) {
    final startDate = DateTime.now(); // Would come from metadata
    final daysElapsed = DateTime.now().difference(startDate).inDays;
    final progress = challenge.durationDays > 0
        ? (daysElapsed / challenge.durationDays).clamp(0.0, 1.0)
        : 0.0;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                challenge.icon,
                style: const TextStyle(fontSize: 32),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge.name,
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      challenge.description,
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Progress
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Progress',
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${(progress * 100).toStringAsFixed(0)}%',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.brandPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              LinearProgressIndicator(
                value: progress,
                backgroundColor: isDark
                    ? AppColors.darkSurface
                    : AppColors.neutral100,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.brandPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Day $daysElapsed of ${challenge.durationDays}',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          OriginButton(
            text: 'Record Today\'s Contribution',
            icon: Icons.add_circle_outline,
            onPressed: () => _showContributionDialog(challenge),
            isFullWidth: true,
            backgroundColor: AppColors.brandPrimary,
            textColor: Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildChallengeSelector(bool isDark) {
    final availableChallenges = _challengeService.getAvailableChallenges();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Available Challenges',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...availableChallenges.map((challenge) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                onTap: () => _startChallenge(challenge),
                child: Row(
                  children: [
                    Text(
                      challenge.icon,
                      style: const TextStyle(fontSize: 32),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            challenge.name,
                            style: AppTypography.titleSmall.copyWith(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            challenge.description,
                            style: AppTypography.bodySmall,
                          ),
                          if (challenge.targetAmount > 0)
                            Text(
                              'Target: ${NumberFormat.currency(symbol: '₦', decimalDigits: 0).format(challenge.targetAmount)}',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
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

  Future<void> _showContributionDialog(Challenge challenge) async {
    final amountController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        title: Text(
          'Record Contribution',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        content: OriginInputField(
          controller: amountController,
          label: 'Amount',
          hint: 'Enter contribution amount',
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text);
              if (amount != null && amount > 0) {
                Navigator.of(context).pop();
                await _recordContribution(amount);
              }
            },
            child: Text(
              'Record',
              style: TextStyle(color: AppColors.brandPrimary),
            ),
          ),
        ],
      ),
    );
    amountController.dispose();
  }
}
