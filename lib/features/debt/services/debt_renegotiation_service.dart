import 'package:flutter/foundation.dart';
import '../models/debt_item.dart';
import '../services/debt_storage_service.dart';
import '../services/debt_health_score.dart';

/// Debt Renegotiation Service
/// Analyzes debt health and identifies opportunities for better terms
class DebtRenegotiationService {
  final DebtStorageService _storage = DebtStorageService();

  /// Analyze renegotiation readiness
  Future<RenegotiationReadiness> analyzeReadiness({
    required List<DebtItem> debts,
    required double monthlyIncome,
    required int creditScore, // Mock or from credit service
  }) async {
    final totalDebt = debts.fold<double>(
      0.0,
      (sum, d) => sum + d.currentBalance,
    );
    final totalMonthlyPayments = debts.fold<double>(
      0.0,
      (sum, d) => sum + d.minimumPayment,
    );
    final debtToIncome = (totalMonthlyPayments / monthlyIncome) * 100;
    final averageInterestRate = debts.isEmpty
        ? 0.0
        : debts.fold<double>(0.0, (sum, d) => sum + d.interestRate) /
            debts.length;

    // Calculate readiness score (0-100)
    double readinessScore = 100.0;

    // Penalties
    if (debtToIncome > 40) readinessScore -= 30; // High DTI
    if (debtToIncome > 30) readinessScore -= 20;
    if (debtToIncome > 20) readinessScore -= 10;

    if (creditScore < 600) readinessScore -= 25;
    if (creditScore < 650) readinessScore -= 15;
    if (creditScore < 700) readinessScore -= 5;

    // Bonuses
    if (debtToIncome < 15) readinessScore += 10; // Low DTI is good
    if (creditScore >= 750) readinessScore += 15; // Excellent credit
    if (averageInterestRate > 15) readinessScore += 10; // High rates = good candidate

    readinessScore = readinessScore.clamp(0.0, 100.0);

    // Identify opportunities
    final opportunities = <RenegotiationOpportunity>[];

    // High interest rate debts
    for (final debt in debts) {
      if (debt.interestRate > 15 && debt.currentBalance > 50000) {
        opportunities.add(RenegotiationOpportunity(
          type: RenegotiationType.refinance,
          debtId: debt.id,
          debtName: debt.name,
          currentRate: debt.interestRate,
          potentialRate: debt.interestRate * 0.7, // Estimate 30% reduction
          potentialSavings: debt.currentBalance *
              (debt.interestRate - debt.interestRate * 0.7) /
              100 /
              12, // Monthly savings
          description:
              'Refinance ${debt.name} to potentially reduce interest from ${debt.interestRate.toStringAsFixed(1)}% to ${(debt.interestRate * 0.7).toStringAsFixed(1)}%',
        ));
      }
    }

    // Consolidation opportunity
    if (debts.length >= 3 && totalDebt > 200000) {
      final estimatedConsolidatedRate = averageInterestRate * 0.85; // 15% reduction
      final currentMonthlyInterest = debts.fold<double>(
        0.0,
        (sum, d) =>
            sum + (d.currentBalance * d.interestRate / 100 / 12),
      );
      final consolidatedMonthlyInterest =
          totalDebt * estimatedConsolidatedRate / 100 / 12;

      opportunities.add(RenegotiationOpportunity(
        type: RenegotiationType.consolidation,
        debtId: 'all',
        debtName: 'All Debts',
        currentRate: averageInterestRate,
        potentialRate: estimatedConsolidatedRate,
        potentialSavings: currentMonthlyInterest - consolidatedMonthlyInterest,
        description:
            'Consolidate ${debts.length} debts into one loan with lower average rate',
      ));
    }

    // Partner product recommendations
    final partnerProducts = <PartnerProduct>[];
    if (readinessScore >= 60) {
      partnerProducts.add(PartnerProduct(
        name: 'Cordros Personal Loan',
        type: 'Personal Loan',
        interestRate: 12.0,
        minAmount: 100000,
        maxAmount: 5000000,
        description: 'Low-interest personal loan for debt consolidation',
      ));
      partnerProducts.add(PartnerProduct(
        name: 'ARM Credit Facility',
        type: 'Credit Line',
        interestRate: 14.5,
        minAmount: 50000,
        maxAmount: 2000000,
        description: 'Flexible credit line for managing multiple debts',
      ));
    }

    return RenegotiationReadiness(
      score: readinessScore,
      status: _getStatus(readinessScore),
      debtToIncomeRatio: debtToIncome,
      creditScore: creditScore,
      opportunities: opportunities,
      partnerProducts: partnerProducts,
      recommendations: _generateRecommendations(
        readinessScore,
        debtToIncome,
        creditScore,
        opportunities,
      ),
    );
  }

