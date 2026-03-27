import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../models/savings_product.dart';
import '../products/group_goals/group_goal_service.dart';
import 'group_goal_invite_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/config/demo_flags.dart';
import '../../../core/di/service_locator.dart';

/// Group Goal Member Screen
/// Manage members, permissions, and invitations
class GroupGoalMemberScreen extends StatefulWidget {
  final GroupGoalProduct groupGoal;

  const GroupGoalMemberScreen({
    super.key,
    required this.groupGoal,
  });

  @override
  State<GroupGoalMemberScreen> createState() => _GroupGoalMemberScreenState();
}

class _GroupGoalMemberScreenState extends State<GroupGoalMemberScreen> {
  final GroupGoalService _groupGoalService = GroupGoalService(
    ServiceLocator().savingsWalletService,
  );
  Map<String, double> _contributions = {};
  GroupGoalPermission _userPermission = GroupGoalPermission.viewer;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final contributions = await _groupGoalService.getMemberContributions(
        widget.groupGoal.id,
      );
      final permission = await _groupGoalService.getMemberPermission(
        widget.groupGoal.id,
        kOfflineDemoMvp ? 'web-demo' : (FirebaseAuth.instance.currentUser?.uid ?? ''),
      );
      
      setState(() {
        _contributions = contributions;
        _userPermission = permission;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _inviteMember() async {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => GroupGoalInviteScreen(goal: widget.groupGoal),
      ),
    ).then((_) => _loadData());
  }

  Future<void> _removeMember(String memberId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Member'),
        content: const Text('Are you sure you want to remove this member?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _groupGoalService.removeMember(widget.groupGoal.id, memberId);
        _loadData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error removing member: $e'),
              backgroundColor: AppColors.error,
            ),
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
          'Group Members',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadData,
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenPadding,
                  ),
                  children: [
                    const SizedBox(height: AppSpacing.lg),
                    // Invite Button (admin only)
                    if (_userPermission == GroupGoalPermission.admin) ...[
                      OriginButton(
                        text: 'Invite Member',
                        icon: Icons.person_add,
                        onPressed: _inviteMember,
                        isFullWidth: true,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                    // Members List
                    Text(
                      'Members',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ..._contributions.entries.map((entry) {
                      final isCurrentUser = entry.key ==
                          (kOfflineDemoMvp ? 'web-demo' : (FirebaseAuth.instance.currentUser?.uid ?? ''));
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: OriginCard(
                          padding: const EdgeInsets.all(AppSpacing.cardPadding),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.brandPrimary.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '👤',
                                  style: const TextStyle(fontSize: 24),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          isCurrentUser ? 'You' : 'Member',
                                          style: AppTypography.titleMedium.copyWith(
                                            color: isDark
                                                ? AppColors.darkTextPrimary
                                                : AppColors.textPrimary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (isCurrentUser)
                                          Container(
                                            margin: const EdgeInsets.only(left: AppSpacing.xs),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.xs,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.brandPrimary.withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              'You',
                                              style: AppTypography.labelSmall.copyWith(
                                                color: AppColors.brandPrimary,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      'Contributed: ${currencyFormatter.format(entry.value)}',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_userPermission == GroupGoalPermission.admin &&
                                  !isCurrentUser)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  color: AppColors.error,
                                  onPressed: () => _removeMember(entry.key),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
      ),
    );
  }
}
