import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../models/savings_product.dart';
import 'product_icon.dart';

/// Visual Timeline - Icon-based, no dates
/// Shows transaction flow visually
class VisualTimeline extends StatelessWidget {
  final List<TimelineItem> items;
  final double itemHeight;

  const VisualTimeline({
    super.key,
    required this.items,
    this.itemHeight = 60.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: items.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        final isLast = index == items.length - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Timeline line
            Column(
              children: [
                // Icon circle
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: item.color.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: item.color,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: ProductIcon(
                      type: item.productType,
                      size: 20,
                      showBackground: false,
                    ),
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: itemHeight - 40,
                    color: isDark
                        ? AppColors.darkBorder
                        : AppColors.borderLight,
                  ),
              ],
            ),
            const SizedBox(width: AppSpacing.md),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.amount,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: item.color,
                            ),
                          ),
                          if (item.label != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              item.label!,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (item.trailingIcon != null)
                      Icon(
                        item.trailingIcon,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                        size: 20,
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}

class TimelineItem {
  final SavingsProductType productType;
  final String amount;
  final String? label;
  final Color color;
  final IconData? trailingIcon;

  TimelineItem({
    required this.productType,
    required this.amount,
    this.label,
    required this.color,
    this.trailingIcon,
  });
}

