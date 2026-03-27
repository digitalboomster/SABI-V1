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
import '../../../widgets/origin_input_field.dart';
import '../models/savings_product.dart';
import '../widgets/product_icon.dart';
import '../widgets/progress_ring.dart';
import '../widgets/transaction_list.dart';
import 'product_detail_screen.dart';

/// Goal Pot Detail Screen - Specialized for goal tracking
class GoalPotDetailScreen extends StatefulWidget {
  final GoalPotProduct product;

  const GoalPotDetailScreen({
    super.key,
    required this.product,
  });

  @override
  State<GoalPotDetailScreen> createState() => _GoalPotDetailScreenState();
}

class _GoalPotDetailScreenState extends State<GoalPotDetailScreen> {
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
    
    final product = currentProduct as GoalPotProduct? ?? widget.product;
    final transactions = provider.currentTransactions
        .where((t) => (t['productId'] as String?) == product.id)
        .toList();

    final progress = product.progress;
    final remaining = product.targetAmount - product.balance;
    final daysRemaining = product.targetDate.difference(DateTime.now()).inDays;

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

                // Progress Ring
                _buildProgressRing(product, progress, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Goal Info Card
                _buildGoalInfoCard(product, remaining, daysRemaining, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Action Buttons
                _buildActionButtons(product, isDark),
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
            type: SavingsProductType.goalPot,
            size: 32,
            showBackground: true,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              widget.product.goalName,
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

  Widget _buildProgressRing(GoalPotProduct product, double progress, bool isDark) {
    return Center(
      child: OriginCard(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            ProgressRing(
              size: 200,
              progress: progress,
              progressColor: const Color(0xFF50C878),
              centerChild: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ProductIcon(
                    type: SavingsProductType.goalPot,
                    size: 48,
                    showBackground: false,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${(progress * 100).toStringAsFixed(0)}%',
                    style: AppTypography.displaySmall.copyWith(
                      color: const Color(0xFF50C878),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              '₦${_formatCurrency(product.balance)} / ₦${_formatCurrency(product.targetAmount)}',
              style: AppTypography.titleLarge.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalInfoCard(
    GoalPotProduct product,
    double remaining,
    int daysRemaining,
    bool isDark,
  ) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Goal Details',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildInfoRow(
            'Target Amount',
            '₦${_formatCurrency(product.targetAmount)}',
            isDark,
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Remaining',
            '₦${_formatCurrency(remaining)}',
            isDark,
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Target Date',
            DateFormat('MMM dd, yyyy').format(product.targetDate),
            isDark,
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Days Remaining',
            daysRemaining > 0 ? '$daysRemaining days' : 'Overdue',
            isDark,
            valueColor: daysRemaining > 0 ? null : AppColors.error,
          ),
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

  Widget _buildActionButtons(GoalPotProduct product, bool isDark) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OriginButton(
                text: 'Deposit',
                icon: Icons.add_circle_outline,
                onPressed: () => _showDepositDialog(product),
                backgroundColor: AppColors.success,
                textColor: Colors.white,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: OriginButton(
                text: 'Schedule',
                icon: Icons.schedule_outlined,
                onPressed: () => _showScheduleDialog(product),
                isOutlined: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        OriginButton(
          text: 'Withdraw',
          icon: Icons.remove_circle_outline,
          onPressed: () => _showWithdrawDialog(product),
          isOutlined: true,
          isFullWidth: true,
        ),
      ],
    );
  }

  Widget _buildTransactionHistory(
    List<Map<String, dynamic>> transactions,
    GoalPotProduct product,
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

  void _showDepositDialog(GoalPotProduct product) {
    final amountController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
          left: AppSpacing.xl,
          right: AppSpacing.xl,
          top: AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Deposit to Goal',
              style: AppTypography.titleLarge.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OriginInputField(
              controller: amountController,
              label: 'Amount',
              hint: '0',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.lg),
            OriginButton(
              text: 'Deposit',
              onPressed: () {
                final amount = double.tryParse(amountController.text.replaceAll(',', ''));
                if (amount != null && amount > 0) {
                  // TODO: Call GoalPotService to deposit
                  Navigator.of(context).pop();
                  _refreshData();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Deposited ₦${amount.toStringAsFixed(0)} to ${product.goalName}')),
                  );
                }
              },
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  void _showScheduleDialog(GoalPotProduct product) {
    final amountController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String selectedFrequency = 'Monthly';
    DateTime? startDate = DateTime.now();
    DateTime? endDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
            left: AppSpacing.xl,
            right: AppSpacing.xl,
            top: AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Schedule Recurring Deposit',
                style: AppTypography.titleLarge.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              OriginInputField(
                controller: amountController,
                label: 'Amount',
                hint: '0',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                value: selectedFrequency,
                decoration: InputDecoration(
                  labelText: 'Frequency',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: ['Daily', 'Weekly', 'Monthly'].map((f) {
                  return DropdownMenuItem(value: f, child: Text(f));
                }).toList(),
                onChanged: (value) => setState(() => selectedFrequency = value!),
              ),
              const SizedBox(height: AppSpacing.md),
              OriginButton(
                text: 'Create Schedule',
                onPressed: () {
                  final amount = double.tryParse(amountController.text.replaceAll(',', ''));
                  if (amount != null && amount > 0) {
                    // TODO: Call GoalPotService to create schedule
                    Navigator.of(context).pop();
                    _refreshData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Scheduled ₦${amount.toStringAsFixed(0)} $selectedFrequency deposits')),
                    );
                  }
                },
                isFullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showWithdrawDialog(GoalPotProduct product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(product: product),
      ),
    ).then((_) => _refreshData());
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}

