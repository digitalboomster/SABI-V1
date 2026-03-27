import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../models/savings_product.dart';
import 'product_icon.dart';

/// Large Icon Button (96x96px) - Visual-first, no text labels
/// Used for product selection and quick actions
class LargeIconButton extends StatefulWidget {
  final SavingsProductType type;
  final Color color;
  final VoidCallback? onTap;
  final bool isSelected;
  final bool isActive;
  final double size;

  const LargeIconButton({
    super.key,
    required this.type,
    required this.color,
    this.onTap,
    this.isSelected = false,
    this.isActive = true,
    this.size = 96.0,
  });

  @override
  State<LargeIconButton> createState() => _LargeIconButtonState();
}

class _LargeIconButtonState extends State<LargeIconButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          final scale = _isPressed ? 0.95 : 1.0;
          final glowOpacity = widget.isActive && widget.isSelected
              ? 0.3 + (_pulseController.value * 0.2)
              : 0.0;

          return Transform.scale(
            scale: scale,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: widget.isSelected
                    ? widget.color.withOpacity(0.2)
                    : (isDark ? AppColors.darkSurface : AppColors.white),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: widget.isSelected
                      ? widget.color
                      : (isDark ? AppColors.darkBorder : AppColors.borderLight),
                  width: widget.isSelected ? 3 : 1,
                ),
                boxShadow: [
                  if (glowOpacity > 0)
                    BoxShadow(
                      color: widget.color.withOpacity(glowOpacity),
                      blurRadius: 20,
                      spreadRadius: 4,
                    ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: ProductIcon(
                  type: widget.type,
                  size: widget.size * 0.5,
                  color: widget.color,
                  showBackground: false,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

