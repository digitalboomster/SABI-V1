import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../models/budget_envelope.dart';
import '../services/budget_storage_service.dart';

/// Add/Edit Envelope Screen - Form for creating or editing budget envelopes
class AddEditEnvelopeScreen extends StatefulWidget {
  final BudgetEnvelope? envelope; // If provided, edit mode; otherwise, create mode

  const AddEditEnvelopeScreen({super.key, this.envelope});

  @override
  State<AddEditEnvelopeScreen> createState() => _AddEditEnvelopeScreenState();
}

class _AddEditEnvelopeScreenState extends State<AddEditEnvelopeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  final BudgetStorageService _storage = BudgetStorageService();
  final _uuid = const Uuid();
  
  double _allocatedAmount = 0.0;
  double _protectionLevel = 0.5;
  bool _isLoading = false;

  final List<String> _categories = [
    'Food & Dining',
    'Transportation',
    'Shopping',
    'Bills & Utilities',
    'Entertainment',
    'Healthcare',
    'Education',
    'General',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.envelope != null) {
      _nameController.text = widget.envelope!.name;
      _categoryController.text = widget.envelope!.category;
      _allocatedAmount = widget.envelope!.allocatedAmount;
      _protectionLevel = widget.envelope!.protectionLevel;
    } else {
      _categoryController.text = _categories.first;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _saveEnvelope() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final envelopes = await _storage.getEnvelopes();
      final envelope = BudgetEnvelope(
        id: widget.envelope?.id ?? _uuid.v4(),
        name: _nameController.text.trim(),
        category: _categoryController.text,
        allocatedAmount: _allocatedAmount,
        spentAmount: widget.envelope?.spentAmount ?? 0.0, // Preserve spent amount in edit mode
        protectionLevel: _protectionLevel,
        createdAt: widget.envelope?.createdAt ?? DateTime.now(),
        lastUpdated: DateTime.now(),
      );

      if (widget.envelope != null) {
        // Edit mode: replace existing envelope
        final index = envelopes.indexWhere((e) => e.id == widget.envelope!.id);
        if (index != -1) {
          envelopes[index] = envelope;
        }
      } else {
        // Create mode: add new envelope
        envelopes.add(envelope);
      }

      await _storage.saveEnvelopes(envelopes);

      if (mounted) {
        Navigator.of(context).pop(true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.envelope != null ? 'Envelope updated' : 'Envelope created'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save envelope: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormatter = NumberFormat('#,##0.00');
    final isEditMode = widget.envelope != null;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          isEditMode ? 'Edit Envelope' : 'New Envelope',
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
                        label: 'Envelope Name',
                        hint: 'e.g., Groceries, Rent, Entertainment',
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter an envelope name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String>(
                        value: _categoryController.text,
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
                          if (value != null) {
                            setState(() {
                              _categoryController.text = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Allocated Amount',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '₦${currencyFormatter.format(_allocatedAmount)}',
                        style: AppTypography.titleLarge.copyWith(
                          color: AppColors.brandPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Slider(
                        value: _allocatedAmount,
                        min: 0,
                        max: 1000000,
                        divisions: 200,
                        label: '₦${currencyFormatter.format(_allocatedAmount)}',
                        onChanged: (value) {
                          setState(() {
                            _allocatedAmount = value;
                          });
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Protection Level',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '${(_protectionLevel * 100).toStringAsFixed(0)}%',
                        style: AppTypography.titleSmall.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        ),
                      ),
                      Slider(
                        value: _protectionLevel,
                        min: 0,
                        max: 1,
                        divisions: 20,
                        label: '${(_protectionLevel * 100).toStringAsFixed(0)}%',
                        onChanged: (value) {
                          setState(() {
                            _protectionLevel = value;
                          });
                        },
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'How protected this envelope is from spillover (0% = flexible, 100% = strict)',
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                OriginButton(
                  text: isEditMode ? 'Save Changes' : 'Create Envelope',
                  onPressed: _isLoading ? null : _saveEnvelope,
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
