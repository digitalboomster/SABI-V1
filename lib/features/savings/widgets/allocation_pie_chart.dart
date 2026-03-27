import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_spacing.dart';

/// Allocation Pie Chart
/// Shows distribution of savings across products
class AllocationPieChart extends StatelessWidget {
  final Map<String, double> allocations; // Product name -> amount
  final double totalAmount;

  const AllocationPieChart({
    super.key,
    required this.allocations,
    required this.totalAmount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (allocations.isEmpty || totalAmount == 0) {
      return Container(
        height: 300,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.neutral100,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            'No allocation data',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    final colors = [
      AppColors.brandPrimary,
      AppColors.brandMint,
      AppColors.brandAmber,
      AppColors.brandCoral,
      AppColors.brandLilac,
      AppColors.success,
    ];

    final pieData = allocations.entries.toList();
    int touchedIndex = -1;

    return StatefulBuilder(
      builder: (context, setState) {
        return Column(
          children: [
            // Pie Chart
            SizedBox(
              height: 260,
              child: PieChart(
                PieChartData(
                  pieTouchData: PieTouchData(
                    touchCallback: (FlTouchEvent event, pieTouchResponse) {
                      setState(() {
                        if (!event.isInterestedForInteractions ||
                            pieTouchResponse == null ||
                            pieTouchResponse.touchedSection == null) {
                          touchedIndex = -1;
                          return;
                        }
                        touchedIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                      });
                    },
                  ),
                  sectionsSpace: 2,
                  centerSpaceRadius: 70,
                  sections: pieData.asMap().entries.map((entry) {
                    final index = entry.key;
                    final product = entry.value;
                    final percentage = (product.value / totalAmount) * 100;
                    final isTouched = index == touchedIndex;
                    final radius = isTouched ? 68.0 : 62.0;

                    return PieChartSectionData(
                      value: product.value,
                      title: percentage >= 5 ? '${percentage.toStringAsFixed(1)}%' : '',
                      radius: radius,
                      color: colors[index % colors.length],
                      titleStyle: AppTypography.labelMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: isTouched ? 13 : 11,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Legend
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              alignment: WrapAlignment.center,
              children: pieData.asMap().entries.map((entry) {
                final index = entry.key;
                final product = entry.value;
                final percentage = (product.value / totalAmount) * 100;

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : AppColors.neutral100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.borderLight,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: colors[index % colors.length],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.key,
                            style: AppTypography.labelSmall.copyWith(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '₦${_formatCurrency(product.value)}',
                            style: AppTypography.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}

