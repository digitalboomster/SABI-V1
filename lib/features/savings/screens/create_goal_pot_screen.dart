import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../models/savings_product.dart';
import '../widgets/product_icon.dart';
import '../../../core/providers/savings_provider.dart';
import 'package:provider/provider.dart';

/// Create Goal Pot Screen
/// Matches onboarding design system with premium form experience
class CreateGoalPotScreen extends StatefulWidget {
  const CreateGoalPotScreen({super.key});

  @override
  State<CreateGoalPotScreen> createState() => _CreateGoalPotScreenState();
}

class _CreateGoalPotScreenState extends State<CreateGoalPotScreen> {
  final _formKey = GlobalKey<FormState>();
  final _goalNameController = TextEditingController();
  final _targetAmountController = TextEditingController(text: '5000');
  final _targetDateController = TextEditingController();
  
  SavingsProductType _selectedIcon = SavingsProductType.goalPot;
  SavingFrequency _savingFrequency = SavingFrequency.weekly;
  DateTime? _selectedDate;
  double _targetAmount = 5000.0;

  final List<SavingsProductType> _iconOptions = [
    SavingsProductType.goalPot,
    SavingsProductType.vault,
    SavingsProductType.flexisave,
    SavingsProductType.smartsave,
  ];

  @override
  void initState() {
    super.initState();
    _targetAmountController.addListener(_updateCalculations);
    _updateCalculations();
  }

  @override
  void dispose() {
    _goalNameController.dispose();
    _targetAmountController.dispose();
    _targetDateController.dispose();
    super.dispose();
  }

