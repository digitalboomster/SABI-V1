import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Emotional Tag Selector Widget
/// Allows users to tag transactions with emotional context
class EmotionalTagSelector extends StatelessWidget {
  final String? selectedTag;
  final ValueChanged<String?> onTagSelected;
  final bool showLabel;

  const EmotionalTagSelector({
    super.key,
    this.selectedTag,
    required this.onTagSelected,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showLabel) ...[
          Row(
            children: [
              const Text('🐝', style: TextStyle(fontSize: 20)),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'How are you feeling about this?',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _EmotionalTagChip(
              tag: 'routine',
              label: 'Routine',
              icon: Icons.circle,
              description: 'Planned purchase',
              isSelected: selectedTag == 'routine',
              onTap: () => onTagSelected(
                selectedTag == 'routine' ? null : 'routine',
              ),
            ),
            _EmotionalTagChip(
              tag: 'celebration',
              label: 'Celebration',
              icon: Icons.celebration,
              description: 'Rewarding yourself',
              isSelected: selectedTag == 'celebration',
              onTap: () => onTagSelected(
                selectedTag == 'celebration' ? null : 'celebration',
              ),
            ),
            _EmotionalTagChip(
              tag: 'stress',
              label: 'Stress',
              icon: Icons.mood_bad,
              description: 'Emotional spending',
              isSelected: selectedTag == 'stress',
              onTap: () => onTagSelected(
                selectedTag == 'stress' ? null : 'stress',
              ),
            ),
            _EmotionalTagChip(
              tag: 'boredom',
              label: 'Boredom',
              icon: Icons.sentiment_neutral,
              description: 'Impulse buy',
              isSelected: selectedTag == 'boredom',
              onTap: () => onTagSelected(
                selectedTag == 'boredom' ? null : 'boredom',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EmotionalTagChip extends StatelessWidget {
  final String tag;
  final String label;
  final IconData icon;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const _EmotionalTagChip({
    required this.tag,
    required this.label,
    required this.icon,
    required this.description,
    required this.isSelected,
    required this.onTap,
  });

  Color _getColor() {
    switch (tag) {
      case 'stress':
        return AppColors.error;
      case 'celebration':
        return AppColors.success;
      case 'boredom':
        return AppColors.warning;
      default:
        return AppColors.brandPrimary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = _getColor();

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : (isDark ? AppColors.darkSurface : AppColors.neutral100),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? color
                : (isDark ? AppColors.darkBorder : AppColors.borderLight),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected
                  ? color
                  : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
            ),
            const SizedBox(width: AppSpacing.xs),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppTypography.labelMedium.copyWith(
                    color: isSelected
                        ? color
                        : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                Text(
                  description,
                  style: AppTypography.labelSmall.copyWith(
                    color: isSelected
                        ? color.withValues(alpha: 0.8)
                        : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

