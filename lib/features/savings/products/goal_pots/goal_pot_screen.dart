import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../widgets/progress_ring.dart';
import '../../../../widgets/origin_card.dart';
import '../../widgets/action_icon_button.dart';
import '../../widgets/product_icon.dart';
import '../../models/savings_product.dart';
import '../../services/savings_wallet_service.dart';
import '../../products/goal_pots/goal_pot_service.dart';
import '../../../portfolio/services/virtual_wallet_service.dart';
import 'package:intl/intl.dart';

/// Goal Pot Screen - Visual Progress Tracking
/// Large progress ring, minimal text, visual timeline
class GoalPotScreen extends StatefulWidget {
  final String goalId;

  const GoalPotScreen({
    super.key,
    required this.goalId,
  });

  @override
  State<GoalPotScreen> createState() => _GoalPotScreenScreenState();
}

class _GoalPotScreenScreenState extends State<GoalPotScreen> {
  final GoalPotService _goalPotService = GoalPotService(
    SavingsWalletService(VirtualWalletService()),
  );
  
  GoalPotProduct? _goalPot;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final goalPot = await _goalPotService.getGoalPot(widget.goalId);
      setState(() {
        _goalPot = goalPot;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_goalPot == null && !_isLoading) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: const Center(child: Text('Goal not found')),
      );
    }

    final goalPot = _goalPot!;
    final progress = goalPot.progress;
    final summary = goalPot.getSummary();

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          goalPot.goalName,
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
                    // Large Progress Ring
                    Center(
                      child: ProgressRing(
                        progress: progress,
                        size: 250,
                        progressColor: summary.color,
                        centerChild: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ProductIcon(
                              type: summary.type,
                              size: 48,
                              showBackground: false,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              '${(progress * 100).toStringAsFixed(0)}%',
                              style: AppTypography.displaySmall.copyWith(
                                color: summary.color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Balance & Target
                    OriginCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              Text(
                                'Saved',
                                style: AppTypography.labelMedium.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '₦${NumberFormat('#,##0').format(goalPot.balance)}',
                                style: AppTypography.titleLarge.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.borderLight,
                          ),
                          Column(
                            children: [
                              Text(
                                'Target',
                                style: AppTypography.labelMedium.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '₦${NumberFormat('#,##0').format(goalPot.targetAmount)}',
                                style: AppTypography.titleLarge.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Quick Actions
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ActionIconButton(
                          icon: Icons.add_rounded,
                          color: AppColors.success,
                          onTap: () => _showDepositDialog(),
                          size: 80,
                        ),
                        ActionIconButton(
                          icon: Icons.calendar_today_rounded,
                          color: AppColors.gold,
                          onTap: () => _showScheduleDialog(),
                          size: 80,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  void _showDepositDialog() {
    // TODO: Show deposit dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Deposit feature coming soon')),
    );
  }

  void _showScheduleDialog() {
    // TODO: Show schedule dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Schedule feature coming soon')),
    );
  }
}

