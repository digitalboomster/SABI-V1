import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/savings_product.dart';
import '../widgets/product_icon.dart';

/// Rebalancing Suggestions Screen
/// Shows AI suggestions to move money between products for optimal yield
class RebalancingSuggestionsScreen extends StatefulWidget {
  const RebalancingSuggestionsScreen({super.key});

  @override
  State<RebalancingSuggestionsScreen> createState() => _RebalancingSuggestionsScreenState();
}

class _RebalancingSuggestionsScreenState extends State<RebalancingSuggestionsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
          'Rebalancing Suggestions',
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),

              // Current Suggestion
              _buildCurrentSuggestion(isDark),
              const SizedBox(height: AppSpacing.xl),

              // History
              _buildHistory(isDark),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentSuggestion(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Boost Your Long-Term Yield',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Market conditions are favorable for higher returns in Vaults. Move ₦500 from FlexiSave to Long-Term Vault to increase your yield by an estimated 0.5%.',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          
          // Visual Flow
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildProductIcon(SavingsProductType.flexisave, 'FlexiSave', isDark),
              const SizedBox(width: AppSpacing.md),
              Icon(
                Icons.arrow_forward_rounded,
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.md),
              _buildProductIcon(SavingsProductType.vault, 'Vaults', isDark),
            ],
          ),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Action Buttons
          OriginButton(
            text: 'Approve Rebalance',
            onPressed: () async {
              HapticFeedbackService.success();
              // Show confirmation dialog
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Confirm Rebalance'),
                  content: const Text('This will move ₦500 from FlexiSave to Vault. Continue?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Confirm'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Rebalancing completed successfully')),
                );
                Navigator.pop(context);
              }
            },
            backgroundColor: AppColors.brandAmber,
            textColor: AppColors.charcoal,
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Suggestion dismissed')),
                );
                Navigator.pop(context);
              },
              child: Text(
                'Dismiss Suggestion',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductIcon(SavingsProductType type, String label, bool isDark) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.neutral100,
            shape: BoxShape.circle,
          ),
          child: ProductIcon(
            type: type,
            size: 32,
            showBackground: false,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildHistory(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'History',
              style: AppTypography.titleMedium.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.tune_rounded),
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  builder: (context) => Container(
                    padding: const EdgeInsets.all(AppSpacing.cardPadding),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.filter_list),
                          title: const Text('Filter by Type'),
                          onTap: () => Navigator.pop(context),
                        ),
                        ListTile(
                          leading: const Icon(Icons.date_range),
                          title: const Text('Filter by Date'),
                          onTap: () => Navigator.pop(context),
                        ),
                        ListTile(
                          leading: const Icon(Icons.close),
                          title: const Text('Close'),
                          onTap: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                );
              },
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _buildHistoryItem(
          'Improve Liquidity',
          DateTime(2024, 3, 15),
          SuggestionStatus.approved,
          Icons.trending_up_rounded,
          isDark,
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildHistoryItem(
          'Protect Against...',
          DateTime(2024, 2, 28),
          SuggestionStatus.dismissed,
          Icons.shield_rounded,
          isDark,
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildHistoryItem(
          'Increase Yield by 0.25%',
          DateTime(2024, 2, 10),
          SuggestionStatus.expired,
          Icons.local_fire_department_rounded,
          isDark,
        ),
      ],
    );
  }

  Widget _buildHistoryItem(
    String title,
    DateTime date,
    SuggestionStatus status,
    IconData icon,
    bool isDark,
  ) {
    Color statusColor;
    String statusText;
    
    switch (status) {
      case SuggestionStatus.approved:
        statusColor = AppColors.success;
        statusText = 'Approved';
        break;
      case SuggestionStatus.dismissed:
        statusColor = isDark ? AppColors.darkSurface : AppColors.neutral100;
        statusText = 'Dismissed';
        break;
      case SuggestionStatus.expired:
        statusColor = const Color(0xFFD97706);
        statusText = 'Expired';
        break;
    }

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: statusColor,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('MMM d, yyyy').format(date),
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: statusColor.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              statusText,
              style: AppTypography.labelSmall.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum SuggestionStatus {
  approved,
  dismissed,
  expired,
}

