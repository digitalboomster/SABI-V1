import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../widgets/bee_route_flow.dart';
import '../../../widgets/origin_card.dart';
import '../services/savings_wallet_service.dart';
import '../../portfolio/services/virtual_wallet_service.dart';
import 'package:intl/intl.dart';

/// Money Flow Screen - Transactional Flow Moodboard
/// Visual bee route flow showing honey (savings), pollen (income), nectar (spending)
class MoneyFlowScreen extends StatefulWidget {
  const MoneyFlowScreen({super.key});

  @override
  State<MoneyFlowScreen> createState() => _MoneyFlowScreenState();
}

class _MoneyFlowScreenState extends State<MoneyFlowScreen> {
  final SavingsWalletService _savingsWallet = SavingsWalletService(
    VirtualWalletService(),
  );
  
  double _income = 0.0;
  double _savings = 0.0;
  double _spending = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // Calculate from actual transaction data
      final totalSavings = await _savingsWallet.getTotalSavings();
      final allProducts = await _savingsWallet.getAllProducts();
      
      // Calculate income from deposits
      double totalIncome = 0.0;
      for (final product in allProducts) {
        // This would be calculated from transaction history
        // For now, estimate based on savings growth
        totalIncome += product.balance * 0.1; // Rough estimate
      }
      
      setState(() {
        _income = totalIncome > 0 ? totalIncome : 200000; // Fallback if no data
        _savings = totalSavings;
        _spending = _income - _savings;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Money Flow',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Bee Route Flow Visualization
                    Center(
                      child: BeeRouteFlow(
                        income: _income,
                        savings: _savings,
                        spending: _spending,
                        size: 300,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Flow Breakdown Cards
                    _buildFlowCard(
                      'Pollen',
                      _income,
                      AppColors.gold,
                      'Income',
                      isDark,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildFlowCard(
                      'Honey',
                      _savings,
                      AppColors.success,
                      'Savings',
                      isDark,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildFlowCard(
                      'Nectar',
                      _spending,
                      AppColors.error,
                      'Spending',
                      isDark,
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // AI Narrative
                    OriginCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text('🐝', style: TextStyle(fontSize: 24)),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                'Nahl\'s Insight',
                                style: AppTypography.titleMedium.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            _generateNarrative(),
                            style: AppTypography.bodyMedium.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                              height: 1.6,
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

  Widget _buildFlowCard(
    String label,
    double amount,
    Color color,
    String description,
    bool isDark,
  ) {
    final percentage = (_income > 0) ? (amount / _income * 100) : 0.0;

    return OriginCard(
      child: Row(
        children: [
          // Icon
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                label == 'Pollen' ? '🌼' : label == 'Honey' ? '🍯' : '🌸',
                style: const TextStyle(fontSize: 28),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  description,
                  style: AppTypography.labelMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₦${NumberFormat('#,##0').format(amount)}',
                  style: AppTypography.titleLarge.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${percentage.toStringAsFixed(1)}%',
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _generateNarrative() {
    final savingsRate = _income > 0 ? (_savings / _income * 100) : 0.0;
    
    if (savingsRate >= 20) {
      return 'You\'re gathering excellent pollen this month! Your honey storage (${savingsRate.toStringAsFixed(0)}% savings rate) shows strong financial discipline. Keep it up! 🐝';
    } else if (savingsRate >= 10) {
      return 'Good pollen gathering! You\'re storing ${savingsRate.toStringAsFixed(0)}% as honey. Consider increasing your savings rate to 20% for better financial security.';
    } else {
      return 'Your nectar (spending) is high relative to honey (savings). Consider reducing spending or increasing income to improve your savings rate.';
    }
  }
}

