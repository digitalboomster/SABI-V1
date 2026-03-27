import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/partner_fund.dart';

/// Partner Marketplace Screen
/// Displays partner funds with transparency metrics (returns, fees, minimum investment)
class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  List<PartnerFund> _funds = [];
  List<PartnerFund> _filteredFunds = [];
  bool _isLoading = true;
  String _selectedFilter = 'All'; // All, Equity, Bond, Money Market
  String _sortBy = 'return'; // return, fees, partner
  bool _sortAscending = false;

  @override
  void initState() {
    super.initState();
    _loadPartnerFunds();
  }

  Future<void> _loadPartnerFunds() async {
    // Mock partner funds data
    // In production, this would come from backend API
    setState(() {
      _funds = _getMockPartnerFunds();
      _applyFilters();
      _isLoading = false;
    });
  }

  List<PartnerFund> _getMockPartnerFunds() {
    return [
      PartnerFund(
        id: 'cordros_growth_1',
        partnerName: 'Cordros',
        fundName: 'Cordros Growth Fund',
        fundType: 'Equity',
        threeYearAverageReturn: 14.2,
        fees: 1.5,
        minimumInvestment: 10000,
        description: 'Aggressive growth fund focusing on Nigerian equities',
        fundManager: 'Cordros Asset Management',
        launchDate: DateTime(2020, 1, 1),
      ),
      PartnerFund(
        id: 'alpha_morgan_balanced',
        partnerName: 'Alpha Morgan',
        fundName: 'Alpha Morgan Balanced Fund',
        fundType: 'Balanced',
        threeYearAverageReturn: 12.8,
        fees: 1.2,
        minimumInvestment: 50000,
        description: 'Balanced fund with mix of equities and bonds',
        fundManager: 'Alpha Morgan Capital',
        launchDate: DateTime(2019, 6, 1),
      ),
      PartnerFund(
        id: 'arm_money_market',
        partnerName: 'ARM',
        fundName: 'ARM Money Market Fund',
        fundType: 'Money Market',
        threeYearAverageReturn: 8.5,
        fees: 0.8,
        minimumInvestment: 10000,
        description: 'Low-risk money market fund for capital preservation',
        fundManager: 'ARM Investment Managers',
        launchDate: DateTime(2018, 3, 1),
      ),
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
        id: 'alpha_morgan_equity',
        partnerName: 'Alpha Morgan',
        fundName: 'Alpha Morgan Equity Fund',
        fundType: 'Equity',
        threeYearAverageReturn: 15.7,
        fees: 1.8,
        minimumInvestment: 50000,
        description: 'High-growth equity fund with focus on tech and banking sectors',
        fundManager: 'Alpha Morgan Capital',
        launchDate: DateTime(2020, 9, 1),
      ),
      PartnerFund(
        id: 'arm_shariah',
        partnerName: 'ARM',
        fundName: 'ARM Shariah Compliant Fund',
        fundType: 'Equity',
        threeYearAverageReturn: 13.1,
        fees: 1.3,
        minimumInvestment: 10000,
        description: 'Shariah-compliant equity fund for ethical investors',
        isShariahCompliant: true,
        fundManager: 'ARM Investment Managers',
        launchDate: DateTime(2022, 1, 1),
      ),
    ];
  }

  void _applyFilters() {
    List<PartnerFund> filtered = List.from(_funds);

    // Filter by type
    if (_selectedFilter != 'All') {
      filtered = filtered.where((fund) => fund.fundType == _selectedFilter).toList();
    }

    // Sort
    filtered.sort((a, b) {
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

    setState(() {
      _filteredFunds = filtered;
    });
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
          'Partner Marketplace',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Filter and Sort Row
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: Column(
                children: [
                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['All', 'Equity', 'Bond', 'Money Market', 'Balanced'].map((filter) {
                        final isSelected = _selectedFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: FilterChip(
                            label: Text(filter),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                _selectedFilter = filter;
                                _applyFilters();
                              });
                            },
                            selectedColor: AppColors.gold.withOpacity(0.3),
                            checkmarkColor: AppColors.charcoal,
                            labelStyle: AppTypography.bodyMedium.copyWith(
                              color: isSelected
                                  ? AppColors.charcoal
                                  : (isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  
                  // Sort Dropdown
                  Row(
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
                              _applyFilters();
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
                            _applyFilters();
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Funds List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredFunds.isEmpty
                      ? Center(
                          child: Text(
                            'No funds found',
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
                          itemCount: _filteredFunds.length,
                          itemBuilder: (context, index) {
                            final fund = _filteredFunds[index];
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
            // Partner Name and Shariah Badge
            Row(
              children: [
                Expanded(
                  child: Text(
                    fund.partnerName,
                    style: AppTypography.labelMedium.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
                if (fund.isShariahCompliant)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.success,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'Shariah',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.success,
                      ),
                    ),
                  ),
              ],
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
            
            // Transparency Metrics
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
            
            // Fund Type
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurface
                    : AppColors.offWhite,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                fund.fundType,
                style: AppTypography.labelSmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            
            // Connect/View Button
            OriginButton(
              text: 'View Details',
              onPressed: () {
                // Navigate to fund details
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => MarketplaceScreen(),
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

