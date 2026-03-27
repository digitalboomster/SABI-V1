import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/mock_portfolio.dart';
import '../services/mock_portfolio_service.dart';
import 'saved_mock_portfolios_screen.dart';

/// Review Mock Portfolio Screen
/// Shows generated mock portfolio with details and projected growth
class ReviewMockPortfolioScreen extends StatefulWidget {
  final MockPortfolio mockPortfolio;

  const ReviewMockPortfolioScreen({
    super.key,
    required this.mockPortfolio,
  });

  @override
  State<ReviewMockPortfolioScreen> createState() => _ReviewMockPortfolioScreenState();
}

class _ReviewMockPortfolioScreenState extends State<ReviewMockPortfolioScreen> {
  final _nameController = TextEditingController();
  final _mockPortfolioService = MockPortfolioService();
  String _selectedTimeframe = '1Y';

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.mockPortfolio.name;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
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
          'Review Mock Portfolio',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),
              
              Text(
                'Your Mock Portfolio',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              
              // Portfolio Name Input
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Portfolio Name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: isDark ? AppColors.darkSurface : AppColors.white,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              
              // Risk Profile Slider
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Risk Profile: ${widget.mockPortfolio.riskLevel}',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Text(
                          'Conservative',
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: widget.mockPortfolio.riskTolerance,
                            min: 0,
                            max: 100,
                            divisions: 10,
                            label: widget.mockPortfolio.riskLevel,
                            onChanged: null, // Read-only in review
                            activeColor: AppColors.gold,
                          ),
                        ),
                        Text(
                          'Aggressive',
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              
              // Asset Allocation
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Value',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '₦${NumberFormat('#,##0.00').format(widget.mockPortfolio.initialInvestment)}',
                      style: AppTypography.displayMedium.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const Divider(),
                    const SizedBox(height: AppSpacing.lg),
                    
                    // Asset Breakdown
                    ...widget.mockPortfolio.allocations.map((allocation) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              allocation.category,
                              style: AppTypography.bodyMedium.copyWith(
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${allocation.percentage.toStringAsFixed(0)}%',
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.gold,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              
              // Your Assets (Top Holdings)
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Assets',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ...widget.mockPortfolio.allocations.take(3).map((allocation) {
                      final value = widget.mockPortfolio.initialInvestment * (allocation.percentage / 100);
                      final percentage = allocation.percentage;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                allocation.instruments.isNotEmpty
                                    ? allocation.instruments.first.name
                                    : allocation.category,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              '₦${NumberFormat('#,##0.00').format(value)} (${percentage.toStringAsFixed(2)}%)',
                              style: AppTypography.bodyMedium.copyWith(
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              
              // Projected Growth Graph
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Projected Growth',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    
                    // Timeframe Selector
                    Row(
                      children: ['1Y', '5Y', '10Y', 'Max'].map((timeframe) {
                        final selected = _selectedTimeframe == timeframe;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedTimeframe = timeframe;
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: AppSpacing.sm),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.gold.withOpacity(0.15)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: selected
                                    ? AppColors.gold
                                    : (isDark ? AppColors.darkBorder : AppColors.borderLight),
                              ),
                            ),
                            child: Text(
                              timeframe,
                              style: AppTypography.bodySmall.copyWith(
                                color: selected
                                    ? AppColors.gold
                                    : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    
                    // Simplified Projected Growth Chart
                    SizedBox(
                      height: 200,
                      child: _buildProjectedGrowthChart(isDark),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    
                    // Key Metrics
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildMetric(
                          'Initial Investment',
                          '₦${NumberFormat('#,##0').format(widget.mockPortfolio.initialInvestment)}',
                          isDark,
                        ),
                        _buildMetric(
                          'Projected 1Y',
                          '+₦${NumberFormat('#,##0').format(widget.mockPortfolio.simulated1YPerformance)}',
                          isDark,
                        ),
                        _buildMetric(
                          'Dividend Yield',
                          '${widget.mockPortfolio.dividendYield.toStringAsFixed(1)}%',
                          isDark,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              
              // Action Buttons
              OriginButton(
                text: 'Save Mock Portfolio',
                onPressed: _saveMockPortfolio,
                backgroundColor: AppColors.gold,
                textColor: AppColors.charcoal,
              ),
              const SizedBox(height: AppSpacing.md),
              OriginButton(
                text: 'Refine Portfolio',
                onPressed: () {
                  Navigator.of(context).pop();
                },
                isOutlined: true,
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProjectedGrowthChart(bool isDark) {
    // Generate projected data points
    final dataPoints = <FlSpot>[];
    final initialValue = widget.mockPortfolio.initialInvestment;
    final returnRate = widget.mockPortfolio.projectedReturn1Y / 100;
    
    int periods = 12; // 12 months
    if (_selectedTimeframe == '5Y') periods = 60;
    if (_selectedTimeframe == '10Y') periods = 120;
    if (_selectedTimeframe == 'Max') periods = 120;
    
    for (int i = 0; i <= periods; i++) {
      final value = initialValue * (1 + returnRate * (i / 12));
      dataPoints.add(FlSpot(i.toDouble(), value));
    }
    
    final maxValue = dataPoints.map((e) => e.y).reduce((a, b) => a > b ? a : b);
    final minValue = initialValue;
    
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: periods.toDouble(),
        minY: minValue * 0.9,
        maxY: maxValue * 1.1,
        titlesData: const FlTitlesData(show: false),
        gridData: FlGridData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: dataPoints,
            isCurved: true,
            color: AppColors.success,
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  AppColors.success.withOpacity(0.3),
                  Colors.transparent,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetric(String label, String value, bool isDark) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.titleSmall.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Future<void> _saveMockPortfolio() async {
    try {
      final updatedPortfolio = MockPortfolio(
        id: widget.mockPortfolio.id,
        userId: widget.mockPortfolio.userId,
        name: _nameController.text,
        riskTolerance: widget.mockPortfolio.riskTolerance,
        investmentGoal: widget.mockPortfolio.investmentGoal,
        initialInvestment: widget.mockPortfolio.initialInvestment,
        allocations: widget.mockPortfolio.allocations,
        projectedReturn1Y: widget.mockPortfolio.projectedReturn1Y,
        projectedReturn5Y: widget.mockPortfolio.projectedReturn5Y,
        projectedReturn10Y: widget.mockPortfolio.projectedReturn10Y,
        dividendYield: widget.mockPortfolio.dividendYield,
        createdAt: widget.mockPortfolio.createdAt,
        lastModified: DateTime.now(),
      );
      
      await _mockPortfolioService.saveMockPortfolio(updatedPortfolio);
      
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const SavedMockPortfoliosScreen(),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving portfolio: $e')),
        );
      }
    }
  }
}

