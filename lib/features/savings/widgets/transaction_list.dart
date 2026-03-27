import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../models/savings_product.dart';

/// Premium Transaction List Component
/// Matches Portfolio screen's transaction display style
class TransactionList extends StatelessWidget {
  final List<Map<String, dynamic>> transactions;
  final Map<String, SavingsProduct>? products;
  final VoidCallback? onTransactionTap;
  final bool showReceipts;

  const TransactionList({
    super.key,
    required this.transactions,
    this.products,
    this.onTransactionTap,
    this.showReceipts = false,
  });

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return _buildEmptyState(context);
    }

    return Column(
      children: transactions.map((transaction) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: _buildTransactionCard(context, transaction),
        );
      }).toList(),
    );
  }

  Widget _buildTransactionCard(
    BuildContext context,
    Map<String, dynamic> transaction,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
    final type = transaction['type'] as String? ?? 'deposit';
    final timestamp = transaction['timestamp'] as Timestamp?;
    final productId = transaction['productId'] as String? ?? '';
    final intent = transaction['intent'] as String?;
    final emotionalTag = transaction['emotionalTag'] as String?;
    final category = transaction['category'] as String?;

    final isDeposit = type == 'deposit';
    final product = products?[productId];
    final summary = product?.getSummary();

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTransactionTap,
      child: Row(
        children: [
          // Icon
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
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        summary?.productName ?? 'Savings',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: null,
                        overflow: TextOverflow.visible,
                      ),
                    ),
                    Text(
                      '${isDeposit ? '+' : '-'}₦${_formatCurrency(amount)}',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDeposit ? AppColors.success : AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (intent != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    intent,
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                    maxLines: null,
                    overflow: TextOverflow.visible,
                  ),
                ],
                if (timestamp != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _formatTimestamp(timestamp.toDate()),
                    style: AppTypography.labelSmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Emotional tag indicator
          if (emotionalTag != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: _getEmotionalTagColor(emotionalTag)
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getEmotionalTagIcon(emotionalTag),
                size: 16,
                color: _getEmotionalTagColor(emotionalTag),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 48,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No transactions yet',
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

  Color _getEmotionalTagColor(String tag) {
    switch (tag.toLowerCase()) {
      case 'stress':
        return AppColors.error;
      case 'celebration':
        return AppColors.success;
      case 'boredom':
        return AppColors.warning;
      default:
        return AppColors.textSecondary;
    }
  }

  IconData _getEmotionalTagIcon(String tag) {
    switch (tag.toLowerCase()) {
      case 'stress':
        return Icons.mood_bad;
      case 'celebration':
        return Icons.celebration;
      case 'boredom':
        return Icons.sentiment_neutral;
      default:
        return Icons.circle;
    }
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }

  String _formatTimestamp(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d').format(date);
    }
  }
}

