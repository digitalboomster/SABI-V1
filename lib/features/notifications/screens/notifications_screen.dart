import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../behavioral_intervention/models/intervention.dart';
import '../../behavioral_intervention/screens/intervention_screen.dart';

/// Notifications Screen - Shows all user notifications and alerts
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  // Mock notifications - in real app, these would come from provider/repository
  final List<NotificationItem> _notifications = [
    NotificationItem(
      id: '1',
      title: 'Portfolio Update',
      message: 'Your portfolio gained 2.5% this week',
      type: NotificationType.portfolioUpdate,
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      isRead: false,
    ),
    NotificationItem(
      id: '2',
      title: 'AI Insight',
      message: 'New behavioral intervention available',
      type: NotificationType.aiInsight,
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      isRead: false,
    ),
    NotificationItem(
      id: '3',
      title: 'Goal Progress',
      message: 'You\'re 65% towards your retirement goal',
      type: NotificationType.goalProgress,
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
      isRead: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Notifications',
          style: AppTypography.titleLarge.copyWith(
            color: isDark
                ? AppColors.darkTextPrimary
                : AppColors.textPrimary,
          ),
        ),
        actions: [
          if (_notifications.any((n) => !n.isRead))
            TextButton(
              onPressed: () {
                setState(() {
                  for (var notification in _notifications) {
                    notification.isRead = true;
                  }
                });
              },
              child: Text(
                'Mark all read',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.gold : AppColors.charcoal,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _notifications.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.notifications_none_outlined,
                      size: 64,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'No Notifications',
                      style: AppTypography.headlineMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'You\'re all caught up!',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                  vertical: AppSpacing.md,
                ),
                itemCount: _notifications.length,
                separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final notification = _notifications[index];
                  return _buildNotificationItem(notification, isDark);
                },
              ),
      ),
    );
  }

  Widget _buildNotificationItem(NotificationItem notification, bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () {
        setState(() {
          notification.isRead = true;
        });

        // Handle navigation based on type
        if (notification.type == NotificationType.aiInsight) {
          // Navigate to intervention screen
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => InterventionScreen(
                intervention: Intervention(
                  id: notification.id,
                  trigger: InterventionTrigger.panicSellAttempt,
                  type: InterventionType.proactiveMessage,
                  title: notification.title,
                  message: notification.message,
                  recommendation: 'Review your portfolio and consider your long-term goals.',
                  createdAt: notification.timestamp,
                ),
              ),
            ),
          );
        }
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: _getNotificationColor(notification.type, isDark)
                  .withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _getNotificationIcon(notification.type),
              size: 24,
              color: _getNotificationColor(notification.type, isDark),
            ),
          ),
          const SizedBox(width: AppSpacing.md),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        notification.title,
                        style: AppTypography.titleSmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                          fontWeight: notification.isRead
                              ? FontWeight.normal
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                    if (!notification.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.gold,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  notification.message,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                  maxLines: null,
                  overflow: TextOverflow.visible,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _formatTimestamp(notification.timestamp),
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextTertiary
                        : AppColors.textTertiary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getNotificationIcon(NotificationType type) {
    switch (type) {
      case NotificationType.portfolioUpdate:
        return Icons.trending_up;
      case NotificationType.aiInsight:
        return Icons.psychology;
      case NotificationType.goalProgress:
        return Icons.flag;
      case NotificationType.marketAlert:
        return Icons.warning_amber;
      default:
        return Icons.notifications;
    }
  }

  Color _getNotificationColor(NotificationType type, bool isDark) {
    switch (type) {
      case NotificationType.portfolioUpdate:
        return AppColors.success;
      case NotificationType.aiInsight:
        return AppColors.gold;
      case NotificationType.goalProgress:
        return isDark ? AppColors.gold : AppColors.charcoal;
      case NotificationType.marketAlert:
        return AppColors.warning;
      default:
        return isDark ? AppColors.gold : AppColors.charcoal;
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

/// Notification item model
class NotificationItem {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime timestamp;
  bool isRead;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.timestamp,
    this.isRead = false,
  });
}

/// Notification types
enum NotificationType {
  portfolioUpdate,
  aiInsight,
  goalProgress,
  marketAlert,
}

