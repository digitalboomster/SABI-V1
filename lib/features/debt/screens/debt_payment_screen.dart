import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../models/debt_item.dart';
import '../services/debt_storage_service.dart';

/// Debt Payment Screen - Record a payment and update debt balance
class DebtPaymentScreen extends StatefulWidget {
  final DebtItem debt;

  const DebtPaymentScreen({super.key, required this.debt});

  @override
  State<DebtPaymentScreen> createState() => _DebtPaymentScreenState();
}

class _DebtPaymentScreenState extends State<DebtPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final DebtStorageService _storage = DebtStorageService();
  DateTime? _paymentDate;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _paymentDate = DateTime.now();
    _amountController.text = widget.debt.minimumPayment.toStringAsFixed(0);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );

    if (picked != null) {
      setState(() {
        _paymentDate = picked;
      });
    }
  }

  Future<void> _recordPayment() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid payment amount')),
      );
      return;
    }

    if (amount > widget.debt.currentBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment amount cannot exceed current balance')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final debts = await _storage.getDebts();
      final index = debts.indexWhere((d) => d.id == widget.debt.id);
      if (index == -1) {
        throw Exception('Debt not found');
      }

      final updatedDebt = debts[index].copyWith(
        currentBalance: (debts[index].currentBalance - amount).clamp(0.0, double.infinity),
      );

      // If fully paid, set payoff date
      if (updatedDebt.currentBalance <= 0) {
        debts[index] = updatedDebt.copyWith(
          payoffDate: _paymentDate,
        );
      } else {
        debts[index] = updatedDebt;
      }

      await _storage.saveDebts(debts);

      if (mounted) {
        Navigator.of(context).pop(true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updatedDebt.currentBalance <= 0
                  ? 'Debt fully paid! 🎉'
                  : 'Payment recorded. Remaining balance: ₦${NumberFormat('#,##0.00').format(updatedDebt.currentBalance)}',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to record payment: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormatter = NumberFormat('#,##0.00');
    final dateFormatter = DateFormat('MMM d, yyyy');

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Record Payment',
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
                OriginCard(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.debt.name,
                        style: AppTypography.titleLarge.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Current Balance: ₦${currencyFormatter.format(widget.debt.currentBalance)}',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        'Minimum Payment: ₦${currencyFormatter.format(widget.debt.minimumPayment)}',
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                OriginCard(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OriginInputField(
                        controller: _amountController,
                        label: 'Payment Amount',
                        hint: '0',
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a payment amount';
                          }
                          final amount = double.tryParse(value.replaceAll(',', ''));
                          if (amount == null || amount <= 0) {
                            return 'Please enter a valid amount';
                          }
                          if (amount > widget.debt.currentBalance) {
                            return 'Payment cannot exceed current balance';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      GestureDetector(
                        onTap: _selectDate,
                        child: OriginInputField(
                          controller: TextEditingController(
                            text: _paymentDate != null ? dateFormatter.format(_paymentDate!) : '',
                          ),
                          label: 'Payment Date',
                          hint: 'Select payment date',
                          enabled: false,
                          suffixIcon: const Icon(Icons.calendar_today),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: OriginButton(
                              text: 'Pay Minimum',
                              isOutlined: true,
                              onPressed: () {
                                setState(() {
                                  _amountController.text = widget.debt.minimumPayment.toStringAsFixed(0);
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: OriginButton(
                              text: 'Pay Full Balance',
                              isOutlined: true,
                              onPressed: () {
                                setState(() {
                                  _amountController.text = widget.debt.currentBalance.toStringAsFixed(0);
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                OriginButton(
                  text: 'Record Payment',
                  icon: Icons.check_circle_outline,
                  onPressed: _isLoading ? null : _recordPayment,
                  isLoading: _isLoading,
                  isFullWidth: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
