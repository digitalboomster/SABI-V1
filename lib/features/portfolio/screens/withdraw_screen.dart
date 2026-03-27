import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../services/virtual_wallet_service.dart';
import '../models/virtual_wallet.dart';

/// Withdraw Screen - Withdraw virtual capital from wallet
/// Following Goals screen pattern for consistent UI
class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _walletService = VirtualWalletService();
  bool _isLoading = false;
  VirtualWallet? _currentWallet;

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadWallet() async {
    try {
      final wallet = await _walletService.getOrCreateWallet();
      if (mounted) {
        setState(() {
          _currentWallet = wallet;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load wallet: ${e.toString()}')),
        );
      }
    }
  }

  void _setMaxAmount() {
    final balance = _currentWallet?.availableCash ?? 0.0;
    setState(() {
      _amountController.text = NumberFormat('#,##0').format(balance);
    });
  }

  Future<void> _withdrawFunds() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.replaceAll(',', '').replaceAll('₦', '').trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    final availableCash = _currentWallet?.availableCash ?? 0.0;
    if (amount > availableCash) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Insufficient balance')),
      );
      return;
    }

    if (amount < 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minimum withdrawal is ₦1,000')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _walletService.withdrawCash(amount);
      
      if (mounted) {
        Navigator.of(context).pop(true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('₦${NumberFormat('#,##0').format(amount)} withdrawn successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to withdraw funds: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final availableCash = _currentWallet?.availableCash ?? 0.0;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral0,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Withdraw Funds',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroBanner(isDark),
                const SizedBox(height: AppSpacing.xxl),
                _buildCurrentBalance(isDark),
                const SizedBox(height: AppSpacing.xxl),
                _buildAmountInput(isDark),
                const SizedBox(height: AppSpacing.md),
                if (availableCash > 0)
                  OriginButton(
                    text: 'Withdraw All (₦${NumberFormat('#,##0').format(availableCash)})',
                    onPressed: _setMaxAmount,
                    isOutlined: true,
                    textColor: isDark ? AppColors.brandMint : AppColors.brandPrimary,
                    isFullWidth: true,
                  ),
                const SizedBox(height: AppSpacing.xxl),
                OriginButton(
                  text: 'Withdraw',
                  onPressed: _isLoading ? null : _withdrawFunds,
                  isLoading: _isLoading,
                  backgroundColor: AppColors.brandCoral,
                  textColor: AppColors.neutral0,
                  isFullWidth: true,
                ),
                const SizedBox(height: AppSpacing.xxxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.brandCoral.withOpacity(0.15),
              AppColors.brandPrimary.withOpacity(0.15),
            ],
          ),
          borderRadius: BorderRadius.circular(AppSpacing.cardBorderRadius),
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.brandCoral.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.call_made,
                color: AppColors.brandCoral,
                size: 32,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Withdraw funds',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Move capital back to your wallet',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentBalance(bool isDark) {
    final balance = _currentWallet?.availableCash ?? 0.0;
    final totalValue = _currentWallet?.totalValue ?? 0.0;
    final investedAmount = _currentWallet?.investedAmount ?? 0.0;

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Available Balance',
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '₦${NumberFormat('#,##0').format(balance)}',
            style: AppTypography.headlineLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(color: isDark ? AppColors.darkBorder : AppColors.borderLight),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Invested Amount',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              Text(
                '₦${NumberFormat('#,##0').format(investedAmount)}',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Portfolio Value',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              Text(
                '₦${NumberFormat('#,##0').format(totalValue)}',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAmountInput(bool isDark) {
    final availableCash = _currentWallet?.availableCash ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OriginInputField(
          controller: _amountController,
          label: 'Amount to Withdraw',
          hint: 'Enter amount (e.g., 100000)',
          keyboardType: TextInputType.number,
          prefixIcon: Icon(
            Icons.currency_exchange,
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            TextInputFormatter.withFunction((oldValue, newValue) {
              if (newValue.text.isEmpty) {
                return newValue;
              }
              final value = int.tryParse(newValue.text);
              if (value == null) return oldValue;
              final formatted = NumberFormat('#,##0').format(value);
              return TextEditingValue(
                text: formatted,
                selection: TextSelection.collapsed(offset: formatted.length),
              );
            }),
          ],
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter an amount';
            }
            final amount = double.tryParse(value.replaceAll(',', ''));
            if (amount == null || amount <= 0) {
              return 'Please enter a valid amount';
            }
            if (amount > availableCash) {
              return 'Insufficient balance';
            }
            if (amount < 1000) {
              return 'Minimum withdrawal is ₦1,000';
            }
            return null;
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Minimum: ₦1,000 • Available: ₦${NumberFormat('#,##0').format(availableCash)}',
          style: AppTypography.bodySmall.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

