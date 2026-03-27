import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../../core/theme/app_colors.dart';

/// Bee Route Flow Visualization
/// Shows money movement: honey (savings), pollen (income), nectar (spending)
class BeeRouteFlow extends StatelessWidget {
  final double income;
  final double savings;
  final double spending;
  final double size;

  const BeeRouteFlow({
    super.key,
    required this.income,
    required this.savings,
    required this.spending,
    this.size = 300.0,
  });

  @override
  Widget build(BuildContext context) {
    final total = income + savings + spending;
    final incomePercent = total > 0 ? income / total : 0.0;
    final savingsPercent = total > 0 ? savings / total : 0.0;
    final spendingPercent = total > 0 ? spending / total : 0.0;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BeeRoutePainter(
          incomePercent: incomePercent,
          savingsPercent: savingsPercent,
          spendingPercent: spendingPercent,
        ),
      ),
    );
  }
}

class _BeeRoutePainter extends CustomPainter {
  final double incomePercent;
  final double savingsPercent;
  final double spendingPercent;

  _BeeRoutePainter({
    required this.incomePercent,
    required this.savingsPercent,
    required this.spendingPercent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.35;

    // Draw paths (bee routes)
    final incomeAngle = incomePercent * 2 * math.pi;
    final savingsAngle = savingsPercent * 2 * math.pi;
    final spendingAngle = spendingPercent * 2 * math.pi;

    // Pollen path (income) - Yellow
    _drawPath(
      canvas,
      center,
      radius,
      0,
      incomeAngle,
      AppColors.gold,
      'Pollen',
    );

    // Honey path (savings) - Green
    _drawPath(
      canvas,
      center,
      radius,
      incomeAngle,
      savingsAngle,
      AppColors.success,
      'Honey',
    );

    // Nectar path (spending) - Red
    _drawPath(
      canvas,
      center,
      radius,
      incomeAngle + savingsAngle,
      spendingAngle,
      AppColors.error,
      'Nectar',
    );

    // Draw bee icon in center
    _drawBee(canvas, center);
  }

  void _drawPath(
    Canvas canvas,
    Offset center,
    double radius,
    double startAngle,
    double sweepAngle,
    Color color,
    String label,
  ) {
    final paint = Paint()
      ..color = color.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle - math.pi / 2,
      sweepAngle,
      false,
      paint,
    );

    // Draw arrow at end
    final endAngle = startAngle + sweepAngle - math.pi / 2;
    final endX = center.dx + radius * math.cos(endAngle);
    final endY = center.dy + radius * math.sin(endAngle);
    final endPoint = Offset(endX, endY);

    _drawArrow(canvas, endPoint, endAngle, color);
  }

  void _drawArrow(Canvas canvas, Offset point, double angle, Color color) {
    final arrowPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    final arrowSize = 12.0;
    final arrowAngle = math.pi / 6;

    path.moveTo(point.dx, point.dy);
    path.lineTo(
      point.dx - arrowSize * math.cos(angle - arrowAngle),
      point.dy - arrowSize * math.sin(angle - arrowAngle),
    );
    path.lineTo(
      point.dx - arrowSize * math.cos(angle + arrowAngle),
      point.dy - arrowSize * math.sin(angle + arrowAngle),
    );
    path.close();

    canvas.drawPath(path, arrowPaint);
  }

  void _drawBee(Canvas canvas, Offset center) {
    // Simple bee icon (circle with stripes)
    final beePaint = Paint()
      ..color = AppColors.gold
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, 20, beePaint);

    // Stripes
    final stripePaint = Paint()
      ..color = AppColors.charcoal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (int i = -1; i <= 1; i++) {
      canvas.drawLine(
        Offset(center.dx - 15, center.dy + i * 5),
        Offset(center.dx + 15, center.dy + i * 5),
        stripePaint,
      );
    }
  }

  @override
  bool shouldRepaint(_BeeRoutePainter oldDelegate) {
    return oldDelegate.incomePercent != incomePercent ||
        oldDelegate.savingsPercent != savingsPercent ||
        oldDelegate.spendingPercent != spendingPercent;
  }
}