  String _getStatus(double score) {
    if (score >= 80) return 'Excellent';
    if (score >= 60) return 'Good';
    if (score >= 40) return 'Fair';
    return 'Needs Improvement';
  }

  List<String> _generateRecommendations(
    double score,
    double dti,
    int creditScore,
    List<RenegotiationOpportunity> opportunities,
  ) {
    final recommendations = <String>[];

    if (score >= 70) {
      recommendations.add(
          'You\'re in a strong position to negotiate better terms. Consider reaching out to your lenders.');
    }

    if (dti > 30) {
      recommendations.add(
          'Your debt-to-income ratio is high. Focus on increasing income or reducing expenses before renegotiating.');
    }

    if (creditScore < 650) {
      recommendations.add(
          'Improving your credit score to 650+ will unlock better refinancing options.');
    }

    if (opportunities.isNotEmpty) {
      recommendations.add(
          'You have ${opportunities.length} potential renegotiation opportunities that could save you money.');
    }

    return recommendations;
  }

  /// Generate renegotiation summary document (plain text)
  Future<String> generateSummaryDocument(RenegotiationReadiness readiness) async {
    final buffer = StringBuffer();
    buffer.writeln('DEBT RENEGOTIATION READINESS SUMMARY');
    buffer.writeln('Generated: ${DateTime.now().toString().split('.')[0]}');
    buffer.writeln('');
    buffer.writeln('Readiness Score: ${readiness.score.toStringAsFixed(0)}/100');
    buffer.writeln('Status: ${readiness.status}');
    buffer.writeln('');
    buffer.writeln('Financial Metrics:');
    buffer.writeln('- Debt-to-Income Ratio: ${readiness.debtToIncomeRatio.toStringAsFixed(1)}%');
    buffer.writeln('- Credit Score: ${readiness.creditScore}');
    buffer.writeln('');
    buffer.writeln('Opportunities:');
    for (final opp in readiness.opportunities) {
      buffer.writeln('- ${opp.description}');
      buffer.writeln('  Potential Monthly Savings: ₦${opp.potentialSavings.toStringAsFixed(0)}');
    }
    buffer.writeln('');
    buffer.writeln('Recommendations:');
    for (final rec in readiness.recommendations) {
      buffer.writeln('- $rec');
    }
    buffer.writeln('');
    if (readiness.partnerProducts.isNotEmpty) {
      buffer.writeln('Available Products:');
      for (final product in readiness.partnerProducts) {
        buffer.writeln(
            '- ${product.name}: ${product.interestRate.toStringAsFixed(1)}% interest');
      }
    }
    return buffer.toString();
  }
}

/// Renegotiation Readiness Result
class RenegotiationReadiness {
  final double score;
  final String status;
  final double debtToIncomeRatio;
  final int creditScore;
  final List<RenegotiationOpportunity> opportunities;
  final List<PartnerProduct> partnerProducts;
  final List<String> recommendations;

  RenegotiationReadiness({
    required this.score,
    required this.status,
    required this.debtToIncomeRatio,
    required this.creditScore,
    required this.opportunities,
    required this.partnerProducts,
    required this.recommendations,
  });
}

/// Renegotiation Opportunity
class RenegotiationOpportunity {
  final RenegotiationType type;
  final String debtId;
  final String debtName;
  final double currentRate;
  final double potentialRate;
  final double potentialSavings;
  final String description;

  RenegotiationOpportunity({
    required this.type,
    required this.debtId,
    required this.debtName,
    required this.currentRate,
    required this.potentialRate,
    required this.potentialSavings,
    required this.description,
  });
}

enum RenegotiationType {
  refinance,
  consolidation,
  rateReduction,
}

/// Partner Product Recommendation
class PartnerProduct {
  final String name;
  final String type;
  final double interestRate;
  final double minAmount;
  final double maxAmount;
  final String description;

  PartnerProduct({
    required this.name,
    required this.type,
    required this.interestRate,
    required this.minAmount,
    required this.maxAmount,
    required this.description,
  });
}
