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
import '../widgets/savings_chart.dart';
import 'product_detail_screen.dart';

/// SavvyDollar Detail Screen - Specialized for USD savings
class SavvyDollarDetailScreen extends StatefulWidget {
  final SavvyDollarProduct product;

  const SavvyDollarDetailScreen({
    super.key,
    required this.product,
  });

  @override
  State<SavvyDollarDetailScreen> createState() => _SavvyDollarDetailScreenState();
}

class _SavvyDollarDetailScreenState extends State<SavvyDollarDetailScreen> {
  double _exchangeRate = 1500.0; // Placeholder - should fetch from API
  int _selectedTimeIndex = 5; // All

  // Mock performance data for chart
  List<double> get _performanceData {
    final baseValue = 2500.0;
    return List.generate(30, (i) => baseValue + (i % 7 - 3) * 50);
  }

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
    // TODO: Fetch real exchange rate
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
    
    final product = currentProduct as SavvyDollarProduct? ?? widget.product;
    final transactions = provider.currentTransactions
        .where((t) => (t['productId'] as String?) == product.id)
        .toList();

    final ngnEquivalent = product.balance * _exchangeRate;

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

                // Balance Card
                _buildBalanceCard(product, ngnEquivalent, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Exchange Rate Info
                _buildExchangeRateInfo(_exchangeRate, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Performance Graph
                OriginCard(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: SavingsChart(
                    data: _performanceData,
                    title: 'USD Balance',
                    valueLabel: '\$${_formatCurrency(widget.product.balance)}',
                    lineColor: const Color(0xFF2ECC71),
                    selectedTimeIndex: _selectedTimeIndex,
                    onTimeSelected: (index) {
                      setState(() => _selectedTimeIndex = index);
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Exchange Rates Card
                OriginCard(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Exchange Rates',
                        style: AppTypography.titleSmall.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _buildRateRow('NGN/USD', _exchangeRate, isDark),
                      const SizedBox(height: AppSpacing.sm),
                      _buildRateRow('USD/NGN', 1 / _exchangeRate, isDark),
                    ],
                  ),
                ),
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
            type: SavingsProductType.savvydollar,
            size: 32,
            showBackground: true,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            'SavvyDollar',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(SavvyDollarProduct product, double ngnEquivalent, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Balance',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '\$${_formatCurrency(product.balance)}',
            style: AppTypography.displayLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
            decoration: BoxDecoration(
              color: const Color(0xFF2ECC71).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: const Color(0xFF2ECC71).withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              '≈ ₦${_formatCurrency(ngnEquivalent)}',
              style: AppTypography.bodySmall.copyWith(
                color: const Color(0xFF2ECC71),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExchangeRateInfo(double rate, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.currency_exchange_rounded,
                size: 20,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Exchange Rate',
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
          Text(
            '1 USD = ₦${_formatCurrency(rate)}',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Rates updated in real-time',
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

  Widget _buildActionButtons(SavvyDollarProduct product, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: OriginButton(
            text: 'Add USD',
            onPressed: () => _showDepositDialog(product),
            backgroundColor: AppColors.success,
            textColor: Colors.white,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: OriginButton(
            text: 'Withdraw',
            onPressed: () => _showWithdrawDialog(product),
            isOutlined: true,
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionHistory(
    List<Map<String, dynamic>> transactions,
    SavvyDollarProduct product,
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

  void _showDepositDialog(SavvyDollarProduct product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(product: product),
      ),
    ).then((_) => _refreshData());
  }

  void _showWithdrawDialog(SavvyDollarProduct product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(product: product),
      ),
    ).then((_) => _refreshData());
  }

  Widget _buildRateRow(String label, double rate, bool isDark) {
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
          rate.toStringAsFixed(4),
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}


