import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/savings_product.dart';
import '../../../core/providers/savings_provider.dart';
import 'package:provider/provider.dart';

/// Create Vault Screen
/// Form with amount slider, lock duration buttons, and calculations
class CreateVaultScreen extends StatefulWidget {
  final double? initialAmount;
  final int? initialDuration;

  const CreateVaultScreen({
    super.key,
    this.initialAmount,
    this.initialDuration,
  });

  @override
  State<CreateVaultScreen> createState() => _CreateVaultScreenState();
}

class _CreateVaultScreenState extends State<CreateVaultScreen> {
  late double _amountToLock;
  late int _selectedLockDuration; // days
  bool _showPenaltyInfo = false;

  final List<int> _lockDurations = [30, 60, 90, 180, 360];

  double get _apy => 5.25; // Annual Percentage Yield
  double get _estimatedInterest => _amountToLock * (_apy / 100) * (_selectedLockDuration / 365);
  DateTime get _maturityDate => DateTime.now().add(Duration(days: _selectedLockDuration));
  double get _earlyBreakPenalty => 0.02; // 2%

  @override
  void initState() {
    super.initState();
    _amountToLock = widget.initialAmount ?? 1000.0;
    _selectedLockDuration = widget.initialDuration ?? 90;
  }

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
          'Create a New Vault',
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

              // Amount to Lock
              _buildAmountSection(isDark),
              const SizedBox(height: AppSpacing.xl),

              // Lock Duration
              _buildLockDurationSection(isDark),
              const SizedBox(height: AppSpacing.xl),

              // Vault Details
              _buildVaultDetails(isDark),
              const SizedBox(height: AppSpacing.lg),

              // Early Withdrawal Penalty
              _buildPenaltySection(isDark),
              const SizedBox(height: AppSpacing.xl),

              // Create Button
              OriginButton(
                text: 'Create & Lock Vault',
                onPressed: _createVault,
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

  Widget _buildAmountSection(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Amount to lock',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OriginCard(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Column(
            children: [
              Text(
                '₦${_formatCurrency(_amountToLock)}',
                style: AppTypography.displayMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Slider(
                value: _amountToLock,
                min: 1000,
                max: 10000000,
                divisions: 100,
                activeColor: AppColors.brandAmber,
                onChanged: (value) {
                  setState(() => _amountToLock = value);
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '₦1,000',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '₦10,000,000',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLockDurationSection(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Lock duration',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: _lockDurations.map((days) {
            final isSelected = _selectedLockDuration == days;
            return GestureDetector(
              onTap: () {
                HapticFeedbackService.light();
                setState(() => _selectedLockDuration = days);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.brandAmber
                      : (isDark ? AppColors.darkSurface : AppColors.neutral100),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.brandAmber
                        : (isDark ? AppColors.darkBorder : AppColors.borderLight),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Text(
                  '$days Days',
                  style: AppTypography.bodyMedium.copyWith(
                    color: isSelected
                        ? AppColors.charcoal
                        : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildVaultDetails(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vault Details',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildDetailRow(
            'Annual Percentage Yield (APY)',
            '${_apy.toStringAsFixed(2)}%',
            AppColors.success,
            isDark,
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildDetailRow(
            'Estimated Interest',
            '₦${_formatCurrency(_estimatedInterest)}',
            null,
            isDark,
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildDetailRow(
            'Maturity Date',
            DateFormat('MMM d, yyyy').format(_maturityDate),
            null,
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, Color? valueColor, bool isDark) {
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
            color: valueColor ?? (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildPenaltySection(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedbackService.light();
              setState(() => _showPenaltyInfo = !_showPenaltyInfo);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Early Withdrawal Penalty',
                  style: AppTypography.titleSmall.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(
                  _showPenaltyInfo
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ],
            ),
          ),
          if (_showPenaltyInfo) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Breaking the lock early will incur a ${(_earlyBreakPenalty * 100).toStringAsFixed(1)}% penalty on the locked amount. This penalty is deducted from your balance at the time of early withdrawal.',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _createVault() async {
    HapticFeedbackService.success();
    
    final provider = context.read<SavingsProvider>();
    final userId = 'demo-user'; // TODO: Get from auth
    
    final vault = VaultProduct(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      balance: _amountToLock,
      lockDurationDays: _selectedLockDuration,
      earlyBreakPenalty: _earlyBreakPenalty,
      interestRate: _apy / 100,
      createdAt: DateTime.now(),
      maturityDate: _maturityDate,
    );

    try {
      await provider.createProduct(vault);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating vault: $e')),
        );
      }
    }
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}

