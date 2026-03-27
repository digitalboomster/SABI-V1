import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../models/savings_product.dart';

/// Premium Product Icon Widget
/// Uses Material icons with proper styling - no emojis
class ProductIcon extends StatelessWidget {
  final SavingsProductType type;
  final double size;
  final Color? color;
  final bool showBackground;

  const ProductIcon({
    super.key,
    required this.type,
    this.size = 48.0,
    this.color,
    this.showBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final iconData = _getIconData(type);
    final iconColor = color ?? _getDefaultColor(type);

    if (!showBackground) {
      return Icon(
        iconData,
        size: size,
        color: iconColor,
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            iconColor.withValues(alpha: 0.2),
            iconColor.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.25),
        border: Border.all(
          color: iconColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Icon(
        iconData,
        size: size * 0.5,
        color: iconColor,
      ),
    );
  }

  IconData _getIconData(SavingsProductType type) {
    switch (type) {
      case SavingsProductType.flexisave:
        return Icons.account_balance_wallet_rounded;
      case SavingsProductType.goalPot:
        return Icons.flag_rounded;
      case SavingsProductType.vault:
        return Icons.lock_rounded;
      case SavingsProductType.smartsave:
        return Icons.auto_awesome_rounded;
      case SavingsProductType.savvydollar:
        return Icons.attach_money_rounded;
      case SavingsProductType.goldnest:
        return Icons.workspace_premium_rounded;
      case SavingsProductType.groupGoal:
        return Icons.people_rounded;
      case SavingsProductType.autoround:
        return Icons.autorenew_rounded;
      case SavingsProductType.challenge:
        return Icons.emoji_events_rounded;
      case SavingsProductType.mudarabah:
        return Icons.account_balance_rounded;
    }
  }

  Color _getDefaultColor(SavingsProductType type) {
    switch (type) {
      case SavingsProductType.flexisave:
        return const Color(0xFF4A90E2); // Blue
      case SavingsProductType.goalPot:
        return const Color(0xFF50C878); // Green
      case SavingsProductType.vault:
        return const Color(0xFFFFB347); // Orange
      case SavingsProductType.smartsave:
        return const Color(0xFF9B59B6); // Purple
      case SavingsProductType.savvydollar:
        return const Color(0xFF2ECC71); // Emerald
      case SavingsProductType.goldnest:
        return const Color(0xFFFFD700); // Gold
      case SavingsProductType.groupGoal:
        return const Color(0xFF9B59B6); // Purple
      case SavingsProductType.autoround:
        return const Color(0xFF16A085); // Teal
      case SavingsProductType.challenge:
        return const Color(0xFFE74C3C); // Red
      case SavingsProductType.mudarabah:
        return const Color(0xFF16A085); // Teal
    }
  }
}

