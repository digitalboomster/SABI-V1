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

/// Add Funds Screen - Add virtual capital to wallet
/// Following Goals screen pattern for consistent UI
class AddFundsScreen extends StatefulWidget {
  final double? initialAmount;

  const AddFundsScreen({
    super.key,
    this.initialAmount,
  });

  @override
  State<AddFundsScreen> createState() => _AddFundsScreenState();
}

class _AddFundsScreenState extends State<AddFundsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _walletService = VirtualWalletService();
  bool _isLoading = false;
  VirtualWallet? _currentWallet;

  final List<_QuickAmount> _quickAmounts = const [
    _QuickAmount(amount: 50000, label: '₦50K'),
    _QuickAmount(amount: 100000, label: '₦100K'),
    _QuickAmount(amount: 250000, label: '₦250K'),
    _QuickAmount(amount: 500000, label: '₦500K'),
    _QuickAmount(amount: 1000000, label: '₦1M'),
    _QuickAmount(amount: 2500000, label: '₦2.5M'),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialAmount != null && widget.initialAmount! > 0) {
      _amountController.text = NumberFormat('#,##0').format(widget.initialAmount);
    }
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

  void _setQuickAmount(double amount) {
    setState(() {
      _amountController.text = NumberFormat('#,##0').format(amount);
    });
  }

  Future<void> _addFunds() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.replaceAll(',', '').replaceAll('₦', '').trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    if (amount < 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minimum amount is ₦1,000')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _walletService.addCash(amount);
      
      if (mounted) {
        Navigator.of(context).pop(true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('₦${NumberFormat('#,##0').format(amount)} added successfully'),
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
            content: Text('Failed to add funds: ${e.toString()}'),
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
          'Add Funds',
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
                _buildQuickAmounts(isDark),
                const SizedBox(height: AppSpacing.xxl),
                _buildAmountInput(isDark),
                const SizedBox(height: AppSpacing.xxl),
                OriginButton(
                  text: 'Add Funds',
                  onPressed: _isLoading ? null : _addFunds,
                  isLoading: _isLoading,
                  backgroundColor: AppColors.brandMint,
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
              AppColors.brandMint.withOpacity(0.15),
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
                color: AppColors.brandMint.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.account_balance_wallet,
                color: AppColors.brandMint,
                size: 32,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fund your wallet',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Add virtual capital to start investing',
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

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Current Balance',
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

  Widget _buildQuickAmounts(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Amounts',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: _quickAmounts.map((quick) {
            return _QuickAmountChip(
              quick: quick,
              isDark: isDark,
              onTap: () => _setQuickAmount(quick.amount),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAmountInput(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OriginInputField(
          controller: _amountController,
          label: 'Amount to Add',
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
            if (amount < 1000) {
              return 'Minimum amount is ₦1,000';
            }
            return null;
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Minimum: ₦1,000',
          style: AppTypography.bodySmall.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _QuickAmount {
  final double amount;
  final String label;

  const _QuickAmount({
    required this.amount,
    required this.label,
  });
}

class _QuickAmountChip extends StatelessWidget {
  final _QuickAmount quick;
  final bool isDark;
  final VoidCallback onTap;

  const _QuickAmountChip({
    required this.quick,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.neutral50,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.borderLight,
          ),
        ),
        child: Text(
          quick.label,
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

