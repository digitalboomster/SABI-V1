import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/providers/savings_provider.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../../../widgets/skeleton_loader.dart';
import '../models/savings_product.dart';
import '../widgets/transaction_list.dart';
import '../widgets/progress_ring.dart';
import '../widgets/product_icon.dart';

/// Product Detail Screen - Full Implementation
/// Premium design matching Portfolio screen with all functionality
class ProductDetailScreen extends StatefulWidget {
  final SavingsProduct product;

  const ProductDetailScreen({
    super.key,
    required this.product,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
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
      // Product not found, use widget product
      currentProduct = widget.product;
    }
    final summary = currentProduct?.getSummary() ?? widget.product.getSummary();
    final transactions = provider.currentTransactions
        .where((t) => (t['productId'] as String?) == widget.product.id)
        .toList();

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: _buildAppBar(summary, isDark),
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

                // Balance Card
                _buildBalanceCard(currentProduct ?? widget.product, summary, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Action Buttons
                _buildActionButtons(currentProduct ?? widget.product, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Product-specific content
                if (currentProduct is GoalPotProduct)
                  _buildGoalPotContent(currentProduct, isDark),
                if (currentProduct is VaultProduct)
                  _buildVaultContent(currentProduct, isDark),
                
                const SizedBox(height: AppSpacing.lg),

                // Transaction History
                _buildTransactionHistory(transactions, currentProduct ?? widget.product, isDark),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(SavingsProductSummary summary, bool isDark) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Row(
        children: [
          ProductIcon(
            type: summary.type,
            size: 32,
            showBackground: true,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              summary.productName,
              style: AppTypography.titleLarge.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(SavingsProduct product, SavingsProductSummary summary, bool isDark) {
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
              if (product.interestRate > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    '${(product.interestRate * 100).toStringAsFixed(1)}% APY',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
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
          if (summary.statusText != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              summary.statusText!,
              style: AppTypography.bodySmall.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons(SavingsProduct product, bool isDark) {
    final isLocked = product.status == SavingsProductStatus.locked;

    return Row(
      children: [
        Expanded(
          child: OriginButton(
            text: 'Deposit',
            onPressed: () => _showDepositDialog(product),
            backgroundColor: AppColors.success,
            textColor: Colors.white,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: OriginButton(
            text: 'Withdraw',
            onPressed: isLocked ? null : () => _showWithdrawDialog(product),
            isOutlined: true,
            backgroundColor: isLocked ? Colors.transparent : null,
          ),
        ),
      ],
    );
  }

  Widget _buildGoalPotContent(GoalPotProduct goal, bool isDark) {
    final summary = goal.getSummary();
    final daysRemaining = goal.targetDate.difference(DateTime.now()).inDays;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Goal Progress',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Target',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₦${_formatCurrency(goal.targetAmount)}',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Remaining',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₦${_formatCurrency((goal.targetAmount - goal.balance).clamp(0.0, double.infinity))}',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: goal.progress,
                    backgroundColor: isDark
                        ? AppColors.darkSurface
                        : AppColors.neutral200,
                    valueColor: AlwaysStoppedAnimation<Color>(summary.color),
                    minHeight: 8,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${(goal.progress * 100).toStringAsFixed(0)}%',
                style: AppTypography.labelMedium.copyWith(
                  color: summary.color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (daysRemaining > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${daysRemaining} days remaining',
              style: AppTypography.bodySmall.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVaultContent(VaultProduct vault, bool isDark) {
    final isLocked = vault.status == SavingsProductStatus.locked;
    final maturityDate = vault.maturityDate;
    
    if (!isLocked || maturityDate == null) {
      return const SizedBox.shrink();
    }

    final daysRemaining = maturityDate.difference(DateTime.now()).inDays;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.lock,
                color: AppColors.gold,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Vault Locked',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'This vault is locked for ${vault.lockDurationDays} days',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
          if (daysRemaining > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Unlocks in $daysRemaining days',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.gold,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Early withdrawal penalty: ${(vault.earlyBreakPenalty * 100).toStringAsFixed(1)}%',
            style: AppTypography.bodySmall.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionHistory(
    List<Map<String, dynamic>> transactions,
    SavingsProduct product,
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

  void _showDepositDialog(SavingsProduct product) {
    showDialog(
      context: context,
      builder: (context) => _DepositDialog(product: product),
    );
  }

  void _showWithdrawDialog(SavingsProduct product) {
    if (product.status == SavingsProductStatus.locked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This product is locked and cannot be withdrawn from'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => _WithdrawDialog(product: product),
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}

/// Deposit Dialog - Premium Design
class _DepositDialog extends StatefulWidget {
  final SavingsProduct product;

  const _DepositDialog({required this.product});

  @override
  State<_DepositDialog> createState() => _DepositDialogState();
}

class _DepositDialogState extends State<_DepositDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _intentController = TextEditingController();
  String? _selectedEmotionalTag;
  bool _isLoading = false;

  final List<_QuickAmount> _quickAmounts = const [
    _QuickAmount(amount: 5000, label: '₦5K'),
    _QuickAmount(amount: 10000, label: '₦10K'),
    _QuickAmount(amount: 25000, label: '₦25K'),
    _QuickAmount(amount: 50000, label: '₦50K'),
    _QuickAmount(amount: 100000, label: '₦100K'),
    _QuickAmount(amount: 250000, label: '₦250K'),
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _intentController.dispose();
    super.dispose();
  }

  void _setQuickAmount(double amount) {
    setState(() {
      _amountController.text = NumberFormat('#,##0').format(amount);
    });
  }

  Future<void> _deposit() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(
      _amountController.text.replaceAll(',', '').replaceAll('₦', '').trim(),
    );
    
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    if (amount < 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minimum amount is ₦100')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final provider = context.read<SavingsProvider>();
      await provider.depositToProduct(
        widget.product.id,
        amount,
        intent: _intentController.text.trim().isEmpty
            ? null
            : _intentController.text.trim(),
        emotionalTag: _selectedEmotionalTag,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('₦${NumberFormat('#,##0').format(amount)} deposited successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to deposit: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: OriginCard(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Deposit to ${widget.product.getSummary().productName}',
                style: AppTypography.titleLarge.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              
              // Amount Input
              OriginInputField(
                controller: _amountController,
                label: 'Amount',
                hint: 'Enter amount',
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d,]')),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  final amount = double.tryParse(value.replaceAll(',', ''));
                  if (amount == null || amount <= 0) {
                    return 'Please enter a valid amount';
                  }
                  if (amount < 100) {
                    return 'Minimum amount is ₦100';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),

              // Quick Amount Buttons
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: _quickAmounts.map((quick) {
                  return GestureDetector(
                    onTap: () => _setQuickAmount(quick.amount),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurface
                            : AppColors.neutral100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.borderLight,
                        ),
                      ),
                      child: Text(
                        quick.label,
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Intent Input (Optional)
              OriginInputField(
                controller: _intentController,
                label: 'Purpose (Optional)',
                hint: 'e.g., "for rent", "Lagos trip"',
              ),
              const SizedBox(height: AppSpacing.md),

              // Emotional Tag Selector
              Text(
                'How are you feeling about this?',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  _EmotionalTagChip(
                    label: 'Routine',
                    icon: Icons.circle,
                    isSelected: _selectedEmotionalTag == 'routine',
                    onTap: () => setState(() => _selectedEmotionalTag = 'routine'),
                  ),
                  _EmotionalTagChip(
                    label: 'Celebration',
                    icon: Icons.celebration,
                    isSelected: _selectedEmotionalTag == 'celebration',
                    onTap: () => setState(() => _selectedEmotionalTag = 'celebration'),
                  ),
                  _EmotionalTagChip(
                    label: 'Stress',
                    icon: Icons.mood_bad,
                    isSelected: _selectedEmotionalTag == 'stress',
                    onTap: () => setState(() => _selectedEmotionalTag = 'stress'),
                  ),
                  _EmotionalTagChip(
                    label: 'Boredom',
                    icon: Icons.sentiment_neutral,
                    isSelected: _selectedEmotionalTag == 'boredom',
                    onTap: () => setState(() => _selectedEmotionalTag = 'boredom'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OriginButton(
                      text: 'Cancel',
                      onPressed: () => Navigator.of(context).pop(),
                      isOutlined: true,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    flex: 2,
                    child: OriginButton(
                      text: 'Deposit',
                      onPressed: _isLoading ? null : _deposit,
                      backgroundColor: AppColors.success,
                      textColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Withdraw Dialog - Premium Design
class _WithdrawDialog extends StatefulWidget {
  final SavingsProduct product;

  const _WithdrawDialog({required this.product});

  @override
  State<_WithdrawDialog> createState() => _WithdrawDialogState();
}

class _WithdrawDialogState extends State<_WithdrawDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _intentController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _intentController.dispose();
    super.dispose();
  }

  Future<void> _withdraw() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(
      _amountController.text.replaceAll(',', '').replaceAll('₦', '').trim(),
    );
    
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    if (amount > widget.product.balance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Insufficient balance')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final provider = context.read<SavingsProvider>();
      await provider.withdrawFromProduct(
        widget.product.id,
        amount,
        intent: _intentController.text.trim().isEmpty
            ? null
            : _intentController.text.trim(),
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('₦${NumberFormat('#,##0').format(amount)} withdrawn successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to withdraw: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: OriginCard(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Withdraw from ${widget.product.getSummary().productName}',
                style: AppTypography.titleLarge.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Available: ₦${NumberFormat('#,##0').format(widget.product.balance)}',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              
              // Amount Input
              OriginInputField(
                controller: _amountController,
                label: 'Amount',
                hint: 'Enter amount',
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d,]')),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  final amount = double.tryParse(value.replaceAll(',', ''));
                  if (amount == null || amount <= 0) {
                    return 'Please enter a valid amount';
                  }
                  if (amount > widget.product.balance) {
                    return 'Insufficient balance';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),

              // Quick Amount Buttons
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  GestureDetector(
                    onTap: () {
                      _amountController.text = NumberFormat('#,##0')
                          .format(widget.product.balance);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurface
                            : AppColors.neutral100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.borderLight,
                        ),
                      ),
                      child: Text(
                        'Withdraw All',
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Intent Input (Optional)
              OriginInputField(
                controller: _intentController,
                label: 'Purpose (Optional)',
                hint: 'e.g., "for rent", "emergency"',
              ),
              const SizedBox(height: AppSpacing.xl),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OriginButton(
                      text: 'Cancel',
                      onPressed: () => Navigator.of(context).pop(),
                      isOutlined: true,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    flex: 2,
                    child: OriginButton(
                      text: 'Withdraw',
                      onPressed: _isLoading ? null : _withdraw,
                      backgroundColor: AppColors.error,
                      textColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAmount {
  final double amount;
  final String label;

  const _QuickAmount({required this.amount, required this.label});
}

class _EmotionalTagChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _EmotionalTagChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.brandPrimary.withValues(alpha: 0.1)
              : (isDark ? AppColors.darkSurface : AppColors.neutral100),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? AppColors.brandPrimary
                : (isDark ? AppColors.darkBorder : AppColors.borderLight),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected
                  ? AppColors.brandPrimary
                  : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: isSelected
                    ? AppColors.brandPrimary
                    : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
