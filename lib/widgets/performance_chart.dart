import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:math' as math;
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../features/portfolio/models/portfolio_holding.dart' show PerformanceDataPoint;

/// Performance Chart Widget with Time Selectors
/// Displays portfolio performance over time with selectable timeframes
class PerformanceChart extends StatefulWidget {
  final List<PerformanceDataPoint> data;
  final double? currentValue;
  final double? changePercent;
  final String? title;
  final Color? lineColor;

  const PerformanceChart({
    super.key,
    required this.data,
    this.currentValue,
    this.changePercent,
    this.title,
    this.lineColor,
  });

  @override
  State<PerformanceChart> createState() => _PerformanceChartState();
}

class _PerformanceChartState extends State<PerformanceChart>
    with SingleTickerProviderStateMixin {
  String _selectedTimeframe = '1M'; // Default to 1 month
  final List<String> _timeframes = ['1D', '1W', '1M', '3M', '1Y', 'ALL'];
  late AnimationController _chartAnimationController;
  late Animation<double> _chartAnimation;

  @override
  void initState() {
    super.initState();
    _chartAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _chartAnimation = CurvedAnimation(
      parent: _chartAnimationController,
      curve: Curves.easeOutCubic,
    );
    _chartAnimationController.forward();
  }

  @override
  void dispose() {
    _chartAnimationController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(PerformanceChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _chartAnimationController.reset();
      _chartAnimationController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chartData = _getFilteredData();
    final lineColor = widget.lineColor ?? AppColors.gold;
    final isPositive = widget.changePercent != null && widget.changePercent! >= 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          if (widget.title != null) ...[
            Text(
              widget.title!,
              style: AppTypography.titleMedium.copyWith(
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Value and Change
          if (widget.currentValue != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₦${_formatCompactCurrency(widget.currentValue!)}',
                  style: AppTypography.titleLarge.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (widget.changePercent != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (isPositive ? AppColors.success : AppColors.error)
                          .withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${isPositive ? '+' : ''}${widget.changePercent!.toStringAsFixed(2)}%',
                      style: AppTypography.bodySmall.copyWith(
                        color: isPositive ? AppColors.success : AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          // Chart
          SizedBox(
            height: 200,
            child: chartData.isEmpty
                ? Center(
                    child: Text(
                      'No data available',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  )
                : AnimatedBuilder(
                    animation: _chartAnimation,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _chartAnimation.value,
                        child: Transform.scale(
                          scale: 0.95 + (_chartAnimation.value * 0.05),
                          child: LineChart(
                            _buildChartData(chartData, lineColor, isDark, _chartAnimation.value),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Timeframe Selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _timeframes.map((timeframe) {
              final isSelected = _selectedTimeframe == timeframe;
              return GestureDetector(
                onTap: () {
                  if (_selectedTimeframe != timeframe) {
                    setState(() {
                      _selectedTimeframe = timeframe;
                    });
                    // Restart animation on timeframe change
                    _chartAnimationController.reset();
                    _chartAnimationController.forward();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? lineColor.withOpacity(0.2)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? lineColor
                          : (isDark
                              ? AppColors.darkBorder
                              : AppColors.borderLight),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Text(
                    timeframe,
                    style: AppTypography.bodySmall.copyWith(
                      color: isSelected
                          ? lineColor
                          : (isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary),
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  List<PerformanceDataPoint> _getFilteredData() {
    if (widget.data.isEmpty) return [];
    if (_selectedTimeframe == 'ALL') return widget.data;

    final now = DateTime.now();
    DateTime cutoffDate;

    switch (_selectedTimeframe) {
      case '1D':
        cutoffDate = now.subtract(const Duration(days: 1));
        break;
      case '1W':
        cutoffDate = now.subtract(const Duration(days: 7));
        break;
      case '1M':
        cutoffDate = now.subtract(const Duration(days: 30));
        break;
      case '3M':
        cutoffDate = now.subtract(const Duration(days: 90));
        break;
      case '1Y':
        cutoffDate = now.subtract(const Duration(days: 365));
        break;
      default:
        return widget.data;
    }

    return widget.data.where((point) => point.date.isAfter(cutoffDate)).toList();
  }

  LineChartData _buildChartData(
    List<PerformanceDataPoint> data,
    Color lineColor,
    bool isDark,
    double animationValue,
  ) {
    if (data.isEmpty) {
      return LineChartData();
    }

    // Find min and max values for scaling
    final values = data.map((point) => point.value).toList();
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final range = maxValue - minValue;
    final padding = range * 0.1; // 10% padding

    // Animate spots based on animation value
    final spots = data.asMap().entries.map((entry) {
      final index = entry.key;
      final point = entry.value;
      // Interpolate value based on animation progress
      final animatedValue = minValue + (point.value - minValue) * animationValue;
      return FlSpot(index.toDouble(), animatedValue);
    }).toList();

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: range > 0 ? (range + padding * 2) / 5 : null,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: isDark
                  ? AppColors.darkBorder.withOpacity(0.1)
                  : AppColors.borderLight.withOpacity(0.1),
              strokeWidth: 1,
            );
          },
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: (data.length / 4).ceil().toDouble(),
            getTitlesWidget: (value, meta) {
              final index = value.toInt();
              if (index >= 0 && index < data.length) {
                final date = data[index].date;
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _formatDate(date),
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                );
              }
              return const Text('');
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 50,
            getTitlesWidget: (value, meta) {
              return Text(
                '₦${_formatCompactCurrency(value)}',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                  fontSize: 10,
                ),
              );
            },
          ),
        ),
      ),
      borderData: FlBorderData(
        show: true,
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder.withOpacity(0.2)
              : AppColors.borderLight.withOpacity(0.2),
          width: 1,
        ),
      ),
      minX: 0,
      maxX: (data.length - 1).toDouble(),
      minY: minValue - padding,
      // Animate Y axis range smoothly
      maxY: minValue + (maxValue - minValue) * animationValue + padding,
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: lineColor,
          barWidth: 2.5,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            color: lineColor.withOpacity(0.1),
          ),
        ),
      ],
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (List<LineBarSpot> touchedSpots) {
            return touchedSpots.map((spot) {
              final index = spot.x.toInt();
              if (index >= 0 && index < data.length) {
                return LineTooltipItem(
                  '₦${_formatCompactCurrency(spot.y)}\n${_formatDate(data[index].date)}',
                  AppTypography.bodySmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }
              return null;
            }).toList();
          },
        ),
      ),
    );
  }

  String _formatCompactCurrency(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toStringAsFixed(0);
  }

  String _formatDate(DateTime date) {
    if (_selectedTimeframe == '1D' || _selectedTimeframe == '1W') {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (_selectedTimeframe == '1M') {
      return '${date.day}/${date.month}';
    }
    return '${date.month}/${date.year}';
  }
}