  void _updateCalculations() {
    final amount = double.tryParse(_targetAmountController.text.replaceAll(',', '')) ?? 0.0;
    setState(() {
      _targetAmount = amount;
    });
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final firstDate = now;
    final lastDate = now.add(const Duration(days: 365 * 5)); // 5 years max

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now.add(const Duration(days: 365)),
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.brandPrimary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _targetDateController.text = DateFormat('MM/dd/yyyy').format(picked);
      });
      _updateCalculations();
    }
  }

  double _calculateWeeklyAmount() {
    if (_selectedDate == null || _targetAmount == 0) return 0.0;
    final daysUntil = _selectedDate!.difference(DateTime.now()).inDays;
    if (daysUntil <= 0) return 0.0;
    final weeks = daysUntil / 7;
    return _targetAmount / weeks;
  }

  double _getProgress() {
    return 0.0; // New goal, no progress yet
  }

  Future<void> _createGoal() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a target date')),
      );
      return;
    }

    HapticFeedbackService.success();
    
    final provider = context.read<SavingsProvider>();
    final userId = 'demo-user'; // TODO: Get from auth
    
    final goal = GoalPotProduct(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      balance: 0.0,
      goalName: _goalNameController.text.trim(),
      targetAmount: _targetAmount,
      targetDate: _selectedDate!,
      createdAt: DateTime.now(),
      metadata: {
        'iconType': _selectedIcon.name,
        'savingFrequency': _savingFrequency.name,
      },
    );

    try {
      await provider.createProduct(goal);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating goal: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final weeklyAmount = _calculateWeeklyAmount();

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
        ),
        title: Text(
          'Create a New Goal Pot',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.lg),

                // Icon Picker
                _buildIconPicker(isDark),
                const SizedBox(height: AppSpacing.xl),

                // Goal Name
                _buildGoalNameField(isDark),
                const SizedBox(height: AppSpacing.lg),

                // Target Amount
                _buildTargetAmountField(isDark),
                const SizedBox(height: AppSpacing.lg),

                // Target Date
                _buildTargetDateField(isDark),
                const SizedBox(height: AppSpacing.lg),

                // Saving Frequency
                _buildSavingFrequency(isDark),
                const SizedBox(height: AppSpacing.lg),

                // Calculation Preview
                if (_selectedDate != null && _targetAmount > 0)
                  _buildCalculationPreview(weeklyAmount, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Progress Bar
                if (_selectedDate != null && _targetAmount > 0)
                  _buildProgressBar(isDark),
                const SizedBox(height: AppSpacing.xl),

                // Create Button
                OriginButton(
                  text: 'Create Goal',
                  onPressed: _createGoal,
                  backgroundColor: AppColors.brandAmber,
                  textColor: AppColors.charcoal,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIconPicker(bool isDark) {
    return Center(
      child: OriginCard(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.brandAmber.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: ProductIcon(
                type: _selectedIcon,
                size: 40,
                showBackground: false,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Choose an icon',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: _iconOptions.map((icon) {
                final isSelected = icon == _selectedIcon;
                return GestureDetector(
                  onTap: () {
                    HapticFeedbackService.light();
                    setState(() => _selectedIcon = icon);
                  },
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.brandAmber.withValues(alpha: 0.2)
                          : (isDark ? AppColors.darkSurface : AppColors.neutral100),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.brandAmber
                            : (isDark ? AppColors.darkBorder : AppColors.borderLight),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: ProductIcon(
                      type: icon,
                      size: 24,
                      showBackground: false,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalNameField(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Goal Name',
          style: AppTypography.titleSmall.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        OriginInputField(
          controller: _goalNameController,
          hint: 'e.g., Trip to Hawaii',
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter a goal name';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildTargetAmountField(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Target Amount',
          style: AppTypography.titleSmall.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        OriginInputField(
          controller: _targetAmountController,
          hint: '0',
          keyboardType: TextInputType.number,
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: AppSpacing.md),
            child: Text(
              '₦',
              style: AppTypography.bodyLarge.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
            ),
          ),
          validator: (value) {
            final amount = double.tryParse(value?.replaceAll(',', '') ?? '');
            if (amount == null || amount <= 0) {
              return 'Please enter a valid amount';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildTargetDateField(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Target Date',
          style: AppTypography.titleSmall.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        GestureDetector(
          onTap: _selectDate,
          child: OriginInputField(
            controller: _targetDateController,
            hint: 'MM/DD/YYYY',
            enabled: false,
            suffixIcon: Icon(
              Icons.calendar_today_rounded,
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSavingFrequency(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Saving Frequency',
          style: AppTypography.titleSmall.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _buildFrequencyButton(
                'Daily',
                SavingFrequency.daily,
                isDark,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _buildFrequencyButton(
                'Weekly',
                SavingFrequency.weekly,
                isDark,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _buildFrequencyButton(
                'Monthly',
                SavingFrequency.monthly,
                isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          _getFrequencyDescription(),
          style: AppTypography.bodySmall.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildFrequencyButton(String label, SavingFrequency frequency, bool isDark) {
    final isSelected = _savingFrequency == frequency;
    return GestureDetector(
      onTap: () {
        HapticFeedbackService.light();
        setState(() => _savingFrequency = frequency);
        _updateCalculations();
      },
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppColors.brandPrimary : AppColors.brandPrimary)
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
                  ? (isDark ? AppColors.brandMint : Colors.white)
                  : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  String _getFrequencyDescription() {
    switch (_savingFrequency) {
      case SavingFrequency.daily:
        return 'Daily balances steady saving with frequent small contributions.';
      case SavingFrequency.weekly:
        return 'Weekly balances steady saving with minimal impact on your daily spending.';
      case SavingFrequency.monthly:
        return 'Monthly allows larger contributions but requires more discipline.';
    }
  }

  Widget _buildCalculationPreview(double weeklyAmount, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "You'll need to save",
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '₦${_formatCurrency(weeklyAmount)} ${_savingFrequency.name}',
            style: AppTypography.displaySmall.copyWith(
              color: AppColors.brandAmber,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'to reach your goal',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '₦0',
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
            Text(
              '₦${_formatCurrency(_targetAmount)}',
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: _getProgress(),
            backgroundColor: isDark ? AppColors.darkSurface : AppColors.neutral200,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.brandAmber),
            minHeight: 8,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          "You're just getting started. Keep it up!",
          style: AppTypography.bodySmall.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}

enum SavingFrequency {
  daily,
  weekly,
  monthly,
}

