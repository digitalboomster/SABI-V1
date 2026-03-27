import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/providers/savings_provider.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../core/di/service_locator.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/savings_product.dart';
import '../widgets/product_icon.dart';
import '../widgets/transaction_list.dart';
import '../widgets/savings_chart.dart';
import '../products/mudarabah/mudarabah_service.dart';
import 'product_detail_screen.dart';

/// Mudarabah Detail Screen - Specialized for Islamic finance
class MudarabahDetailScreen extends StatefulWidget {
  final MudarabahProduct product;

  const MudarabahDetailScreen({
    super.key,
    required this.product,
  });

  @override
  State<MudarabahDetailScreen> createState() => _MudarabahDetailScreenState();
}

class _MudarabahDetailScreenState extends State<MudarabahDetailScreen> {
  final MudarabahService _mudarabahService = MudarabahService(
    ServiceLocator().savingsWalletService,
  );
  int _selectedTimeIndex = 5; // All
  double _currentProfit = 0.0;
  Map<String, double>? _profitComparison;
  List<Map<String, dynamic>> _profitHistory = [];
  bool _isDistributing = false;

  // Mock profit data for chart
  List<double> get _profitData {
    final baseProfit = widget.product.balance;
    return List.generate(30, (i) => baseProfit + (i % 8 - 4) * 50000);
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
    final profit = await _calculateProfit(widget.product);
    final comparison = await _mudarabahService.getProfitComparison();
    
    // Get profit history from transactions
    final transactions = provider.currentTransactions
        .where((t) => 
            (t['productId'] as String?) == widget.product.id &&
            ((t['intent'] as String?)?.contains('profit') ?? false))
        .toList();
    
    setState(() {
      _currentProfit = profit;
      _profitComparison = comparison;
      _profitHistory = transactions;
    });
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
    
    final product = currentProduct as MudarabahProduct? ?? widget.product;
    final transactions = provider.currentTransactions
        .where((t) => (t['productId'] as String?) == product.id)
        .toList();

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
                _buildBalanceCard(product, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Profit Sharing Info
                _buildProfitSharingInfo(product, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Expected vs Actual Profit
                if (_profitComparison != null)
                  _buildProfitComparison(_profitComparison!, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Profit History
                if (_profitHistory.isNotEmpty) ...[
                  _buildProfitHistory(_profitHistory, isDark),
                  const SizedBox(height: AppSpacing.lg),
                ],

                // Sharia Compliance Info
                _buildShariaInfo(isDark),
                const SizedBox(height: AppSpacing.lg),

                // Profit Performance Graph
                OriginCard(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: SavingsChart(
                    data: _profitData,
                    title: 'Profit Performance',
                    valueLabel: '₦${_formatCurrency(_currentProfit)}',
                    lineColor: const Color(0xFF16A085),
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
            type: SavingsProductType.mudarabah,
            size: 32,
            showBackground: true,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            'Mudarabah',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(MudarabahProduct product, bool isDark) {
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
            '₦${_formatCurrency(product.balance)}',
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
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_rounded,
                  size: 12,
                  color: const Color(0xFF2ECC71),
                ),
                const SizedBox(width: 4),
                Text(
                  'Sharia Compliant',
                  style: AppTypography.labelSmall.copyWith(
                    color: const Color(0xFF2ECC71),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfitSharingInfo(MudarabahProduct product, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.account_balance_rounded,
                size: 20,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Profit Sharing',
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
            'Mudarabah is a profit-sharing partnership where you provide capital and share in the profits generated. All investments are Sharia-compliant.',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profit Share Ratio',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${((product.metadata['profitShareRatio'] as num?)?.toDouble() ?? 0.7) * 100}%',
                    style: AppTypography.titleMedium.copyWith(
                      color: const Color(0xFF2ECC71),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Projected Profit',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FutureBuilder<double>(
                    future: _calculateProfit(product),
                    builder: (context, snapshot) {
                      final profit = snapshot.data ?? 0.0;
                      return Text(
                        '₦${_formatCurrency(profit)}',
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

  Widget _buildShariaInfo(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.verified_rounded,
                size: 20,
                color: const Color(0xFF2ECC71),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Sharia Compliance & Risk Disclaimer',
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
            'All investments are certified Sharia-compliant, avoiding interest (riba) and prohibited activities. Profits are shared based on agreed ratios.',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.warning.withOpacity(0.3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 16,
                  color: AppColors.warning,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Important: Profit-sharing returns are not guaranteed. Actual profits depend on investment performance. Past performance does not guarantee future results. Please review all terms and conditions.',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfitComparison(Map<String, double> comparison, bool isDark) {
    final expected = comparison['expected'] ?? 0.0;
    final actual = comparison['actual'] ?? 0.0;
    final variance = comparison['variance'] ?? 0.0;
    final isPositive = variance >= 0;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Expected vs Actual Profit',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Expected (Monthly)',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '₦${_formatCurrency(expected)}',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Actual (This Month)',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '₦${_formatCurrency(actual)}',
                    style: AppTypography.titleMedium.copyWith(
                      color: isPositive ? AppColors.success : AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (variance != 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: (isPositive ? AppColors.success : AppColors.error)
                    .withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    isPositive ? Icons.trending_up : Icons.trending_down,
                    size: 16,
                    color: isPositive ? AppColors.success : AppColors.error,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    '${isPositive ? '+' : ''}₦${_formatCurrency(variance.abs())} ${isPositive ? 'above' : 'below'} expected',
                    style: AppTypography.bodySmall.copyWith(
                      color: isPositive ? AppColors.success : AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProfitHistory(
    List<Map<String, dynamic>> history,
    bool isDark,
  ) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Profit History',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...history.take(5).map((transaction) {
            final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
            final timestamp = transaction['timestamp'];
            DateTime? date;
            if (timestamp != null) {
              if (timestamp is String) {
                date = DateTime.tryParse(timestamp);
              } else {
                date = timestamp.toDate();
              }
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Profit Distribution',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                      if (date != null)
                        Text(
                          DateFormat('MMM dd, yyyy').format(date),
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  Text(
                    '+₦${_formatCurrency(amount)}',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }),
          if (history.length > 5)
            TextButton(
              onPressed: () {
                // Show full history
              },
              child: Text('View all ${history.length} distributions'),
            ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(MudarabahProduct product, bool isDark) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OriginButton(
                text: 'Invest',
                onPressed: () => _showDepositDialog(product),
                backgroundColor: const Color(0xFF2ECC71),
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
        ),
        const SizedBox(height: AppSpacing.md),
        OriginButton(
          text: 'Distribute Monthly Profit (Demo)',
          icon: Icons.account_balance_wallet,
          onPressed: _isDistributing ? null : _distributeProfit,
          isFullWidth: true,
          backgroundColor: AppColors.brandPrimary,
          textColor: Colors.white,
          isLoading: _isDistributing,
        ),
      ],
    );
  }

  Future<void> _distributeProfit() async {
    setState(() => _isDistributing = true);
    try {
      await _mudarabahService.distributeProfit();
      await _loadData();
      final provider = Provider.of<SavingsProvider>(context, listen: false);
      await provider.loadProducts(forceRefresh: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profit distributed successfully! 🎉'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error distributing profit: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDistributing = false);
      }
    }
  }

  Widget _buildTransactionHistory(
    List<Map<String, dynamic>> transactions,
    MudarabahProduct product,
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

  void _showDepositDialog(MudarabahProduct product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(product: product),
      ),
    ).then((_) => _refreshData());
  }

  void _showWithdrawDialog(MudarabahProduct product) {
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

  Future<double> _calculateProfit(MudarabahProduct product) async {
    // Calculate profit based on balance and profit share ratio
    final profitShareRatio = (product.metadata['profitShareRatio'] as num?)?.toDouble() ?? 0.7;
    final annualReturnRate = (product.metadata['annualReturnRate'] as num?)?.toDouble() ?? 0.12;
    // Simple calculation: balance * annual return * profit share ratio
    return product.balance * annualReturnRate * profitShareRatio;
  }
}

