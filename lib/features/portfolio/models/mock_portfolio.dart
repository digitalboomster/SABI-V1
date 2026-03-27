import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/portfolio_allocation.dart';

/// Mock Portfolio Model
/// Represents a simulated portfolio for testing and learning
class MockPortfolio {
  final String id;
  final String userId;
  final String name;
  final double riskTolerance; // 0-100
  final String investmentGoal;
  final double initialInvestment;
  final List<PortfolioAllocation> allocations;
  final double projectedReturn1Y;
  final double projectedReturn5Y;
  final double projectedReturn10Y;
  final double dividendYield;
  final DateTime createdAt;
  final DateTime? lastModified;
  final Map<String, dynamic>? performanceData;

  MockPortfolio({
    required this.id,
    required this.userId,
    required this.name,
    required this.riskTolerance,
    required this.investmentGoal,
    required this.initialInvestment,
    required this.allocations,
    required this.projectedReturn1Y,
    required this.projectedReturn5Y,
    required this.projectedReturn10Y,
    required this.dividendYield,
    required this.createdAt,
    this.lastModified,
    this.performanceData,
  });

  /// Calculate simulated 1Y performance
  double get simulated1YPerformance {
    return initialInvestment * (projectedReturn1Y / 100);
  }

  /// Calculate simulated 1Y performance percentage
  double get simulated1YPerformancePercent {
    return projectedReturn1Y;
  }

  /// Create from Firestore
  factory MockPortfolio.fromFirestore(Map<String, dynamic> data, String id) {
    return MockPortfolio(
      id: id,
      userId: data['userId'] as String,
      name: data['name'] as String,
      riskTolerance: (data['riskTolerance'] as num).toDouble(),
      investmentGoal: data['investmentGoal'] as String,
      initialInvestment: (data['initialInvestment'] as num).toDouble(),
      allocations: (data['allocations'] as List)
          .map((a) => PortfolioAllocation.fromMap(a as Map<String, dynamic>))
          .toList(),
      projectedReturn1Y: (data['projectedReturn1Y'] as num).toDouble(),
      projectedReturn5Y: (data['projectedReturn5Y'] as num).toDouble(),
      projectedReturn10Y: (data['projectedReturn10Y'] as num).toDouble(),
      dividendYield: (data['dividendYield'] as num).toDouble(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      lastModified: data['lastModified'] != null
          ? (data['lastModified'] as Timestamp).toDate()
          : null,
      performanceData: data['performanceData'] as Map<String, dynamic>?,
    );
  }

  /// Convert to Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'name': name,
      'riskTolerance': riskTolerance,
      'investmentGoal': investmentGoal,
      'initialInvestment': initialInvestment,
      'allocations': allocations.map((a) => a.toMap()).toList(),
      'projectedReturn1Y': projectedReturn1Y,
      'projectedReturn5Y': projectedReturn5Y,
      'projectedReturn10Y': projectedReturn10Y,
      'dividendYield': dividendYield,
      'createdAt': Timestamp.fromDate(createdAt),
      if (lastModified != null) 'lastModified': Timestamp.fromDate(lastModified!),
      if (performanceData != null) 'performanceData': performanceData,
    };
  }

  /// Get risk level string
  String get riskLevel {
    if (riskTolerance < 30) return 'Low';
    if (riskTolerance < 70) return 'Medium';
    return 'High';
  }

  /// Calculate all-time performance (simplified)
  double calculateAllTimePerformance() {
    // For mock portfolios, use projected 1Y as all-time
    return projectedReturn1Y;
  }
}

