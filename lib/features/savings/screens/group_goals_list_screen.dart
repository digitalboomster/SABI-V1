import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/providers/savings_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../widgets/origin_card.dart';
import '../models/savings_product.dart';
import '../widgets/product_icon.dart';
import '../products/group_goals/group_goal_service.dart';
import 'group_goal_detail_screen.dart';
import 'create_goal_pot_screen.dart';

/// Group Goals List Screen
/// Shows active/completed group goals with images, progress, participants
class GroupGoalsListScreen extends StatefulWidget {
  const GroupGoalsListScreen({super.key});

  @override
  State<GroupGoalsListScreen> createState() => _GroupGoalsListScreenState();
}

class _GroupGoalsListScreenState extends State<GroupGoalsListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<SavingsProvider>();

    final groupGoals = provider.currentProducts
        .where((p) => p.type == SavingsProductType.groupGoal)
        .cast<GroupGoalProduct>()
        .toList();

    final activeGoals = groupGoals.where((g) {
      final targetDate = g.metadata['targetDate'];
      if (targetDate == null) return true;
      DateTime? date;
      if (targetDate is String) {
        date = DateTime.tryParse(targetDate);
      } else if (targetDate is Timestamp) {
        date = targetDate.toDate();
      }
      return date == null || date.isAfter(DateTime.now());
    }).toList();
    final completedGoals = groupGoals.where((g) {
      final targetDate = g.metadata['targetDate'];
      if (targetDate == null) return false;
      DateTime? date;
      if (targetDate is String) {
        date = DateTime.tryParse(targetDate);
      } else if (targetDate is Timestamp) {
        date = targetDate.toDate();
      }
      return date != null && date.isBefore(DateTime.now());
    }).toList();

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
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.brandAmber.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ProductIcon(
                type: SavingsProductType.groupGoal,
                size: 20,
                showBackground: false,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Group Goals',
              style: AppTypography.titleLarge.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Notifications')),
              );
            },
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: OriginCard(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Find a group goal',
                    hintStyle: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),

            // Tabs
            _buildTabs(isDark),
            
            // Content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildActiveGoals(activeGoals, isDark),
                  _buildCompletedGoals(completedGoals, isDark),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateGroupGoalDialog(context, isDark),
        backgroundColor: AppColors.brandAmber,
        child: const Icon(Icons.add_rounded, color: AppColors.charcoal),
      ),
    );
  }

  Widget _buildTabs(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.neutral100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppColors.brandAmber,
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: AppColors.charcoal,
        unselectedLabelColor: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
        labelStyle: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: AppTypography.bodyMedium,
        tabs: const [
          Tab(text: 'Active'),
          Tab(text: 'Completed'),
        ],
      ),
    );
  }

  Widget _buildActiveGoals(List<GroupGoalProduct> goals, bool isDark) {
    if (goals.isEmpty) {
      return Center(
        child: Text(
          'No active group goals',
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.lg),
          
          // Achievement Card (if ahead of schedule)
          if (goals.isNotEmpty)
            _buildAchievementCard(isDark),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Goal Cards
          ...goals.map((goal) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _buildGoalCard(goal, isDark),
          )),
          
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildCompletedGoals(List<GroupGoalProduct> goals, bool isDark) {
    if (goals.isEmpty) {
      return Center(
        child: Text(
          'No completed group goals',
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.lg),
          ...goals.map((goal) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _buildGoalCard(goal, isDark),
          )),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildAchievementCard(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          Icon(
            Icons.celebration_rounded,
            color: AppColors.brandAmber,
            size: 32,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              "Way to go! Your group is 10% ahead of schedule for the 'Down Payment' goal. Keep up the great work!",
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(GroupGoalProduct goal, bool isDark) {
    final goalName = goal.metadata['goalName'] as String? ?? 'Group Goal';
    final targetAmount = (goal.metadata['targetAmount'] as num?)?.toDouble() ?? 10000.0;
    final targetDate = goal.metadata['targetDate'] != null
        ? DateTime.parse(goal.metadata['targetDate'] as String)
        : DateTime.now().add(const Duration(days: 180));
    final participantCount = (goal.metadata['participantCount'] as int?) ?? 2;
    final progress = goal.balance / targetAmount;
    final daysUntil = targetDate.difference(DateTime.now()).inDays;
    final monthsUntil = (daysUntil / 30).round();

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => GroupGoalDetailScreen(product: goal),
          ),
        );
      },
      child: OriginCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Image Placeholder
            Container(
              height: 160,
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
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.brandAmber.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Vacation Fund',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.brandAmber,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    goalName,
                    style: AppTypography.titleLarge.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '₦${_formatCurrency(goal.balance)} / ₦${_formatCurrency(targetAmount)}',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${(progress * 100).toStringAsFixed(0)}%',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.brandAmber,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      backgroundColor: isDark ? AppColors.darkSurface : AppColors.neutral200,
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.brandAmber),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Due in $monthsUntil months',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Participant Avatars
                      Row(
                        children: [
                          ...List.generate(
                            participantCount.clamp(0, 3),
                            (index) => Container(
                              margin: EdgeInsets.only(
                                left: index > 0 ? -8.0 : 0,
                              ),
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.brandPrimary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isDark ? AppColors.darkBackground : AppColors.offWhite,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                Icons.person_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          if (participantCount > 3)
                            Container(
                              margin: const EdgeInsets.only(left: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.darkSurface : AppColors.neutral100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '+${participantCount - 3}',
                                style: AppTypography.labelSmall.copyWith(
                                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Text(
                        'You + ${participantCount - 1} others',
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }

  Future<void> _showCreateGroupGoalDialog(BuildContext context, bool isDark) async {
    final goalNameController = TextEditingController();
    final targetAmountController = TextEditingController();
    DateTime? selectedDate;
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        title: Text(
          'Create Group Goal',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: goalNameController,
                  decoration: InputDecoration(
                    labelText: 'Goal Name',
                    labelStyle: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                  validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: targetAmountController,
                  decoration: InputDecoration(
                    labelText: 'Target Amount (₦)',
                    labelStyle: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                  validator: (value) {
                    if (value?.isEmpty ?? true) return 'Required';
                    if (double.tryParse(value!) == null) return 'Invalid amount';
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 365)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                    );
                    if (date != null) {
                      selectedDate = date;
                    }
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Target Date',
                      labelStyle: AppTypography.bodyMedium.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                      suffixIcon: const Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      selectedDate != null
                          ? DateFormat('MMM dd, yyyy').format(selectedDate!)
                          : 'Select date',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                if (selectedDate == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please select a target date')),
                  );
                  return;
                }
                final targetAmount = double.parse(targetAmountController.text);
                try {
                  final groupGoalService = GroupGoalService(
                    ServiceLocator().savingsWalletService,
                  );
                  await groupGoalService.createGroupGoal(
                    goalName: goalNameController.text,
                    targetAmount: targetAmount,
                    targetDate: selectedDate!,
                  );
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    final provider = Provider.of<SavingsProvider>(context, listen: false);
                    await provider.loadProducts(forceRefresh: true);
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error creating group goal: $e')),
                    );
                  }
                }
              }
            },
            child: Text(
              'Create',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.brandPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

