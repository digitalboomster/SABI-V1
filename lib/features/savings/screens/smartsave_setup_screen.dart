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

/// SmartSave Setup Screen
/// Configure automated savings with pace selector and preview
class SmartSaveSetupScreen extends StatefulWidget {
  final SmartSaveProduct? product;

  const SmartSaveSetupScreen({
    super.key,
    this.product,
  });

  @override
  State<SmartSaveSetupScreen> createState() => _SmartSaveSetupScreenState();
}

class _SmartSaveSetupScreenState extends State<SmartSaveSetupScreen> {
  bool _isEnabled = true;
  SavingsPace _savingsPace = SavingsPace.medium;
  double _nextAutoSaveAmount = 15.75;
  DateTime _nextAutoSaveDate = DateTime.now().add(const Duration(days: 3));
  bool _showHowItWorks = false;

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
          'SmartSave Setup',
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

              // Enable SmartSave
              _buildEnableSection(isDark),
              const SizedBox(height: AppSpacing.lg),

              // Savings Pace
              _buildSavingsPaceSection(isDark),
              const SizedBox(height: AppSpacing.lg),

              // Next Auto-Save
              _buildNextAutoSaveSection(isDark),
              const SizedBox(height: AppSpacing.lg),

              // How It Works
              _buildHowItWorksSection(isDark),
              const SizedBox(height: AppSpacing.xl),

              // Save Button
              OriginButton(
                text: 'Save Changes',
                onPressed: () {
                  HapticFeedbackService.success();
                  Navigator.of(context).pop();
                },
                backgroundColor: AppColors.brandAmber,
                textColor: AppColors.charcoal,
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEnableSection(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.brandAmber.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ProductIcon(
              type: SavingsProductType.smartsave,
              size: 28,
              showBackground: false,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'Enable SmartSave',
              style: AppTypography.titleMedium.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Switch(
            value: _isEnabled,
            onChanged: (value) {
              HapticFeedbackService.light();
              setState(() => _isEnabled = value);
            },
            activeColor: AppColors.brandAmber,
          ),
        ],
      ),
    );
  }

  Widget _buildSavingsPaceSection(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose Your Savings Pace',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _buildPaceButton('Low', SavingsPace.low, isDark),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildPaceButton('Medium', SavingsPace.medium, isDark),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildPaceButton('High', SavingsPace.high, isDark),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            _getPaceDescription(),
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaceButton(String label, SavingsPace pace, bool isDark) {
    final isSelected = _savingsPace == pace;
    return GestureDetector(
      onTap: () {
        HapticFeedbackService.light();
        setState(() => _savingsPace = pace);
      },
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.brandPrimary
              : (isDark ? AppColors.darkSurface : AppColors.neutral100),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.brandPrimary
                : (isDark ? AppColors.darkBorder : AppColors.borderLight),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: isSelected
                  ? Colors.white
                  : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  String _getPaceDescription() {
    switch (_savingsPace) {
      case SavingsPace.low:
        return 'Low saves conservatively, minimizing impact on your daily spending.';
      case SavingsPace.medium:
        return 'Medium balances steady saving with minimal impact on your daily spending.';
      case SavingsPace.high:
        return 'High maximizes savings but may impact your spending flexibility.';
    }
  }

  Widget _buildNextAutoSaveSection(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Next Auto-Save',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₦${_formatCurrency(_nextAutoSaveAmount)}',
                style: AppTypography.displaySmall.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'on ${DateFormat('EEEE, MMM d').format(_nextAutoSaveDate)}',
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OriginButton(
                  text: 'Skip This Week',
                  onPressed: () {
                    HapticFeedbackService.light();
                    Navigator.pop(context);
                  },
                  isOutlined: true,
                  backgroundColor: Colors.transparent,
                  textColor: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: isDark ? AppColors.darkBorder : AppColors.borderLight,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              ),
              Expanded(
                child: OriginButton(
                  text: 'Edit Amount',
                  onPressed: () {
                    HapticFeedbackService.light();
                    _showAmountEditor(context);
                  },
                  isOutlined: true,
                  backgroundColor: Colors.transparent,
                  textColor: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHowItWorksSection(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedbackService.light();
              setState(() => _showHowItWorks = !_showHowItWorks);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'How SmartSave Works',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(
                  _showHowItWorks
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ],
            ),
          ),
          if (_showHowItWorks) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'SmartSave analyzes your spending patterns and automatically saves money when you have extra funds. It learns from your habits and adjusts savings amounts to maximize your savings without impacting your daily needs.',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }

  void _showAmountEditor(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Amount'),
        content: const Text('Amount editor coming soon.'),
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

enum SavingsPace {
  low,
  medium,
  high,
}

