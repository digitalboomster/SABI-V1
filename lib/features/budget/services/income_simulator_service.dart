import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Income Simulator Service
/// Forecasts future income using historical patterns, invoices, and seasonal trends
class IncomeSimulatorService {
  /// Project future income for the next N months
  Future<IncomeProjection> projectIncome({
    required int months,
    List<double>? historicalIncome, // Optional historical data
  }) async {
    try {
      // Try to load historical income from storage
      final prefs = await SharedPreferences.getInstance();
      final historicalJson = prefs.getString('historical_income');
      final historical = historicalJson != null
          ? (jsonDecode(historicalJson) as List).map((e) => (e as num).toDouble()).toList()
          : historicalIncome ?? [];

      // If no historical data, use a simple projection
      if (historical.isEmpty) {
        return _simpleProjection(months);
      }

      // Calculate average and trend
      final avgIncome = historical.fold<double>(0.0, (sum, e) => sum + e) / historical.length;
      final trend = _calculateTrend(historical);

      // Project future months
      final projections = <MonthlyProjection>[];
      for (int i = 0; i < months; i++) {
        final projectedIncome = avgIncome + (trend * (i + 1));
        final date = DateTime.now().add(Duration(days: 30 * (i + 1)));
        
        projections.add(MonthlyProjection(
          month: date,
          projectedIncome: projectedIncome.clamp(0.0, double.infinity),
          confidence: historical.length > 6 ? 0.8 : 0.6,
        ));
      }

      // Detect gaps (months with very low income)
      final gaps = <DateTime>[];
      for (final proj in projections) {
        if (proj.projectedIncome < avgIncome * 0.5) {
          gaps.add(proj.month);
        }
      }

      return IncomeProjection(
        projections: projections,
        averageIncome: avgIncome,
        trend: trend,
        gaps: gaps,
        runway: _calculateRunway(projections),
      );
    } catch (e) {
      debugPrint('⚠️ Failed to project income: $e');
      return _simpleProjection(months);
    }
  }

  /// Simple projection when no historical data
  IncomeProjection _simpleProjection(int months) {
    final projections = <MonthlyProjection>[];
    final baseIncome = 300000.0; // Mock base income

    for (int i = 0; i < months; i++) {
      final date = DateTime.now().add(Duration(days: 30 * (i + 1)));
      projections.add(MonthlyProjection(
        month: date,
        projectedIncome: baseIncome,
        confidence: 0.5,
      ));
    }

    return IncomeProjection(
      projections: projections,
      averageIncome: baseIncome,
      trend: 0.0,
      gaps: [],
      runway: months,
    );
  }

  /// Calculate income trend
  double _calculateTrend(List<double> historical) {
    if (historical.length < 2) return 0.0;
    
    final recent = historical.take(3).fold<double>(0.0, (sum, e) => sum + e) / 3;
    final older = historical.skip(historical.length - 3).fold<double>(0.0, (sum, e) => sum + e) / 3;
    
    return (recent - older) / 3; // Monthly trend
  }

  /// Calculate cashflow runway (months until income drops below expenses)
  int _calculateRunway(List<MonthlyProjection> projections) {
    final expenses = 150000.0; // Mock - would come from budget
    int runway = 0;

    for (final proj in projections) {
      if (proj.projectedIncome >= expenses) {
        runway++;
      } else {
        break;
      }
    }

    return runway;
  }

  /// Save historical income data
  Future<void> saveHistoricalIncome(List<double> income) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('historical_income', jsonEncode(income));
  }
}

/// Income Projection
class IncomeProjection {
  final List<MonthlyProjection> projections;
  final double averageIncome;
  final double trend; // Monthly trend
  final List<DateTime> gaps; // Months with income gaps
  final int runway; // Months until income < expenses

  IncomeProjection({
    required this.projections,
    required this.averageIncome,
    required this.trend,
    required this.gaps,
    required this.runway,
  });
}

/// Monthly Projection
class MonthlyProjection {
  final DateTime month;
  final double projectedIncome;
  final double confidence; // 0.0 to 1.0

  MonthlyProjection({
    required this.month,
    required this.projectedIncome,
    required this.confidence,
  });
}
