import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/origin_card.dart';
import '../../widgets/action_icon_button.dart';
import '../../widgets/visual_timeline.dart';
import '../../services/savings_wallet_service.dart';
import '../../models/savings_product.dart';
import '../../products/flexisave/flexisave_service.dart';
import '../../../portfolio/services/virtual_wallet_service.dart';
import 'package:intl/intl.dart';

/// FlexiSave Screen - Instant Access Wallet
/// Visual-first: large balance, icon actions, visual timeline
class FlexiSaveScreen extends StatefulWidget {
  const FlexiSaveScreen({super.key});

  @override
  State<FlexiSaveScreen> createState() => _FlexiSaveScreenState();
}

class _FlexiSaveScreenState extends State<FlexiSaveScreen> {
  final FlexiSaveService _flexiSaveService = FlexiSaveService(
    SavingsWalletService(VirtualWalletService()),
  );
  
  FlexiSaveProduct? _account;
  double _balance = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final account = await _flexiSaveService.getOrCreateAccount();
      final balance = await _flexiSaveService.getBalance();
      setState(() {
        _account = account;
        _balance = balance;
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

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'FlexiSave',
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
                    // Large Balance Display
                    OriginCard(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        children: [
                          const Text('💳', style: TextStyle(fontSize: 64)),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            '₦${NumberFormat('#,##0.00').format(_balance)}',
                            style: AppTypography.displayMedium.copyWith(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            '3% APY',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Quick Actions - Icon Buttons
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
                          icon: Icons.remove_rounded,
                          color: AppColors.error,
                          onTap: () => _showWithdrawDialog(),
                          size: 80,
                        ),
                        ActionIconButton(
                          icon: Icons.swap_horiz_rounded,
                          color: AppColors.gold,
                          onTap: () => _showTransferDialog(),
                          size: 80,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Recent Activity - Visual Timeline
                    _buildRecentActivity(isDark),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildRecentActivity(bool isDark) {
    // Mock transactions - will be replaced with real data
    final activities = [
      TimelineItem(
        productType: SavingsProductType.flexisave,
        amount: '+₦50,000',
        label: 'Deposit',
        color: AppColors.success,
        trailingIcon: Icons.arrow_upward,
      ),
      TimelineItem(
        productType: SavingsProductType.flexisave,
        amount: '-₦10,000',
        label: 'Withdrawal',
        color: AppColors.error,
        trailingIcon: Icons.arrow_downward,
      ),
      TimelineItem(
        productType: SavingsProductType.goalPot,
        amount: 'Transfer',
        label: 'To Goal Pot',
        color: AppColors.gold,
        trailingIcon: Icons.swap_horiz,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OriginCard(
          child: VisualTimeline(items: activities),
        ),
      ],
    );
  }

  void _showDepositDialog() {
    // TODO: Show deposit dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Deposit feature coming soon')),
    );
  }

  void _showWithdrawDialog() {
    // TODO: Show withdraw dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Withdraw feature coming soon')),
    );
  }

  void _showTransferDialog() {
    // TODO: Show transfer dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transfer feature coming soon')),
    );
  }
}

