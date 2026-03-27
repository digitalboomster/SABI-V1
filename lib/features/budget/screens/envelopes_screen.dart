import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/budget_envelope.dart';
import '../services/budget_storage_service.dart';
import '../services/dynamic_envelope_service.dart';
import 'add_edit_envelope_screen.dart';

class EnvelopesScreen extends StatefulWidget {
  const EnvelopesScreen({super.key});

  @override
  State<EnvelopesScreen> createState() => _EnvelopesScreenState();
}

class _EnvelopesScreenState extends State<EnvelopesScreen> {
  final BudgetStorageService _storage = BudgetStorageService();
  final DynamicEnvelopeService _velocityService = DynamicEnvelopeService();
  List<BudgetEnvelope> _envelopes = [];
  Map<String, SpendingVelocity> _velocities = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEnvelopes();
  }

  Future<void> _loadEnvelopes() async {
    setState(() => _isLoading = true);
    try {
      final envelopes = await _storage.getEnvelopes();
      final velocities = <String, SpendingVelocity>{};
      
      for (final envelope in envelopes) {
        final velocity = await _velocityService.calculateVelocity(envelope.id);
        velocities[envelope.id] = velocity;
      }

      setState(() {
        _envelopes = envelopes;
        _velocities = velocities;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addEnvelope() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AddEditEnvelopeScreen(),
      ),
    );
    if (result == true) {
      _loadEnvelopes();
    }
  }

  Future<void> _editEnvelope(BudgetEnvelope envelope) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddEditEnvelopeScreen(envelope: envelope),
      ),
    );
    if (result == true) {
      _loadEnvelopes();
    }
  }

  Future<void> _deleteEnvelope(BudgetEnvelope envelope) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Envelope'),
        content: Text('Are you sure you want to delete "${envelope.name}"? This cannot be undone.'),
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
        _envelopes.removeWhere((e) => e.id == envelope.id);
        await _storage.saveEnvelopes(_envelopes);
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Envelope deleted')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete envelope: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormatter = NumberFormat.currency(symbol: '₦', decimalDigits: 0);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Envelopes',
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
                    child: _envelopes.isEmpty
                        ? Center(
                            child: Text(
                              'No envelopes yet',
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
                            itemCount: _envelopes.length,
                            itemBuilder: (context, index) {
                              final envelope = _envelopes[index];
                              return Dismissible(
                                key: Key(envelope.id),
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
                                  await _deleteEnvelope(envelope);
                                  return false; // Don't auto-dismiss, we handle it in the method
                                },
                                onDismissed: (direction) {
                                  // Already handled in confirmDismiss
                                },
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.sm,
                                  ),
                                  child: OriginCard(
                                    onTap: () => _editEnvelope(envelope),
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
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        envelope.name,
                                                        style: AppTypography.bodyMedium
                                                            .copyWith(
                                                          color: isDark
                                                              ? AppColors.darkTextPrimary
                                                              : AppColors.textPrimary,
                                                          fontWeight: FontWeight.w800,
                                                        ),
                                                      ),
                                                    ),
                                                    if (_velocities[envelope.id]?.isAccelerating == true)
                                                      Icon(
                                                        Icons.trending_up,
                                                        color: AppColors.warning,
                                                        size: 16,
                                                      ),
                                                  ],
                                                ),
                                                if (_velocities[envelope.id]?.isAccelerating == true)
                                                  Text(
                                                    'Spending accelerating',
                                                    style: AppTypography.bodySmall.copyWith(
                                                      color: AppColors.warning,
                                                      fontSize: 10,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            '${(envelope.spentPercentage * 100).toStringAsFixed(0)}%',
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                              color: envelope.isOverBudget
                                                  ? AppColors.error
                                                  : AppColors.gold,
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
                                        LinearProgressIndicator(
                                          value: envelope.spentPercentage,
                                          backgroundColor: isDark
                                              ? AppColors.darkSurfaceElevated
                                              : AppColors.surfaceHigh,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            envelope.isOverBudget
                                                ? AppColors.error
                                                : AppColors.gold,
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Spent: ${currencyFormatter.format(envelope.spentAmount)}',
                                              style: AppTypography.bodySmall
                                                  .copyWith(
                                                color: isDark
                                                    ? AppColors.darkTextSecondary
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                            Text(
                                              'Allocated: ${currencyFormatter.format(envelope.allocatedAmount)}',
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
                      text: 'Add Envelope',
                      onPressed: _addEnvelope,
                      isFullWidth: true,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
