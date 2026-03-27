import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../models/budget_obligation.dart';
import '../services/budget_storage_service.dart';
import '../services/budget_goals_integration_service.dart';

/// Add/Edit Obligation Screen - Form for creating or editing budget obligations
class AddEditObligationScreen extends StatefulWidget {
  final BudgetObligation? obligation; // If provided, edit mode; otherwise, create mode

  const AddEditObligationScreen({super.key, this.obligation});

  @override
  State<AddEditObligationScreen> createState() => _AddEditObligationScreenState();
}

class _AddEditObligationScreenState extends State<AddEditObligationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final BudgetStorageService _storage = BudgetStorageService();
  final _uuid = const Uuid();
  
  double _amount = 0.0;
  ObligationFrequency _frequency = ObligationFrequency.monthly;
  ObligationPriority _priority = ObligationPriority.medium;
  DateTime? _nextDueDate;
  String? _category;
  bool _isLoading = false;

  final List<String> _categories = [
    'Rent',
    'Utilities',
    'Insurance',
    'Subscriptions',
    'Loan Payments',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.obligation != null) {
      _nameController.text = widget.obligation!.name;
      _amount = widget.obligation!.amount;
      _frequency = widget.obligation!.frequency;
      _priority = widget.obligation!.priority;
      _nextDueDate = widget.obligation!.nextDueDate;
      _category = widget.obligation!.category;
    } else {
      _nextDueDate = DateTime.now().add(const Duration(days: 30));
      _category = _categories.first;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDueDate ?? now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 5)), // 5 years
    );

    if (picked != null) {
      setState(() {
        _nextDueDate = picked;
      });
    }
  }

  Future<void> _saveObligation() async {
    if (!_formKey.currentState!.validate()) return;
    if (_nextDueDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a due date')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final obligations = await _storage.getObligations();
      final obligation = BudgetObligation(
        id: widget.obligation?.id ?? _uuid.v4(),
        name: _nameController.text.trim(),
        amount: _amount,
        frequency: _frequency,
        nextDueDate: _nextDueDate!,
        lastPaidDate: widget.obligation?.lastPaidDate,
        priority: _priority,
        category: _category,
        isPaid: widget.obligation?.isPaid ?? false,
        createdAt: widget.obligation?.createdAt ?? DateTime.now(),
      );

      if (widget.obligation != null) {
        // Edit mode: replace existing obligation
        final index = obligations.indexWhere((o) => o.id == widget.obligation!.id);
        if (index != -1) {
          obligations[index] = obligation;
        }
      } else {
        // Create mode: add new obligation
        obligations.add(obligation);
      }

      await _storage.saveObligations(obligations);

      // Trigger budget→goals integration
      try {
        final integrationService = BudgetGoalsIntegrationService();
        await integrationService.onObligationsChanged();
      } catch (e) {
        // Integration failure shouldn't block save
        debugPrint('Budget→Goals integration failed: $e');
      }

      if (mounted) {
        Navigator.of(context).pop(true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.obligation != null ? 'Obligation updated' : 'Obligation created'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save obligation: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormatter = NumberFormat('#,##0.00');
    final dateFormatter = DateFormat('MMM d, yyyy');
    final isEditMode = widget.obligation != null;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          isEditMode ? 'Edit Obligation' : 'New Obligation',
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
                        label: 'Obligation Name',
                        hint: 'e.g., Rent, Netflix, Car Loan',
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter an obligation name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Amount',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '₦${currencyFormatter.format(_amount)}',
                        style: AppTypography.titleLarge.copyWith(
                          color: AppColors.brandPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Slider(
                        value: _amount,
                        min: 0,
                        max: 500000,
                        divisions: 500,
                        label: '₦${currencyFormatter.format(_amount)}',
                        onChanged: (value) {
                          setState(() {
                            _amount = value;
                          });
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Frequency',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: ObligationFrequency.values.map((freq) {
                          final isSelected = _frequency == freq;
                          return GestureDetector(
                            onTap: () => setState(() => _frequency = freq),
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
                                freq.name.replaceAll(RegExp(r'([A-Z])'), r' $1').trim(),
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
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Priority',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: ObligationPriority.values.map((priority) {
                          final isSelected = _priority == priority;
                          return GestureDetector(
                            onTap: () => setState(() => _priority = priority),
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
                                priority.name[0].toUpperCase() + priority.name.substring(1),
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
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String>(
                        value: _category,
                        decoration: InputDecoration(
                          labelText: 'Category',
                          labelStyle: AppTypography.bodyMedium.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: isDark ? AppColors.darkBorder : AppColors.borderLight,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: isDark ? AppColors.darkBorder : AppColors.borderLight,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.brandPrimary,
                              width: 2,
                            ),
                          ),
                        ),
                        items: _categories.map((category) {
                          return DropdownMenuItem(
                            value: category,
                            child: Text(
                              category,
                              style: AppTypography.bodyMedium.copyWith(
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _category = value;
                          });
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      GestureDetector(
                        onTap: _selectDate,
                        child: OriginInputField(
                          controller: TextEditingController(
                            text: _nextDueDate != null ? dateFormatter.format(_nextDueDate!) : '',
                          ),
                          label: 'Next Due Date',
                          hint: 'Select due date',
                          enabled: false,
                          suffixIcon: const Icon(Icons.calendar_today),
                          validator: (value) {
                            if (_nextDueDate == null) {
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
                  text: isEditMode ? 'Save Changes' : 'Create Obligation',
                  onPressed: _isLoading ? null : _saveObligation,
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
