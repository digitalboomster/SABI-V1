import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_spacing.dart';

/// Simple Line Chart Widget
/// Displays a line chart with time selector buttons
class SimpleChart extends StatelessWidget {
  final List<double> data;
  final String title;
  final String valueLabel;
  final Color lineColor;
  final List<String> timeOptions;
  final int selectedTimeIndex;
  final ValueChanged<int>? onTimeSelected;

  const SimpleChart({
    super.key,
    required this.data,
    required this.title,
    required this.valueLabel,
    this.lineColor = AppColors.brandPrimary,
    this.timeOptions = const ['1D', '1W', '1M', '3M', '1Y', 'All'],
    this.selectedTimeIndex = 5,
    this.onTimeSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (data.isEmpty) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.neutral100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            'No data available',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    final maxValue = data.reduce((a, b) => a > b ? a : b);
    final minValue = data.reduce((a, b) => a < b ? a : b);
    final range = maxValue - minValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title and Value
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: AppTypography.titleSmall.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              valueLabel,
              style: AppTypography.titleMedium.copyWith(
                color: lineColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Chart
        Container(
          height: 200,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.neutral100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: CustomPaint(
            painter: _ChartPainter(
              data: data,
              lineColor: lineColor,
              maxValue: maxValue,
              minValue: minValue,
              range: range,
            ),
            child: Container(),
          ),
        ),

        // Time Selector
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: timeOptions.asMap().entries.map((entry) {
            final index = entry.key;
            final option = entry.value;
            final isSelected = index == selectedTimeIndex;
            return GestureDetector(
              onTap: () => onTimeSelected?.call(index),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? lineColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  option,
                  style: AppTypography.labelSmall.copyWith(
                    color: isSelected
                        ? Colors.white
                        : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<double> data;
  final Color lineColor;
  final double maxValue;
  final double minValue;
  final double range;

  _ChartPainter({
    required this.data,
    required this.lineColor,
    required this.maxValue,
    required this.minValue,
    required this.range,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;

    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    final path = Path();
    final fillPath = Path();

    final stepX = size.width / (data.length - 1);
    final scaleY = range > 0 ? (size.height - 20) / range : 1.0;

    // Start point
    final firstY = size.height - 10 - ((data[0] - minValue) * scaleY);
    path.moveTo(0, firstY);
    fillPath.moveTo(0, firstY);

    // Draw line
    for (int i = 1; i < data.length; i++) {
      final x = i * stepX;
      final y = size.height - 10 - ((data[i] - minValue) * scaleY);
      path.lineTo(x, y);
    }

    // Complete fill path
    fillPath.addPath(path, Offset.zero);
    fillPath.lineTo(size.width, size.height - 10);
    fillPath.lineTo(0, size.height - 10);
    fillPath.close();

    // Draw fill
    canvas.drawPath(fillPath, fillPaint);

    // Draw line
    canvas.drawPath(path, paint);

    // Draw points
    final pointPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;

    for (int i = 0; i < data.length; i++) {
      final x = i * stepX;
      final y = size.height - 10 - ((data[i] - minValue) * scaleY);
      canvas.drawCircle(Offset(x, y), 3, pointPaint);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.minValue != minValue;
  }
}

