import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/enhanced_card.dart';
import '../../../widgets/illustration_container.dart';
import '../../portfolio/models/virtual_wallet.dart';
import '../../portfolio/screens/add_funds_screen.dart';
import '../../portfolio/screens/withdraw_screen.dart';
import '../../portfolio/services/virtual_wallet_service.dart';
import '../../settings/screens/settings_screen.dart';
import '../../budget/screens/budget_hub_screen.dart';
import '../../debt/screens/debt_hub_screen.dart';
import '../../learn/screens/learn_screen.dart';
import '../../savings/screens/savings_home_screen.dart';
import '../../dashboard/screens/aurora_chat_screen.dart';

/// Account (Brokerage)
/// Funding + settings entrypoint.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _walletService = VirtualWalletService();
  VirtualWallet? _wallet;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final w = await _walletService.getWallet();
      if (!mounted) return;
      setState(() {
        _wallet = w;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fmt = NumberFormat('#,##0.00');

    final cash = _wallet?.availableCash ?? 0.0;
    final invested = _wallet?.investedAmount ?? 0.0;
    final total = _wallet?.totalValue ?? (cash + invested);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral50,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.brandMint, AppColors.brandAmber],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brandMint.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Account',
              style: AppTypography.titleLarge.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: AppSpacing.xs),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurface
                  : AppColors.neutral100,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              tooltip: 'Settings',
              icon: Icon(
                Icons.settings_outlined,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
              },
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                color: AppColors.brandPrimary,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding, vertical: AppSpacing.md),
                  children: [
                    OriginCard(
                      padding: const EdgeInsets.all(AppSpacing.cardPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Buying power',
                            style: AppTypography.bodySmall.copyWith(
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '₦${fmt.format(cash)}',
                            style: AppTypography.displaySmall.copyWith(
                              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: _Metric(
                                  label: 'Invested',
                                  value: '₦${fmt.format(invested)}',
                                  isDark: isDark,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: _Metric(
                                  label: 'Total value',
                                  value: '₦${fmt.format(total)}',
                                  isDark: isDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            children: [
                              Expanded(
                                child: OriginButton(
                                  text: 'Add funds',
                                  icon: Icons.add,
                                  onPressed: () async {
                                    final ok = await Navigator.of(context).push<bool>(
                                      MaterialPageRoute(builder: (_) => const AddFundsScreen()),
                                    );
                                    if (ok == true) _load();
                                  },
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: OriginButton(
                                  text: 'Withdraw',
                                  isOutlined: true,
                                  icon: Icons.arrow_outward_rounded,
                                  onPressed: () async {
                                    final ok = await Navigator.of(context).push<bool>(
                                      MaterialPageRoute(builder: (_) => const WithdrawScreen()),
                                    );
                                    if (ok == true) _load();
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    // More Section
                    Text(
                      'More',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    EnhancedCard(
                      padding: const EdgeInsets.all(AppSpacing.cardPadding),
                      elevated: true,
                      child: Column(
                        children: [
                          _buildMoreRow(
                            isDark,
                            Icons.account_balance_wallet_rounded,
                            'Savings',
                            'Manage your savings products',
                            () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const SavingsHomeScreen()),
                            ),
                          ),
                          const Divider(),
                          _buildMoreRow(
                            isDark,
                            Icons.account_balance_wallet_outlined,
                            'Budget',
                            'Envelopes and obligations',
                            () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const BudgetHubScreen()),
                            ),
                          ),
                          const Divider(),
                          _buildMoreRow(
                            isDark,
                            Icons.account_balance_rounded,
                            'Debt',
                            'Track and manage debts',
                            () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const DebtHubScreen()),
                            ),
                          ),
                          const Divider(),
                          _buildMoreRow(
                            isDark,
                            Icons.school_rounded,
                            'Learn',
                            'Educational lessons',
                            () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const LearnScreen()),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    // Help & Support Section
                    Text(
                      'Help & Support',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    EnhancedCard(
                      padding: const EdgeInsets.all(AppSpacing.cardPadding),
                      elevated: true,
                      child: Column(
                        children: [
                          _buildMoreRow(
                            isDark,
                            Icons.chat_bubble_outline,
                            'Chat with Aurora',
                            'Get help from your AI wealth coach',
                            () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AuroraChatScreen(),
                              ),
                            ),
                          ),
                          const Divider(),
                          _buildMoreRow(
                            isDark,
                            Icons.help_outline,
                            'FAQs',
                            'Frequently asked questions',
                            () {
                              _showFAQDialog(context, isDark);
                            },
                          ),
                          const Divider(),
                          _buildMoreRow(
                            isDark,
                            Icons.email_outlined,
                            'Contact Support',
                            'Email us at support@savvybee.com',
                            () {
                              _showContactSupport(context, isDark);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    EnhancedCard(
                      padding: const EdgeInsets.all(AppSpacing.cardPadding),
                      elevated: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              IllustrationContainer(
                                icon: Icons.description_outlined,
                                color: isDark ? AppColors.gold : AppColors.charcoal,
                                size: 40,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Documents',
                                  style: AppTypography.titleMedium.copyWith(
                                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Statements and confirms will appear here in Live mode.',
                            style: AppTypography.bodySmall.copyWith(
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildMoreRow(
    bool isDark,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            IllustrationContainer(
              icon: icon,
              color: AppColors.gold,
              size: 44,
              elevated: true,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  void _showFAQDialog(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.white,
        title: Text(
          'Frequently Asked Questions',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildFAQItem('How do I add funds?', 'Go to Account → Add funds and follow the instructions.', isDark),
              const SizedBox(height: AppSpacing.md),
              _buildFAQItem('How do I create a portfolio?', 'Complete risk profiling, then use Portfolio Builder to create your AI-optimized portfolio.', isDark),
              const SizedBox(height: AppSpacing.md),
              _buildFAQItem('What is paper trading?', 'Paper trading lets you practice investing with virtual money before using real funds.', isDark),
              const SizedBox(height: AppSpacing.md),
              _buildFAQItem('How do I withdraw?', 'Go to Account → Withdraw and follow the withdrawal process.', isDark),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Close',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.gold : AppColors.charcoal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAQItem(String question, String answer, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          question,
          style: AppTypography.titleSmall.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          answer,
          style: AppTypography.bodySmall.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  void _showContactSupport(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.white,
        title: Text(
          'Contact Support',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Email: support@savvybee.com',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'We typically respond within 24 hours.',
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Close',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.gold : AppColors.charcoal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;

  const _Metric({
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

