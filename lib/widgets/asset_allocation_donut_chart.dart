import 'package:flutter/material.dart';
import 'dart:ui' as ui show TextDirection;
import 'dart:math' as math;
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import 'package:intl/intl.dart';

/// Asset Allocation Data for Donut Chart
class AssetAllocationData {
  final String assetClass;
  final double percentage;
  final double value;
  final Color color;

  const AssetAllocationData({
    required this.assetClass,
    required this.percentage,
    required this.value,
    required this.color,
  });
}

/// Interactive Donut Chart Widget
/// Origin Finance-inspired design with smooth animations
class AssetAllocationDonutChart extends StatefulWidget {
  final List<AssetAllocationData> allocations;
  final double size;
  final bool showLegend;
  final bool showCenterText;

  const AssetAllocationDonutChart({
    super.key,
    required this.allocations,
    this.size = 200,
    this.showLegend = true,
    this.showCenterText = true,
  });

  @override
  State<AssetAllocationDonutChart> createState() => _AssetAllocationDonutChartState();
}

class _AssetAllocationDonutChartState extends State<AssetAllocationDonutChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  int? _selectedIndex;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        // Donut Chart
        SizedBox(
          width: widget.size,
          height: widget.size,
          child: GestureDetector(
            onTapDown: (details) {
              final renderBox = context.findRenderObject() as RenderBox;
              final localPosition = renderBox.globalToLocal(details.globalPosition);
              final center = Offset(widget.size / 2, widget.size / 2);
              final distance = (localPosition - center).distance;
              final radius = widget.size / 2;
              
              // Check if tap is within donut ring
              if (distance > radius * 0.4 && distance < radius * 0.9) {
                // Calculate which segment was tapped
                final angle = math.atan2(
                  localPosition.dy - center.dy,
                  localPosition.dx - center.dx,
                );
                final normalizedAngle = (angle + math.pi / 2 + 2 * math.pi) % (2 * math.pi);
                
                double cumulativeAngle = 0;
                for (int i = 0; i < widget.allocations.length; i++) {
                  final sweepAngle = (widget.allocations[i].percentage / 100) * 2 * math.pi;
                  if (normalizedAngle >= cumulativeAngle &&
                      normalizedAngle < cumulativeAngle + sweepAngle) {
                    setState(() {
                      _selectedIndex = _selectedIndex == i ? null : i;
                    });
                    break;
                  }
                  cumulativeAngle += sweepAngle;
                }
              }
            },
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return CustomPaint(
                  painter: DonutChartPainter(
                    allocations: widget.allocations,
                    isDark: isDark,
                    animationValue: _animation.value,
                    selectedIndex: _selectedIndex,
                  ),
                );
              },
            ),
          ),
        ),

        // Center Text (if enabled)
        if (widget.showCenterText)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Text(
              'Asset Allocation',
              style: AppTypography.titleSmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ),

        // Legend (if enabled)
        if (widget.showLegend) ...[
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: widget.allocations.asMap().entries.map((entry) {
              final index = entry.key;
              final allocation = entry.value;
              final isSelected = _selectedIndex == index || _selectedIndex == null;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedIndex = _selectedIndex == index ? null : index;
                  });
                },
                child: Opacity(
                  opacity: isSelected ? 1.0 : 0.4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected && _selectedIndex == index
                          ? allocation.color.withOpacity(0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected && _selectedIndex == index
                            ? allocation.color
                            : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: allocation.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          allocation.assetClass,
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                            fontWeight: isSelected && _selectedIndex == index
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${allocation.percentage.toStringAsFixed(1)}%',
                          style: AppTypography.labelSmall.copyWith(
                            color: allocation.color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}

/// Custom Painter for Donut Chart
class DonutChartPainter extends CustomPainter {
  final List<AssetAllocationData> allocations;
  final bool isDark;
  final double animationValue;
  final int? selectedIndex;

  DonutChartPainter({
    required this.allocations,
    required this.isDark,
    required this.animationValue,
    this.selectedIndex,
  });

  final List<Color> _defaultColors = [
    const Color(0xFF6366F1), // Indigo
    const Color(0xFF10B981), // Green
    const Color(0xFFF59E0B), // Amber
    const Color(0xFFEF4444), // Red
    const Color(0xFF8B5CF6), // Purple
    const Color(0xFF06B6D4), // Cyan
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 8;
    final innerRadius = outerRadius * 0.5; // Larger donut hole for cleaner look
    final strokeWidth = outerRadius - innerRadius;

    double startAngle = -math.pi / 2; // Start at top

    for (int i = 0; i < allocations.length; i++) {
      final allocation = allocations[i];
      final sweepAngle = (allocation.percentage / 100) * 2 * math.pi * animationValue;
      final isSelected = selectedIndex == i;

      // Use custom color or default
      final color = allocation.color;
      final paintColor = isSelected
          ? color.withOpacity(1.0)
          : selectedIndex != null
              ? color.withOpacity(0.4)
              : color;

      // Draw arc segment with better spacing
      final paint = Paint()
        ..color = paintColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerRadius - strokeWidth / 2),
        startAngle,
        sweepAngle,
        false,
        paint,
      );

      // Draw percentage label on segment (only if > 5% to avoid clutter)
      if (allocation.percentage > 5 && sweepAngle > 0.4 && animationValue > 0.5) {
        final labelAngle = startAngle + sweepAngle / 2;
        final labelRadius = (outerRadius + innerRadius) / 2;
        final labelX = center.dx + labelRadius * math.cos(labelAngle);
        final labelY = center.dy + labelRadius * math.sin(labelAngle);

        final textPainter = TextPainter(
          text: TextSpan(
            text: '${allocation.percentage.toStringAsFixed(0)}%',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              shadows: [
                Shadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
          textDirection: ui.TextDirection.ltr,
        );
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(
            labelX - textPainter.width / 2,
            labelY - textPainter.height / 2,
          ),
        );
      }

      startAngle += sweepAngle;
    }

    // Draw center circle (donut hole)
    final centerPaint = Paint()
      ..color = isDark ? AppColors.darkBackground : AppColors.neutral50
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, innerRadius, centerPaint);
  }

  @override
  bool shouldRepaint(covariant DonutChartPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.allocations != allocations;
  }
}

