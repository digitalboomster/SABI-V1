import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/gradient_app_bar.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';

/// Managed Portfolios Discovery Screen
/// Dedicated screen for browsing managed portfolio products
class ManagedPortfoliosScreen extends StatefulWidget {
  const ManagedPortfoliosScreen({super.key});

  @override
  State<ManagedPortfoliosScreen> createState() => _ManagedPortfoliosScreenState();
}

class _ManagedPortfoliosScreenState extends State<ManagedPortfoliosScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: GradientAppBar(
        title: 'Managed Portfolios',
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
                'AI-Managed Portfolios',
                style: AppTypography.headlineMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Let our AI create and manage a diversified portfolio tailored to your risk profile',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Portfolio Options
              _buildPortfolioOption(
                'Balanced Growth',
                'Moderate risk with diversified assets',
                '12-15%',
                Icons.trending_up,
                isDark,
              ),
              const SizedBox(height: AppSpacing.md),
              _buildPortfolioOption(
                'Conservative',
                'Low risk with focus on capital preservation',
                '8-10%',
                Icons.shield_outlined,
                isDark,
              ),
              const SizedBox(height: AppSpacing.md),
              _buildPortfolioOption(
                'Aggressive Growth',
                'High risk for maximum returns',
                '15-20%',
                Icons.rocket_launch_outlined,
                isDark,
              ),
              const SizedBox(height: AppSpacing.xxl),

              // CTA
              OriginButton(
                text: 'Create Managed Portfolio',
                onPressed: () {
                  // Navigate to portfolio builder
                  Navigator.of(context).pop();
                  // TODO: Navigate to portfolio builder with managed portfolio option
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Portfolio builder coming soon'),
                    ),
                  );
                },
                isFullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPortfolioOption(
    String title,
    String description,
    String expectedReturn,
    IconData icon,
    bool isDark,
  ) {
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
                  title,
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
            expectedReturn,
            style: AppTypography.titleSmall.copyWith(
              color: AppColors.success,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
