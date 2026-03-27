import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/providers/savings_provider.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/savings_product.dart';
import '../widgets/product_icon.dart';
import '../widgets/transaction_list.dart';
import 'product_detail_screen.dart';

/// Vault Detail Screen - Specialized for locked savings
class VaultDetailScreen extends StatefulWidget {
  final VaultProduct product;

  const VaultDetailScreen({
    super.key,
    required this.product,
  });

  @override
  State<VaultDetailScreen> createState() => _VaultDetailScreenState();
}

class _VaultDetailScreenState extends State<VaultDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final provider = context.read<SavingsProvider>();
    await provider.loadTransactions(productId: widget.product.id);
  }

  Future<void> _refreshData() async {
    HapticFeedbackService.medium();
    final provider = context.read<SavingsProvider>();
    await provider.loadProducts(forceRefresh: true);
    await provider.loadTransactions(productId: widget.product.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<SavingsProvider>();
    
    SavingsProduct? currentProduct;
    try {
      currentProduct = provider.getProductById(widget.product.id);
    } catch (e) {
      currentProduct = widget.product;
    }
    
    final product = currentProduct as VaultProduct? ?? widget.product;
    final transactions = provider.currentTransactions
        .where((t) => (t['productId'] as String?) == product.id)
        .toList();

    final isLocked = product.status == SavingsProductStatus.locked;
    final daysUntilMaturity = product.maturityDate != null
        ? product.maturityDate!.difference(DateTime.now()).inDays
        : 0;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: _buildAppBar(isDark),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.brandPrimary,
          onRefresh: _refreshData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.lg),

                // Balance Card with Lock Status
                _buildBalanceCard(product, isLocked, daysUntilMaturity, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Interest Info
                _buildInterestInfo(product, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Lock Period Info
                _buildLockPeriodInfo(product, daysUntilMaturity, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Action Buttons
                _buildActionButtons(product, isLocked, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Transaction History
                _buildTransactionHistory(transactions, product, isDark),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDark) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Row(
        children: [
          ProductIcon(
            type: SavingsProductType.vault,
            size: 32,
            showBackground: true,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            'Vault',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(
    VaultProduct product,
    bool isLocked,
    int daysUntilMaturity,
    bool isDark,
  ) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Balance',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                decoration: BoxDecoration(
                  color: isLocked
                      ? AppColors.gold.withValues(alpha: 0.1)
                      : AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isLocked
                        ? AppColors.gold.withValues(alpha: 0.3)
                        : AppColors.success.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                      size: 12,
                      color: isLocked ? AppColors.gold : AppColors.success,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isLocked ? 'Locked' : 'Unlocked',
                      style: AppTypography.labelSmall.copyWith(
                        color: isLocked ? AppColors.gold : AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '₦${_formatCurrency(product.balance)}',
            style: AppTypography.displayLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (isLocked && product.maturityDate != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Unlocks ${DateFormat('MMM dd, yyyy').format(product.maturityDate!)}',
              style: AppTypography.bodySmall.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
            if (daysUntilMaturity > 0) ...[
              const SizedBox(height: 4),
              Text(
                '$daysUntilMaturity days remaining',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildInterestInfo(VaultProduct product, bool isDark) {
    final interestRate = product.calculatedInterestRate;
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 20,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Interest Information',
                style: AppTypography.titleSmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Annual Rate',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${(interestRate * 100).toStringAsFixed(1)}%',
                    style: AppTypography.titleMedium.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Projected Interest',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FutureBuilder<double>(
                    future: product.calculateInterest(),
                    builder: (context, snapshot) {
                      final interest = snapshot.data ?? 0.0;
                      return Text(
                        '₦${_formatCurrency(interest)}',
                        style: AppTypography.titleMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLockPeriodInfo(
    VaultProduct product,
    int daysUntilMaturity,
    bool isDark,
  ) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lock Period',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildInfoRow(
            'Lock Duration',
            '${product.lockDurationDays} days',
            isDark,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (product.maturityDate != null)
            _buildInfoRow(
              'Maturity Date',
              DateFormat('MMM dd, yyyy').format(product.maturityDate!),
              isDark,
            ),
          if (product.status == SavingsProductStatus.locked) ...[
            const SizedBox(height: AppSpacing.sm),
            _buildInfoRow(
              'Early Withdrawal Penalty',
              '${(product.earlyBreakPenalty * 100).toStringAsFixed(1)}%',
              isDark,
              valueColor: AppColors.error,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, bool isDark, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: AppTypography.bodyMedium.copyWith(
            color: valueColor ?? (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(VaultProduct product, bool isLocked, bool isDark) {
    return Column(
      children: [
        if (!isLocked)
          OriginButton(
            text: 'Deposit',
            onPressed: () => _showDepositDialog(product),
            backgroundColor: AppColors.success,
            textColor: Colors.white,
            isFullWidth: true,
          )
        else
          OriginButton(
            text: 'Break Lock (${(product.earlyBreakPenalty * 100).toStringAsFixed(1)}% penalty)',
            onPressed: () => _showBreakLockDialog(product),
            backgroundColor: AppColors.error,
            textColor: Colors.white,
            isFullWidth: true,
          ),
      ],
    );
  }

  Widget _buildTransactionHistory(
    List<Map<String, dynamic>> transactions,
    VaultProduct product,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Transaction History',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (transactions.isEmpty)
          OriginCard(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Center(
              child: Text(
                'No transactions yet',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          )
        else
          TransactionList(
            transactions: transactions,
            products: {product.id: product},
          ),
      ],
    );
  }

  void _showDepositDialog(VaultProduct product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(product: product),
      ),
    ).then((_) => _refreshData());
  }

  void _showBreakLockDialog(VaultProduct product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Break Lock?'),
        content: Text(
          'Breaking the lock early will incur a ${(product.earlyBreakPenalty * 100).toStringAsFixed(1)}% penalty. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Implement break lock logic
            },
            child: const Text('Break Lock'),
          ),
        ],
      ),
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}


