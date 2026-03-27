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

/// Group Goal Invite Screen
/// Invite participants to join a group savings goal
class GroupGoalInviteScreen extends StatefulWidget {
  final GroupGoalProduct goal;

  const GroupGoalInviteScreen({
    super.key,
    required this.goal,
  });

  @override
  State<GroupGoalInviteScreen> createState() => _GroupGoalInviteScreenState();
}

class _GroupGoalInviteScreenState extends State<GroupGoalInviteScreen> {
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final List<String> _pendingInvites = [];

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
          'Invite Participants',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),

              // Goal Info
              _buildGoalInfo(isDark),
              const SizedBox(height: AppSpacing.xl),

              // Invite Form
              _buildInviteForm(isDark),
              const SizedBox(height: AppSpacing.lg),

              // Pending Invites
              if (_pendingInvites.isNotEmpty) ...[
                _buildPendingInvites(isDark),
                const SizedBox(height: AppSpacing.lg),
              ],

              // Current Participants
              _buildCurrentParticipants(isDark),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoalInfo(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          ProductIcon(
            type: SavingsProductType.groupGoal,
            size: 48,
            showBackground: true,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.goal.metadata['goalName'] as String? ?? 'Group Goal',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₦${_formatCurrency(widget.goal.balance)} / ₦${_formatCurrency((widget.goal.metadata['targetAmount'] as num?)?.toDouble() ?? 0.0)}',
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInviteForm(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Invite by Email or Phone',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OriginInputField(
            controller: _emailController,
            hint: 'Email address',
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: AppSpacing.md),
          OriginInputField(
            controller: _phoneController,
            hint: 'Phone number',
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: AppSpacing.md),
          OriginButton(
            text: 'Send Invite',
            onPressed: () {
              HapticFeedbackService.success();
              if (_emailController.text.isNotEmpty || _phoneController.text.isNotEmpty) {
                setState(() {
                  _pendingInvites.add(_emailController.text.isNotEmpty
                      ? _emailController.text
                      : _phoneController.text);
                  _emailController.clear();
                  _phoneController.clear();
                });
              }
            },
            backgroundColor: AppColors.brandAmber,
            textColor: AppColors.charcoal,
          ),
        ],
      ),
    );
  }

  Widget _buildPendingInvites(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pending Invites',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ..._pendingInvites.map((invite) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  invite,
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    setState(() => _pendingInvites.remove(invite));
                  },
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildCurrentParticipants(bool isDark) {
    final members = (widget.goal.metadata['members'] as List<dynamic>?)?.cast<String>() ?? [];

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Current Participants',
            style: AppTypography.titleSmall.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (members.isEmpty)
            Text(
              'No participants yet',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            )
          else
            ...members.map((member) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.brandPrimary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.person_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      member,
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            )),
        ],
      ),
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}

