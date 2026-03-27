import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/gradient_app_bar.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../marketplace/models/partner_fund.dart';

/// Bonds Discovery Screen
/// Dedicated screen for browsing and investing in bonds
class BondsScreen extends StatefulWidget {
  const BondsScreen({super.key});

  @override
  State<BondsScreen> createState() => _BondsScreenState();
}

class _BondsScreenState extends State<BondsScreen> {
  List<PartnerFund> _funds = [];
  bool _isLoading = true;
  String _sortBy = 'return';
  bool _sortAscending = false;

  @override
  void initState() {
    super.initState();
    _loadFunds();
  }

  Future<void> _loadFunds() async {
    setState(() {
      _isLoading = true;
    });

    // Get mock bond funds
    final allFunds = _getMockBondFunds();
    
    setState(() {
      _funds = allFunds;
      _applySort();
      _isLoading = false;
    });
  }

  List<PartnerFund> _getMockBondFunds() {
    return [
      PartnerFund(
        id: 'cordros_bond',
        partnerName: 'Cordros',
        fundName: 'Cordros Fixed Income Fund',
        fundType: 'Bond',
        threeYearAverageReturn: 11.3,
        fees: 1.0,
        minimumInvestment: 25000,
        description: 'Fixed income fund focusing on government and corporate bonds',
        fundManager: 'Cordros Asset Management',
        launchDate: DateTime(2021, 1, 1),
      ),
      PartnerFund(
        id: 'arm_bond',
        partnerName: 'ARM',
        fundName: 'ARM Government Bond Fund',
        fundType: 'Bond',
        threeYearAverageReturn: 10.8,
        fees: 0.9,
        minimumInvestment: 50000,
        description: 'Conservative bond fund investing in Nigerian government securities',
        fundManager: 'ARM Investment Managers',
        launchDate: DateTime(2019, 3, 1),
      ),
    ];
  }

  void _applySort() {
    _funds.sort((a, b) {
      int compare = 0;
      switch (_sortBy) {
        case 'return':
          compare = a.threeYearAverageReturn.compareTo(b.threeYearAverageReturn);
          break;
        case 'fees':
          compare = a.fees.compareTo(b.fees);
          break;
        case 'partner':
          compare = a.partnerName.compareTo(b.partnerName);
          break;
      }
      return _sortAscending ? compare : -compare;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: GradientAppBar(
        title: 'Bonds',
        automaticallyImplyLeading: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Sort Row
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: Row(
                children: [
                  Text(
                    'Sort by:',
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  DropdownButton<String>(
                    value: _sortBy,
                    underline: const SizedBox.shrink(),
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                    dropdownColor: isDark ? AppColors.darkSurface : AppColors.white,
                    items: const [
                      DropdownMenuItem(value: 'return', child: Text('Return')),
                      DropdownMenuItem(value: 'fees', child: Text('Fees')),
                      DropdownMenuItem(value: 'partner', child: Text('Partner')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _sortBy = value;
                          _applySort();
                        });
                      }
                    },
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                    onPressed: () {
                      setState(() {
                        _sortAscending = !_sortAscending;
                        _applySort();
                      });
                    },
                  ),
                ],
              ),
            ),

            // Funds List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _funds.isEmpty
                      ? Center(
                          child: Text(
                            'No bond funds found',
                            style: AppTypography.bodyMedium.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.screenPadding,
                          ),
                          itemCount: _funds.length,
                          itemBuilder: (context, index) {
                            final fund = _funds[index];
                            return _buildFundCard(fund, isDark);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFundCard(PartnerFund fund, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: OriginCard(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Partner Name
            Text(
              fund.partnerName,
              style: AppTypography.labelMedium.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            
            // Fund Name
            Text(
              fund.fundName,
              style: AppTypography.titleMedium.copyWith(
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            
            // Metrics
            Row(
              children: [
                Expanded(
                  child: _buildMetric(
                    '3-Year Avg Return',
                    '${fund.threeYearAverageReturn.toStringAsFixed(1)}%',
                    AppColors.success,
                    isDark,
                  ),
                ),
                Expanded(
                  child: _buildMetric(
                    'Fees',
                    '${fund.fees.toStringAsFixed(2)}%',
                    AppColors.textSecondary,
                    isDark,
                  ),
                ),
                Expanded(
                  child: _buildMetric(
                    'Min Investment',
                    '₦${NumberFormat('#,##0').format(fund.minimumInvestment)}',
                    AppColors.gold,
                    isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            
            // View Details Button
            OriginButton(
              text: 'View Details',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Bond details coming soon'),
                  ),
                );
              },
              isOutlined: true,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetric(String label, String value, Color valueColor, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          style: AppTypography.bodyMedium.copyWith(
            color: valueColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
