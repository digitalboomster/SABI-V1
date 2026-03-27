import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/budget_obligation.dart';
import '../services/budget_storage_service.dart';
import 'add_edit_obligation_screen.dart';

class ObligationsScreen extends StatefulWidget {
  const ObligationsScreen({super.key});

  @override
  State<ObligationsScreen> createState() => _ObligationsScreenState();
}

class _ObligationsScreenState extends State<ObligationsScreen> {
  final BudgetStorageService _storage = BudgetStorageService();
  List<BudgetObligation> _obligations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadObligations();
  }

  Future<void> _loadObligations() async {
    setState(() => _isLoading = true);
    try {
      final obligations = await _storage.getObligations();
      setState(() {
        _obligations = obligations;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addObligation() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AddEditObligationScreen(),
      ),
    );
    if (result == true) {
      _loadObligations();
    }
  }

  Future<void> _editObligation(BudgetObligation obligation) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddEditObligationScreen(obligation: obligation),
      ),
    );
    if (result == true) {
      _loadObligations();
    }
  }

  Future<void> _deleteObligation(BudgetObligation obligation) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Obligation'),
        content: Text('Are you sure you want to delete "${obligation.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        _obligations.removeWhere((o) => o.id == obligation.id);
        await _storage.saveObligations(_obligations);
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Obligation deleted')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete obligation: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormatter = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormatter = DateFormat('MMM dd, yyyy');

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Obligations',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: _obligations.isEmpty
                        ? Center(
                            child: Text(
                              'No obligations yet',
                              style: AppTypography.bodyMedium.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.screenPadding,
                            ),
                            itemCount: _obligations.length,
                            itemBuilder: (context, index) {
                              final obligation = _obligations[index];
                              return Dismissible(
                                key: Key(obligation.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: AppSpacing.lg),
                                  decoration: BoxDecoration(
                                    color: AppColors.error,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Icon(Icons.delete, color: Colors.white),
                                ),
                                confirmDismiss: (direction) async {
                                  await _deleteObligation(obligation);
                                  return false;
                                },
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.sm,
                                  ),
                                  child: OriginCard(
                                    onTap: () => _editObligation(obligation),
                                    padding: const EdgeInsets.all(
                                      AppSpacing.cardPadding,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                obligation.name,
                                                style: AppTypography.bodyMedium
                                                    .copyWith(
                                                  color: isDark
                                                      ? AppColors.darkTextPrimary
                                                      : AppColors.textPrimary,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: obligation.isOverdue
                                                    ? AppColors.error
                                                        .withValues(alpha: 0.14)
                                                    : obligation.isDueSoon
                                                        ? AppColors.gold
                                                            .withValues(alpha: 0.14)
                                                        : AppColors.brandMint
                                                            .withValues(alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                obligation.isOverdue
                                                    ? 'Overdue'
                                                    : obligation.isDueSoon
                                                        ? 'Due Soon'
                                                        : 'Upcoming',
                                                style: AppTypography.bodySmall
                                                    .copyWith(
                                                  color: obligation.isOverdue
                                                      ? AppColors.error
                                                      : obligation.isDueSoon
                                                          ? AppColors.gold
                                                          : AppColors.brandMint,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: AppSpacing.xs),
                                            Icon(
                                              Icons.edit_outlined,
                                              size: 18,
                                              color: isDark
                                                  ? AppColors.darkTextSecondary
                                                  : AppColors.textSecondary,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              currencyFormatter
                                                  .format(obligation.amount),
                                              style: AppTypography.bodyMedium
                                                  .copyWith(
                                                color: isDark
                                                    ? AppColors.darkTextPrimary
                                                    : AppColors.textPrimary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              'Due: ${dateFormatter.format(obligation.nextDueDate)}',
                                              style: AppTypography.bodySmall
                                                  .copyWith(
                                                color: isDark
                                                    ? AppColors.darkTextSecondary
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.screenPadding),
                    child: OriginButton(
                      text: 'Add Obligation',
                      onPressed: _addObligation,
                      isFullWidth: true,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
