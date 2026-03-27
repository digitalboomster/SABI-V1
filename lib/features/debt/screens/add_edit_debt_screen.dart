import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../models/debt_item.dart';
import '../services/debt_storage_service.dart';

/// Add/Edit Debt Screen - Form for creating or editing debt items
class AddEditDebtScreen extends StatefulWidget {
  final DebtItem? debt; // If provided, edit mode; otherwise, create mode

  const AddEditDebtScreen({super.key, this.debt});

  @override
  State<AddEditDebtScreen> createState() => _AddEditDebtScreenState();
}

class _AddEditDebtScreenState extends State<AddEditDebtScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final DebtStorageService _storage = DebtStorageService();
  final _uuid = const Uuid();
  
  double _principal = 0.0;
  double _currentBalance = 0.0;
  double _interestRate = 0.0;
  double _minimumPayment = 0.0;
  DateTime? _dueDate;
  DebtType _debtType = DebtType.other;
  bool _isLoading = false;
  
  // Informal debt fields
  bool _isInformal = false;
  final _counterpartyNameController = TextEditingController();
  final _relationshipController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.debt != null) {
      _nameController.text = widget.debt!.name;
      _principal = widget.debt!.principal;
      _currentBalance = widget.debt!.currentBalance;
      _interestRate = widget.debt!.interestRate;
      _minimumPayment = widget.debt!.minimumPayment;
      _dueDate = widget.debt!.dueDate;
      _debtType = widget.debt!.type;
      _isInformal = widget.debt!.isInformal;
      _counterpartyNameController.text = widget.debt!.counterpartyName ?? '';
      _relationshipController.text = widget.debt!.relationship ?? '';
      _notesController.text = widget.debt!.notes ?? '';
    } else {
      _dueDate = DateTime.now().add(const Duration(days: 30));
    }
  }
  
  @override
  void dispose() {
    _nameController.dispose();
    _counterpartyNameController.dispose();
    _relationshipController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 10)), // 10 years
    );

    if (picked != null) {
      setState(() {
        _dueDate = picked;
      });
    }
  }

  Future<void> _saveDebt() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dueDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a due date')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final debts = await _storage.getDebts();
      final debt = DebtItem(
        id: widget.debt?.id ?? _uuid.v4(),
        name: _nameController.text.trim(),
        principal: _principal,
        currentBalance: _currentBalance,
        interestRate: _interestRate,
        minimumPayment: _minimumPayment,
        dueDate: _dueDate!,
        payoffDate: widget.debt?.payoffDate,
        type: _debtType,
        createdAt: widget.debt?.createdAt ?? DateTime.now(),
        isInformal: _isInformal,
        counterpartyName: _isInformal ? _counterpartyNameController.text.trim() : null,
        relationship: _isInformal ? _relationshipController.text.trim() : null,
        notes: _isInformal ? _notesController.text.trim() : null,
      );

      if (widget.debt != null) {
        // Edit mode: replace existing debt
        final index = debts.indexWhere((d) => d.id == widget.debt!.id);
        if (index != -1) {
          debts[index] = debt;
        }
      } else {
        // Create mode: add new debt
        debts.add(debt);
      }

      await _storage.saveDebts(debts);

      if (mounted) {
        Navigator.of(context).pop(true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.debt != null ? 'Debt updated' : 'Debt created'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save debt: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormatter = NumberFormat('#,##0.00');
    final dateFormatter = DateFormat('MMM d, yyyy');
    final isEditMode = widget.debt != null;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          isEditMode ? 'Edit Debt' : 'New Debt',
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
                      OriginInputField(
                        controller: _nameController,
                        label: 'Debt Name',
                        hint: 'e.g., Credit Card, Car Loan, Mortgage',
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a debt name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Debt Type',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: DebtType.values.map((type) {
                          final isSelected = _debtType == type;
                          return GestureDetector(
                            onTap: () => setState(() => _debtType = type),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.brandPrimary.withOpacity(0.12)
                                    : (isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceHigh),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.brandPrimary
                                      : (isDark ? AppColors.darkBorder : AppColors.borderLight),
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Text(
                                type.name.replaceAll(RegExp(r'([A-Z])'), r' $1').trim(),
                                style: AppTypography.bodyMedium.copyWith(
                                  color: isSelected
                                      ? AppColors.brandPrimary
                                      : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
                                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      // Informal Debt Toggle
                      Row(
                        children: [
                          Checkbox(
                            value: _isInformal,
                            onChanged: (value) {
                              setState(() {
                                _isInformal = value ?? false;
                                if (_isInformal) {
                                  _debtType = DebtType.informal;
                                }
                              });
                            },
                            activeColor: AppColors.brandPrimary,
                          ),
                          Expanded(
                            child: Text(
                              'This is an informal debt (owed to friend/family)',
                              style: AppTypography.bodyMedium.copyWith(
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_isInformal) ...[
                        const SizedBox(height: AppSpacing.md),
                        OriginInputField(
                          controller: _counterpartyNameController,
                          label: 'Person\'s Name',
                          hint: 'e.g., John, Mary, Uncle Tunde',
                          validator: _isInformal
                              ? (value) => value?.isEmpty ?? true ? 'Required for informal debt' : null
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        OriginInputField(
                          controller: _relationshipController,
                          label: 'Relationship',
                          hint: 'e.g., Friend, Family, Colleague',
                        ),
                        const SizedBox(height: AppSpacing.md),
                        OriginInputField(
                          controller: _notesController,
                          label: 'Notes (Optional)',
                          hint: 'Any additional context about this debt',
                          maxLines: 3,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      _buildAmountSlider('Principal Amount', _principal, (v) => _principal = v, currencyFormatter, isDark),
                      const SizedBox(height: AppSpacing.md),
                      _buildAmountSlider('Current Balance', _currentBalance, (v) => _currentBalance = v, currencyFormatter, isDark),
                      const SizedBox(height: AppSpacing.md),
                      _buildAmountSlider('Interest Rate (%)', _interestRate, (v) => _interestRate = v, currencyFormatter, isDark, max: 50),
                      const SizedBox(height: AppSpacing.md),
                      _buildAmountSlider('Minimum Payment', _minimumPayment, (v) => _minimumPayment = v, currencyFormatter, isDark),
                      const SizedBox(height: AppSpacing.md),
                      GestureDetector(
                        onTap: _selectDate,
                        child: OriginInputField(
                          controller: TextEditingController(
                            text: _dueDate != null ? dateFormatter.format(_dueDate!) : '',
                          ),
                          label: 'Next Due Date',
                          hint: 'Select due date',
                          enabled: false,
                          suffixIcon: const Icon(Icons.calendar_today),
                          validator: (value) {
                            if (_dueDate == null) {
                              return 'Please select a due date';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                OriginButton(
                  text: isEditMode ? 'Save Changes' : 'Create Debt',
                  onPressed: _isLoading ? null : _saveDebt,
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

  Widget _buildAmountSlider(
    String label,
    double value,
    ValueChanged<double> onChanged,
    NumberFormat formatter,
    bool isDark, {
    double max = 1000000,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          label.contains('%') ? '${value.toStringAsFixed(1)}%' : '₦${formatter.format(value)}',
          style: AppTypography.titleMedium.copyWith(
            color: AppColors.brandPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        Slider(
          value: value,
          min: 0,
          max: max,
          divisions: (max / 1000).round(),
          label: label.contains('%') ? '${value.toStringAsFixed(1)}%' : '₦${formatter.format(value)}',
          onChanged: onChanged,
        ),
      ],
    );
  }
}
