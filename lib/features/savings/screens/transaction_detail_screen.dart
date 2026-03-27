import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/savings_product.dart';
import '../widgets/product_icon.dart';
import 'receipts_vault_screen.dart';

/// Transaction Detail Screen
/// Shows full transaction details with receipt, tags, and actions
class TransactionDetailScreen extends StatefulWidget {
  final Map<String, dynamic> transaction;
  final SavingsProduct? product;

  const TransactionDetailScreen({
    super.key,
    required this.transaction,
    this.product,
  });

  @override
  State<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    final amount = (widget.transaction['amount'] as num?)?.toDouble() ?? 0.0;
    final type = widget.transaction['type'] as String? ?? 'deposit';
    final date = widget.transaction['date'] != null
        ? (widget.transaction['date'] as Timestamp).toDate()
        : DateTime.now();
    final description = widget.transaction['description'] as String? ?? '';
    final category = widget.transaction['category'] as String?;
    final tags = (widget.transaction['tags'] as List<dynamic>?)?.cast<String>() ?? [];

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
        ),
        title: Text(
          'Transaction Details',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              HapticFeedbackService.light();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Receipt shared')),
              );
            },
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),

              // Amount Card
              _buildAmountCard(amount, type, isDark),
              const SizedBox(height: AppSpacing.lg),

              // Transaction Info
              _buildTransactionInfo(date, description, category, isDark),
              const SizedBox(height: AppSpacing.lg),

              // Product Info
              if (widget.product != null) ...[
                _buildProductInfo(widget.product!, isDark),
                const SizedBox(height: AppSpacing.lg),
              ],

              // Tags
              if (tags.isNotEmpty) ...[
                _buildTagsSection(tags, isDark),
                const SizedBox(height: AppSpacing.lg),
              ],

              // Receipt Actions
              _buildReceiptActions(isDark),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAmountCard(double amount, String type, bool isDark) {
    final isDeposit = type == 'deposit';
    final color = isDeposit ? AppColors.success : AppColors.error;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        children: [
          Text(
            isDeposit ? 'Deposit' : 'Withdrawal',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${isDeposit ? '+' : '-'}₦${_formatCurrency(amount)}',
            style: AppTypography.displayLarge.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionInfo(DateTime date, String description, String? category, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Transaction Information',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildInfoRow('Date', DateFormat('MMM d, yyyy • h:mm a').format(date), isDark),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow('Description', description, isDark),
          if (category != null) ...[
            const SizedBox(height: AppSpacing.sm),
            _buildInfoRow('Category', category, isDark),
          ],
        ],
      ),
    );
  }

  Widget _buildProductInfo(SavingsProduct product, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          ProductIcon(
            type: product.type,
            size: 40,
            showBackground: true,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.getSummary().productName,
                  style: AppTypography.titleSmall.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Balance: ₦${_formatCurrency(product.balance)}',
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTagsSection(List<String> tags, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tags',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: tags.map((tag) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.brandPrimary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.brandPrimary.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  tag,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.brandPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptActions(bool isDark) {
    return Column(
      children: [
        OriginButton(
          text: 'View Receipt',
          onPressed: () {
            HapticFeedbackService.light();
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const ReceiptsVaultScreen(),
              ),
            );
          },
          backgroundColor: AppColors.brandPrimary,
          textColor: Colors.white,
        ),
        const SizedBox(height: AppSpacing.sm),
        OriginButton(
          text: 'Edit Transaction',
          onPressed: () {
            HapticFeedbackService.light();
            _showEditDialog(context);
          },
          isOutlined: true,
          backgroundColor: Colors.transparent,
          textColor: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, bool isDark) {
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

  void _showEditDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Transaction'),
        content: const Text('Transaction editing coming soon.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

