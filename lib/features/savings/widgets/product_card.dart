import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../models/savings_product.dart';
import 'product_icon.dart';
import 'package:intl/intl.dart';

/// Premium Product Card Widget
/// Matches Portfolio screen's premium aesthetic with proper visual hierarchy
class ProductCard extends StatefulWidget {
  final SavingsProduct product;
  final VoidCallback? onTap;
  final bool isSelected;

  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.isSelected = false,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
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
    final summary = widget.product.getSummary();

    return GestureDetector(
      onTapDown: (_) {
        setState(() => _isPressed = true);
        _animationController.forward();
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        _animationController.reverse();
        widget.onTap?.call();
      },
      onTapCancel: () {
        setState(() => _isPressed = false);
        _animationController.reverse();
      },
      child: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          final scale = _isPressed ? 0.97 : 1.0;

          return Transform.scale(
            scale: scale,
            child: OriginCard(
              padding: const EdgeInsets.all(AppSpacing.sm),
              onTap: widget.onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header with icon and status
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Product Icon
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              summary.color.withValues(alpha: 0.2),
                              summary.color.withValues(alpha: 0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: summary.color.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Center(
                          child: ProductIcon(
                            type: summary.type,
                            size: 16,
                            showBackground: false,
                          ),
                        ),
                      ),
                      // Status indicator - icon only
                      if (widget.product.status == SavingsProductStatus.locked)
                        Icon(
                          Icons.lock,
                          size: 12,
                          color: AppColors.gold,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Product Name
                  Text(
                    summary.productName,
                    style: AppTypography.labelSmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                    maxLines: null,
                    overflow: TextOverflow.visible,
                  ),
                  const SizedBox(height: 4),
                  // Balance - use FittedBox to prevent overflow
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '₦${_formatCurrency(widget.product.balance)}',
                      style: AppTypography.labelLarge.copyWith(
                        color: summary.color,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                      maxLines: null,
                    ),
                  ),
                  // Progress for goals - only if there's space
                  if (summary.progress != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: summary.progress,
                              backgroundColor: isDark
                                  ? AppColors.darkSurface
                                  : AppColors.neutral200,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                summary.color,
                              ),
                              minHeight: 2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${(summary.progress! * 100).toStringAsFixed(0)}%',
                          style: AppTypography.labelSmall.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                            fontSize: 8,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount);
  }
}


