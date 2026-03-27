import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_card.dart';
import '../../activity/screens/activity_screen.dart';
import 'asset_details_screen.dart';
import '../models/transaction.dart';

/// Order Receipt (paper trading)
/// This is the canonical "trade complete" screen. No dead ends.
class OrderReceiptScreen extends StatelessWidget {
  final String orderId;
  final Transaction transaction;
  final double? newCashBalance;
  final double? newPortfolioValue;

  const OrderReceiptScreen({
    super.key,
    required this.orderId,
    required this.transaction,
    this.newCashBalance,
    this.newPortfolioValue,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBuy = transaction.type == TransactionType.buy;
    final formatter = NumberFormat('#,##0.00');

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Order receipt',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.md),
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.check_circle_outline, color: AppColors.success),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            'Filled',
                            style: AppTypography.titleLarge.copyWith(
                              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _row(isDark, 'Side', isBuy ? 'Buy' : 'Sell'),
                    _row(isDark, 'Symbol', transaction.symbol),
                    _row(isDark, 'Shares', '${transaction.shares}'),
                    _row(isDark, 'Price', '₦${formatter.format(transaction.price)}'),
                    _row(isDark, 'Total', '₦${formatter.format(transaction.totalValue)}'),
                    _row(isDark, 'Time', DateFormat('MMM d, yyyy • HH:mm').format(transaction.timestamp)),
                    const Divider(),
                    // Settlement Status
                    _buildSettlementStatus(isDark, transaction),
                    if (newCashBalance != null) _row(isDark, 'Buying power', '₦${formatter.format(newCashBalance)}'),
                    if (newPortfolioValue != null) _row(isDark, 'Portfolio value', '₦${formatter.format(newPortfolioValue)}'),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              OriginButton(
                text: 'View activity',
                icon: Icons.receipt_long_rounded,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ActivityScreen()),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              OriginButton(
                text: 'View ${transaction.symbol}',
                isOutlined: true,
                icon: Icons.show_chart_rounded,
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => AssetDetailsScreen(symbol: transaction.symbol)),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              OriginButton(
                text: 'Done',
                isOutlined: true,
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(bool isDark, String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              k,
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            v,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettlementStatus(bool isDark, Transaction transaction) {
    final settlementDate = transaction.timestamp.add(const Duration(days: 1)); // T+1
    final now = DateTime.now();
    final isSettled = now.isAfter(settlementDate);
    final daysUntilSettlement = settlementDate.difference(now).inDays;

    String statusText;
    Color statusColor;
    if (isSettled) {
      statusText = 'Settled';
      statusColor = AppColors.success;
    } else if (daysUntilSettlement == 0) {
      statusText = 'Settling today';
      statusColor = AppColors.gold;
    } else {
      statusText = 'Settling in $daysUntilSettlement day${daysUntilSettlement > 1 ? 's' : ''}';
      statusColor = AppColors.gold;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Settlement',
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusText,
                  style: AppTypography.bodySmall.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Settlement date: ${DateFormat('MMM d, yyyy').format(settlementDate)}',
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

