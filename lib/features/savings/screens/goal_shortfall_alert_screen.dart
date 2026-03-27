import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/haptic_feedback.dart';
import 'package:provider/provider.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../core/providers/savings_provider.dart';
import '../models/savings_product.dart';
import '../widgets/product_icon.dart';
import 'product_detail_screen.dart';

/// Goal Shortfall Alert Screen
/// Shows prediction of shortfall with suggested corrective actions
class GoalShortfallAlertScreen extends StatefulWidget {
  final String goalId;

  const GoalShortfallAlertScreen({
    super.key,
    required this.goalId,
  });

  @override
  State<GoalShortfallAlertScreen> createState() => _GoalShortfallAlertScreenState();
}

class _GoalShortfallAlertScreenState extends State<GoalShortfallAlertScreen> {
  final double _predictedShortfall = 250.0;
  final DateTime _predictedShortfallDate = DateTime.now().add(const Duration(days: 60));
  bool _showPredictionHistory = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<SavingsProvider>();
    final goal = provider.getProductById(widget.goalId) as GoalPotProduct?;
    if (goal == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Goal Not Found')),
        body: const Center(child: Text('Goal not found')),
      );
    }
    final progress = goal.progress;
    final remaining = goal.targetAmount - goal.balance;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
        ),
        title: Text(
          'Goal Shortfall Alert',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () {
              // TODO: Show info
            },
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),

              // Main Alert Card
              _buildAlertCard(progress, remaining, goal, isDark),
              const SizedBox(height: AppSpacing.lg),

              // Suggested Actions
              _buildSuggestedActions(isDark),
              const SizedBox(height: AppSpacing.lg),

              // Prediction History
              _buildPredictionHistory(isDark),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAlertCard(double progress, double remaining, GoalPotProduct goal, bool isDark) {
    return OriginCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero Image Placeholder
          Container(
            height: 200,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.brandPrimary,
                  AppColors.brandMint,
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.cardPadding),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceHigh,
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(20),
                        bottomRight: Radius.circular(20),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.flag_rounded,
                              size: 16,
                              color: AppColors.brandAmber,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              goal.goalName,
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.brandAmber,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Icon(
                              Icons.warning_rounded,
                              color: AppColors.brandAmber,
                              size: 20,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              'Shortfall Predicted',
                              style: AppTypography.titleMedium.copyWith(
                                color: AppColors.brandAmber,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Projected to be ₦${_formatCurrency(_predictedShortfall)} short by ${DateFormat('MMM d').format(_predictedShortfallDate)}',
                          style: AppTypography.bodyMedium.copyWith(
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Current: ₦${_formatCurrency(goal.balance)} / Goal: ₦${_formatCurrency(goal.targetAmount)}',
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress.clamp(0.0, 1.0),
                            backgroundColor: isDark ? AppColors.darkSurface : AppColors.neutral200,
                            valueColor: AlwaysStoppedAnimation<Color>(AppColors.success),
                            minHeight: 6,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(
                              'Dismiss',
                              style: AppTypography.bodyMedium.copyWith(
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestedActions(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Suggested Actions',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                'Increase Weekly Deposit',
                'Add ₦15/week. This will get you back on track!',
                Icons.trending_up_rounded,
                const Color(0xFF00C6AE),
                isDark,
                onAccept: () async {
                  HapticFeedbackService.success();
                  final provider = context.read<SavingsProvider>();
                  final goalProduct = provider.getProductById(widget.goalId) as GoalPotProduct?;
                  if (goalProduct != null) {
                    _showIncreaseDepositDialog(goalProduct);
                  }
                },
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _buildActionCard(
                'Adjust Time',
                'Extend your goal to make it achievable',
                Icons.calendar_today_rounded,
                isDark ? AppColors.darkSurface : AppColors.neutral100,
                isDark,
                onAccept: () async {
                  HapticFeedbackService.success();
                  final provider = context.read<SavingsProvider>();
                  final goalProduct = provider.getProductById(widget.goalId) as GoalPotProduct?;
                  if (goalProduct != null) {
                    _showAdjustTimeDialog(goalProduct);
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: TextButton(
            onPressed: () {
              _showMoreOptionsBottomSheet();
            },
            child: Text(
              'More Options',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionCard(
    String title,
    String description,
    IconData icon,
    Color backgroundColor,
    bool isDark, {
    required VoidCallback onAccept,
  }) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: backgroundColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isDark && backgroundColor == AppColors.darkSurface
                  ? AppColors.darkTextPrimary
                  : Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            description,
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
            maxLines: null,
            overflow: TextOverflow.visible,
          ),
          const SizedBox(height: AppSpacing.md),
          OriginButton(
            text: 'Accept & Adjust',
            onPressed: onAccept,
            backgroundColor: AppColors.success,
            textColor: Colors.white,
            isFullWidth: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPredictionHistory(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedbackService.light();
              setState(() => _showPredictionHistory = !_showPredictionHistory);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Prediction History',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(
                  _showPredictionHistory
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ],
            ),
          ),
          if (_showPredictionHistory) ...[
            const SizedBox(height: AppSpacing.md),
            _buildHistoryItem(
              'Shortfall detected',
              DateTime.now().subtract(const Duration(days: 7)),
              isDark,
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildHistoryItem(
              'On track',
              DateTime.now().subtract(const Duration(days: 14)),
              isDark,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryItem(String message, DateTime date, bool isDark) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: AppColors.success,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            message,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
        ),
        Text(
          DateFormat('MMM d').format(date),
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

  void _showIncreaseDepositDialog(GoalPotProduct goal) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Increase Weekly Deposit'),
        content: Text('Increase your weekly deposit to reach your goal faster.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to deposit dialog
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => ProductDetailScreen(product: goal),
                ),
              );
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  void _showAdjustTimeDialog(GoalPotProduct goal) {
    showDatePicker(
      context: context,
      initialDate: goal.targetDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    ).then((selectedDate) {
      if (selectedDate != null) {
        // TODO: Update goal target date via provider
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Goal date updated to ${DateFormat('MMM d, yyyy').format(selectedDate)}')),
        );
      }
    });
  }

  void _showMoreOptionsBottomSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('View Goal Details'),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) {
                  final provider = context.read<SavingsProvider>();
                  final goal = provider.getProductById(widget.goalId);
                  if (goal == null) {
                    return Scaffold(
                      appBar: AppBar(title: const Text('Error')),
                      body: const Center(child: Text('Goal not found')),
                    );
                  }
                  return ProductDetailScreen(product: goal);
                },
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.trending_up),
              title: const Text('Adjust Savings Strategy'),
              onTap: () {
                Navigator.pop(context);
                // Navigate to savings plan screen
              },
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Dismiss Alert'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

