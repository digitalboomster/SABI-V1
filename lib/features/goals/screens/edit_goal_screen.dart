import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/di/service_locator.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../models/goal.dart';
import '../repositories/goals_repository.dart';
import '../services/goals_portfolio_integration_service.dart';

/// Edit Goal Screen - Edit an existing investment goal
class EditGoalScreen extends StatefulWidget {
  final Goal goal;

  const EditGoalScreen({super.key, required this.goal});

  @override
  State<EditGoalScreen> createState() => _EditGoalScreenState();
}

class _EditGoalScreenState extends State<EditGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final IGoalsRepository _goalsRepository = ServiceLocator().goalsRepository;
  DateTime? _selectedDate;
  GoalType? _selectedType;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.goal.title;
    _descriptionController.text = widget.goal.description;
    _amountController.text = widget.goal.targetAmount.toStringAsFixed(0);
    _selectedDate = widget.goal.targetDate;
    _selectedType = widget.goal.type;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now.add(const Duration(days: 365)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 50)), // 50 years
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _saveGoal() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a goal type')),
      );
      return;
    }
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a target date')),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final updatedGoal = Goal(
        id: widget.goal.id,
        title: _titleController.text,
        description: _descriptionController.text,
        type: _selectedType!,
        targetAmount: amount,
        currentAmount: widget.goal.currentAmount, // Preserve current amount
        targetDate: _selectedDate!,
        createdAt: widget.goal.createdAt, // Preserve creation date
        isCompleted: widget.goal.isCompleted,
        targetAllocation: widget.goal.targetAllocation, // Preserve allocation
      );

      await _goalsRepository.updateGoal(updatedGoal);

      // Trigger goals→portfolio integration
      try {
        final integrationService = GoalsPortfolioIntegrationService();
        await integrationService.onGoalTimelineChanged(updatedGoal.id);
      } catch (e) {
        // Integration failure shouldn't block save
        debugPrint('Goals→Portfolio integration failed: $e');
      }

      if (mounted) {
        Navigator.of(context).pop(updatedGoal);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Goal updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update goal: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final dateFormatter = DateFormat('MMM d, yyyy');

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral50,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Edit goal',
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
                _buildGoalTypeSelector(isDark),
                const SizedBox(height: AppSpacing.xxl),
                _buildGoalDetailsCard(isDark, dateFormatter),
                const SizedBox(height: AppSpacing.xl),
                OriginButton(
                  text: 'Save changes',
                  onPressed: _isLoading ? null : _saveGoal,
                  isLoading: _isLoading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner(bool isDark) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandPrimary.withValues(alpha: 0.2),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Update your goal',
              style: AppTypography.headlineSmall.copyWith(color: Colors.white),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Modify your goal details below. Your progress will be preserved.',
              style: AppTypography.bodySmall.copyWith(
                color: Colors.white.withValues(alpha: 0.85),
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalTypeSelector(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Goal Type',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: GoalType.values.map((type) {
              final isSelected = _selectedType == type;
              return GestureDetector(
                onTap: () => setState(() => _selectedType = type),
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
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(type.icon, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        type.displayName,
                        style: AppTypography.bodyMedium.copyWith(
                          color: isSelected
                              ? AppColors.brandPrimary
                              : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalDetailsCard(bool isDark, DateFormat dateFormatter) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Goal Details',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OriginInputField(
            controller: _titleController,
            label: 'Goal Title',
            hint: 'e.g., Down payment for house',
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a goal title';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          OriginInputField(
            controller: _descriptionController,
            label: 'Description (Optional)',
            hint: 'Add more details about your goal',
            maxLines: 3,
          ),
          const SizedBox(height: AppSpacing.md),
          OriginInputField(
            controller: _amountController,
            label: 'Target Amount',
            hint: '0',
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a target amount';
              }
              final amount = double.tryParse(value.replaceAll(',', ''));
              if (amount == null || amount <= 0) {
                return 'Please enter a valid amount';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          GestureDetector(
            onTap: _selectDate,
            child: OriginInputField(
              controller: TextEditingController(
                text: _selectedDate != null ? dateFormatter.format(_selectedDate!) : '',
              ),
              label: 'Target Date',
              hint: 'Select target date',
              enabled: false,
              suffixIcon: Icons.calendar_today,
              validator: (value) {
                if (_selectedDate == null) {
                  return 'Please select a target date';
                }
                return null;
              },
            ),
          ),
        ],
      ),
    );
  }
}
