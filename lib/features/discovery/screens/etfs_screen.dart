import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/gradient_app_bar.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';

/// ETFs Discovery Screen
/// Dedicated screen for browsing and investing in ETFs
class ETFsScreen extends StatefulWidget {
  const ETFsScreen({super.key});

  @override
  State<ETFsScreen> createState() => _ETFsScreenState();
}

class _ETFsScreenState extends State<ETFsScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: GradientAppBar(
        title: 'ETFs',
        automaticallyImplyLeading: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),
              
              // Header
              Text(
                'Exchange-Traded Funds',
                style: AppTypography.headlineMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Diversified investment funds that trade like stocks',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // ETF Options
              _buildETFOption(
                'NGX All-Share ETF',
                'Tracks the Nigerian Stock Exchange All-Share Index',
                '+2.4%',
                Icons.show_chart,
                isDark,
              ),
              const SizedBox(height: AppSpacing.md),
              _buildETFOption(
                'Banking Sector ETF',
                'Focused on Nigerian banking stocks',
                '+1.8%',
                Icons.account_balance,
                isDark,
              ),
              const SizedBox(height: AppSpacing.md),
              _buildETFOption(
                'Consumer Goods ETF',
                'Diversified exposure to consumer goods companies',
                '+1.2%',
                Icons.shopping_bag_outlined,
                isDark,
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Info Card
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          'About ETFs',
                          style: AppTypography.titleSmall.copyWith(
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'ETFs provide instant diversification by holding a basket of stocks. They trade throughout the day like individual stocks but offer the diversification of a mutual fund.',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildETFOption(
    String name,
    String description,
    String change,
    IconData icon,
    bool isDark,
  ) {
    final isPositive = change.startsWith('+');
    
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: (isDark ? AppColors.brandMint : AppColors.brandPrimary)
                  .withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
              size: 32,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  description,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            change,
            style: AppTypography.titleSmall.copyWith(
              color: isPositive ? AppColors.success : AppColors.error,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
