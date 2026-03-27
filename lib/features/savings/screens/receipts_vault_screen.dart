import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/providers/savings_provider.dart';
import '../../../widgets/origin_card.dart';
import '../models/savings_product.dart';

/// Receipts Vault Screen
/// Displays all transaction receipts with rich metadata
class ReceiptsVaultScreen extends StatelessWidget {
  const ReceiptsVaultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<SavingsProvider>();
    final transactions = provider.currentTransactions;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Receipts Vault',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: transactions.isEmpty
            ? _buildEmptyState(isDark)
            : ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                itemCount: transactions.length,
                itemBuilder: (context, index) {
                  final transaction = transactions[index];
                  final product = provider.currentProducts.firstWhere(
                    (p) => p.id == (transaction['productId'] as String?),
                    orElse: () => provider.currentProducts.first,
                  );
                  return _buildReceiptCard(transaction, product, isDark);
                },
              ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'No Receipts Yet',
              style: AppTypography.titleLarge.copyWith(
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Your transaction receipts will appear here',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptCard(
    Map<String, dynamic> transaction,
    SavingsProduct product,
    bool isDark,
  ) {
    final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
    final type = transaction['type'] as String? ?? 'deposit';
    final timestamp = transaction['timestamp'];
    final intent = transaction['intent'] as String?;
    final emotionalTag = transaction['emotionalTag'] as String?;
    final category = transaction['category'] as String?;

    final isDeposit = type == 'deposit';
    final summary = product.getSummary();

    DateTime? date;
    if (timestamp != null) {
      if (timestamp is DateTime) {
        date = timestamp;
      } else {
        // Handle Timestamp if needed
        date = DateTime.now();
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: OriginCard(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: (isDeposit ? AppColors.success : AppColors.error)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isDeposit ? Icons.arrow_downward : Icons.arrow_upward,
                        color: isDeposit ? AppColors.success : AppColors.error,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            summary.productName,
                            style: AppTypography.bodyMedium.copyWith(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (date != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('MMM d, y • h:mm a').format(date),
                              style: AppTypography.bodySmall.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                Text(
                  '${isDeposit ? '+' : '-'}₦${_formatCurrency(amount)}',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDeposit ? AppColors.success : AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (intent != null || category != null || emotionalTag != null) ...[
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (intent != null)
                    _buildTag('Purpose', intent, AppColors.brandPrimary, isDark),
                  if (category != null)
                    _buildTag('Category', category, AppColors.warning, isDark),
                  if (emotionalTag != null)
                    _buildTag(
                      'Emotion',
                      emotionalTag,
                      _getEmotionalColor(emotionalTag),
                      isDark,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTag(String label, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        '$label: $value',
        style: AppTypography.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Color _getEmotionalColor(String tag) {
    switch (tag.toLowerCase()) {
      case 'stress':
        return AppColors.error;
      case 'celebration':
        return AppColors.success;
      case 'boredom':
        return AppColors.warning;
      default:
        return AppColors.brandPrimary;
    }
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}

