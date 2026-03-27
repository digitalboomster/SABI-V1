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

/// Product Settings Screen
/// Configure product-specific settings like notifications, auto-save, etc.
class ProductSettingsScreen extends StatefulWidget {
  final SavingsProduct product;

  const ProductSettingsScreen({
    super.key,
    required this.product,
  });

  @override
  State<ProductSettingsScreen> createState() => _ProductSettingsScreenState();
}

class _ProductSettingsScreenState extends State<ProductSettingsScreen> {
  bool _notificationsEnabled = true;
  bool _autoSaveEnabled = false;
  bool _lowBalanceAlerts = true;
  double _lowBalanceThreshold = 10000.0;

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
          'Settings',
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

              // Product Header
              _buildProductHeader(isDark),
              const SizedBox(height: AppSpacing.xl),

              // Notification Settings
              _buildNotificationSettings(isDark),
              const SizedBox(height: AppSpacing.lg),

              // Auto-Save Settings
              if (widget.product.type == SavingsProductType.flexisave ||
                  widget.product.type == SavingsProductType.smartsave)
                _buildAutoSaveSettings(isDark),
              if (widget.product.type == SavingsProductType.flexisave ||
                  widget.product.type == SavingsProductType.smartsave)
                const SizedBox(height: AppSpacing.lg),

              // Alerts Settings
              _buildAlertsSettings(isDark),
              const SizedBox(height: AppSpacing.xl),

              // Danger Zone
              _buildDangerZone(isDark),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductHeader(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          ProductIcon(
            type: widget.product.type,
            size: 48,
            showBackground: true,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.product.getSummary().productName,
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₦${_formatCurrency(widget.product.balance)}',
                  style: AppTypography.bodyMedium.copyWith(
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

  Widget _buildNotificationSettings(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Notifications',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildSwitchTile(
            'Enable Notifications',
            'Get notified about transactions and updates',
            _notificationsEnabled,
            (value) => setState(() => _notificationsEnabled = value),
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildAutoSaveSettings(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Auto-Save',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildSwitchTile(
            'Enable Auto-Save',
            'Automatically save money based on your spending patterns',
            _autoSaveEnabled,
            (value) => setState(() => _autoSaveEnabled = value),
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildAlertsSettings(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Balance Alerts',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildSwitchTile(
            'Low Balance Alerts',
            'Get notified when balance falls below threshold',
            _lowBalanceAlerts,
            (value) => setState(() => _lowBalanceAlerts = value),
            isDark,
          ),
          if (_lowBalanceAlerts) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Alert Threshold',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Slider(
              value: _lowBalanceThreshold,
              min: 1000,
              max: 100000,
              divisions: 99,
              activeColor: AppColors.brandPrimary,
              onChanged: (value) {
                setState(() => _lowBalanceThreshold = value);
              },
            ),
            Text(
              '₦${_formatCurrency(_lowBalanceThreshold)}',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDangerZone(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Danger Zone',
            style: AppTypography.titleSmall.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OriginButton(
            text: 'Close Product',
            onPressed: () {
              HapticFeedbackService.medium();
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete Product'),
                  content: const Text('Are you sure you want to delete this product? This action cannot be undone.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Product deleted')),
                        );
                        Navigator.pop(context);
                      },
                      style: TextButton.styleFrom(foregroundColor: AppColors.error),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
            },
            backgroundColor: AppColors.error,
            textColor: Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
    bool isDark,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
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
                subtitle,
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: AppColors.brandPrimary,
        ),
      ],
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}

