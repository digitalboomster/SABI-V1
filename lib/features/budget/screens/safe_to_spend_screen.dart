import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../services/safe_to_spend_service.dart';

class SafeToSpendScreen extends StatefulWidget {
  const SafeToSpendScreen({super.key});

  @override
  State<SafeToSpendScreen> createState() => _SafeToSpendScreenState();
}

class _SafeToSpendScreenState extends State<SafeToSpendScreen> {
  final SafeToSpendService _service = SafeToSpendService();
  SafeToSpendResult? _result;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final result = await _service.calculateSafeToSpend();
      setState(() {
        _result = result;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormatter = NumberFormat.currency(symbol: '₦', decimalDigits: 0);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Safe to Spend',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadData,
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenPadding,
                  ),
                  children: [
                    const SizedBox(height: AppSpacing.lg),
                    OriginCard(
                      padding: const EdgeInsets.all(AppSpacing.cardPadding),
                      child: Column(
                        children: [
                          Text(
                            'You can safely spend',
                            style: AppTypography.bodyMedium.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _result != null
                                ? currencyFormatter.format(_result!.safeToSpend)
                                : '₦0',
                            style: AppTypography.headlineLarge.copyWith(
                              color: AppColors.gold,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_result != null) ...[
                      const SizedBox(height: AppSpacing.xl),
                      OriginCard(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Breakdown',
                              style: AppTypography.titleMedium.copyWith(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _buildBreakdownRow(
                              isDark,
                              'Available Cash',
                              currencyFormatter.format(_result!.availableCash),
                            ),
                            _buildBreakdownRow(
                              isDark,
                              'Upcoming Obligations',
                              currencyFormatter.format(_result!.upcomingObligations),
                            ),
                            _buildBreakdownRow(
                              isDark,
                              'Debt Payments',
                              currencyFormatter.format(_result!.debtPayments),
                            ),
                            _buildBreakdownRow(
                              isDark,
                              'Goal Contributions',
                              currencyFormatter.format(_result!.goalContributions),
                            ),
                            _buildBreakdownRow(
                              isDark,
                              'Emergency Buffer',
                              currencyFormatter.format(_result!.emergencyBuffer),
                            ),
                            const Divider(),
                            _buildBreakdownRow(
                              isDark,
                              'Total Reserved',
                              currencyFormatter.format(_result!.totalReserved),
                              isTotal: true,
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildBreakdownRow(
    bool isDark,
    String label,
    String value, {
    bool isTotal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? (isTotal
                      ? AppColors.darkTextPrimary
                      : AppColors.darkTextSecondary)
                  : (isTotal
                      ? AppColors.textPrimary
                      : AppColors.textSecondary),
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark
                  ? (isTotal
                      ? AppColors.darkTextPrimary
                      : AppColors.darkTextSecondary)
                  : (isTotal
                      ? AppColors.textPrimary
                      : AppColors.textSecondary),
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
