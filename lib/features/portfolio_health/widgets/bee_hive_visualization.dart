import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_spacing.dart';
import '../models/health_score.dart';

/// Bee Hive Visualization Widget
/// Honeycomb pattern that fills based on health score
class BeeHiveVisualization extends StatefulWidget {
  final PortfolioHealthScore healthScore;
  final double size;

  const BeeHiveVisualization({
    super.key,
    required this.healthScore,
    this.size = 200,
  });

  @override
  State<BeeHiveVisualization> createState() => _BeeHiveVisualizationState();
}

class _BeeHiveVisualizationState extends State<BeeHiveVisualization>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _animation = Tween<double>(
      begin: 0.0,
      end: widget.healthScore.overallScore / 100,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));

    _animationController.forward();
  }

  @override
  void didUpdateWidget(BeeHiveVisualization oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.healthScore.overallScore != widget.healthScore.overallScore) {
      _animation = Tween<double>(
        begin: oldWidget.healthScore.overallScore / 100,
        end: widget.healthScore.overallScore / 100,
      ).animate(CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ));
      _animationController.reset();
      _animationController.forward();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Column(
          children: [
            SizedBox(
              width: widget.size,
              height: widget.size,
              child: CustomPaint(
                painter: BeeHivePainter(
                  fillPercentage: _animation.value,
                  isDark: isDark,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              '${(widget.healthScore.overallScore).toStringAsFixed(0)}%',
              style: AppTypography.displayMedium.copyWith(
                color: _getStatusColor(widget.healthScore.status, isDark),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              widget.healthScore.status,
              style: AppTypography.bodyMedium.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        );
      },
    );
  }

  Color _getStatusColor(String status, bool isDark) {
    switch (status) {
      case 'Excellent':
        return AppColors.success;
      case 'Good':
        return AppColors.gold;
      case 'Fair':
        return AppColors.warning;
      case 'Needs Attention':
        return AppColors.error;
      default:
        return isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    }
  }
}

/// Custom painter for honeycomb pattern
class BeeHivePainter extends CustomPainter {
  final double fillPercentage; // 0.0 to 1.0
  final bool isDark;

  BeeHivePainter({
    required this.fillPercentage,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.35;
    final hexRadius = radius * 0.3; // Radius of each hexagon

    // Draw honeycomb pattern - 7 hexagons in pattern (1 center + 6 around)
    final hexagons = _generateHexagonCenters(center, hexRadius * 1.8);

    // Calculate how many hexagons to fill based on percentage
    final totalHexagons = hexagons.length;
    final filledHexagons = (totalHexagons * fillPercentage).floor();

    for (int i = 0; i < hexagons.length; i++) {
      final isFilled = i < filledHexagons;
      final partialFill = i == filledHexagons
          ? (totalHexagons * fillPercentage) - filledHexagons
          : (isFilled ? 1.0 : 0.0);

      _drawHexagon(
        canvas,
        hexagons[i],
        hexRadius,
        isFilled,
        partialFill,
      );
    }
  }

  List<Offset> _generateHexagonCenters(Offset center, double spacing) {
    final centers = <Offset>[];
    
    // Center hexagon
    centers.add(center);

    // 6 hexagons around center
    for (int i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) - (math.pi / 2);
      centers.add(Offset(
        center.dx + spacing * math.cos(angle),
        center.dy + spacing * math.sin(angle),
      ));
    }

    return centers;
  }

  void _drawHexagon(
    Canvas canvas,
    Offset center,
    double radius,
    bool isFilled,
    double partialFill,
  ) {
    final path = Path();
    
    // Create hexagon path
    for (int i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) - (math.pi / 2);
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    // Draw border
    final borderPaint = Paint()
      ..color = isDark ? AppColors.darkBorder : AppColors.borderMedium
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawPath(path, borderPaint);

    // Draw fill
    if (partialFill > 0) {
      final fillPaint = Paint()
        ..color = _getFillColor().withOpacity(0.8 * partialFill)
        ..style = PaintingStyle.fill;

      canvas.drawPath(path, fillPaint);
    }
  }

  Color _getFillColor() {
    if (fillPercentage >= 0.85) return AppColors.success;
    if (fillPercentage >= 0.70) return AppColors.gold;
    if (fillPercentage >= 0.55) return AppColors.warning;
    return AppColors.error;
  }

  @override
  bool shouldRepaint(covariant BeeHivePainter oldDelegate) {
    return oldDelegate.fillPercentage != fillPercentage ||
        oldDelegate.isDark != isDark;
  }
}

