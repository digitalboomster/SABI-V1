import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';

/// Origin Finance-style footer component
class OriginFooter extends StatelessWidget {
  final List<FooterLink>? links;
  final String? copyrightText;

  const OriginFooter({
    super.key,
    this.links,
    this.copyrightText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenPadding,
        vertical: AppSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.offWhiteDark,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.borderLight,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          if (links != null && links!.isNotEmpty) ...[
            Wrap(
              spacing: AppSpacing.xl,
              runSpacing: AppSpacing.md,
              alignment: WrapAlignment.center,
              children: links!.map((link) {
                return TextButton(
                  onPressed: link.onTap,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                  child: Text(
                    link.text,
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (copyrightText != null)
            Text(
              copyrightText!,
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textTertiary,
              ),
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }
}

class FooterLink {
  final String text;
  final VoidCallback? onTap;

  FooterLink({
    required this.text,
    this.onTap,
  });
}

