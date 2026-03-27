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

/// GoldNest Detail Screen - Specialized for gold savings
class GoldNestDetailScreen extends StatefulWidget {
  final GoldNestProduct product;

  const GoldNestDetailScreen({
    super.key,
    required this.product,
  });

  @override
  State<GoldNestDetailScreen> createState() => _GoldNestDetailScreenState();
}

class _GoldNestDetailScreenState extends State<GoldNestDetailScreen> {
  double _goldPricePerGram = 75000.0; // Placeholder - should fetch from API
  int _selectedTimeIndex = 5; // All

  // Mock price data for chart
  List<double> get _priceData {
    final basePrice = 75000.0;
    return List.generate(30, (i) => basePrice + (i % 10 - 5) * 1000);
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
    // TODO: Fetch real gold price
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
    
    final product = currentProduct as GoldNestProduct? ?? widget.product;
    final transactions = provider.currentTransactions
        .where((t) => (t['productId'] as String?) == product.id)
        .toList();

    final gramsOwned = product.balance; // Assuming balance is in grams
    final ngnValue = gramsOwned * _goldPricePerGram;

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
                _buildBalanceCard(product, gramsOwned, ngnValue, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Gold Price Info
                _buildGoldPriceInfo(_goldPricePerGram, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Price Graph
                OriginCard(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: SavingsChart(
                    data: _priceData,
                    title: 'Gold Price',
                    valueLabel: '₦${_formatCurrency(_goldPricePerGram)}/g',
                    lineColor: const Color(0xFFFFD700),
                    selectedTimeIndex: _selectedTimeIndex,
                    onTimeSelected: (index) {
                      setState(() => _selectedTimeIndex = index);
                    },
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
            type: SavingsProductType.goldnest,
            size: 32,
            showBackground: true,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            'GoldNest',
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
    GoldNestProduct product,
    double gramsOwned,
    double ngnValue,
    bool isDark,
  ) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Gold Holdings',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${_formatCurrency(gramsOwned)}g',
            style: AppTypography.displayLarge.copyWith(
              color: const Color(0xFFFFD700),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD700).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: const Color(0xFFFFD700).withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              '≈ ₦${_formatCurrency(ngnValue)}',
              style: AppTypography.bodySmall.copyWith(
                color: const Color(0xFFFFD700),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoldPriceInfo(double pricePerGram, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.workspace_premium_rounded,
                size: 20,
                color: const Color(0xFFFFD700),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Gold Price',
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
            '₦${_formatCurrency(pricePerGram)} per gram',
            style: AppTypography.titleMedium.copyWith(
              color: const Color(0xFFFFD700),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Prices updated in real-time',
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

  Widget _buildActionButtons(GoldNestProduct product, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: OriginButton(
            text: 'Buy Gold',
            onPressed: () => _showDepositDialog(product),
            backgroundColor: const Color(0xFFFFD700),
            textColor: Colors.black,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: OriginButton(
            text: 'Sell Gold',
            onPressed: () => _showWithdrawDialog(product),
            isOutlined: true,
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionHistory(
    List<Map<String, dynamic>> transactions,
    GoldNestProduct product,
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

  void _showDepositDialog(GoldNestProduct product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(product: product),
      ),
    ).then((_) => _refreshData());
  }

  void _showWithdrawDialog(GoldNestProduct product) {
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


