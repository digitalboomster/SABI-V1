import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart';
import '../models/intervention.dart';
import '../../risk_profiling/models/risk_question.dart';
import '../../portfolio/models/portfolio_holding.dart';
import '../../debt/models/debt_item.dart';
import 'ai_intervention_service.dart';

/// Service for detecting and generating behavioral interventions
/// Now uses AI for personalized messages when available
class InterventionService {
  static final InterventionService _instance = InterventionService._internal();
  factory InterventionService() => _instance;
  InterventionService._internal();

  final _uuid = const Uuid();
  final _aiService = AIInterventionService();
  
  // Track user behavior for panic detection
  final Map<String, DateTime> _lastLoginTimes = {};
  final Map<String, int> _loginCounts = {}; // Login count in last 7 days
  final Map<String, double> _portfolioPeaks = {}; // Track portfolio peaks

  /// Detect panic sell attempt
  /// Returns intervention if panic detected, null otherwise
  Future<Intervention?> detectPanicSell({
    required String userId,
    required RiskProfile riskProfile,
    required PortfolioSummary portfolio,
    required double attemptedSellAmount,
    required String symbol,
  }) async {
    final portfolioValue = portfolio.totalValue;
    final sellPercentage = (attemptedSellAmount / portfolioValue) * 100;

    // Calculate drawdown
    final peak = _portfolioPeaks[userId] ?? portfolioValue;
    final drawdown = peak > 0 ? ((peak - portfolioValue) / peak) * 100 : 0.0;
    
    // Update peak if current value is higher
    if (portfolioValue > peak) {
      _portfolioPeaks[userId] = portfolioValue;
    }

    // Panic indicators:
    // 1. Sell order > 20% of portfolio
    // 2. Portfolio drawdown > 10% in last 7 days
    // 3. Frequent logins during volatility (tracked separately)
    
    final isLargeSell = sellPercentage > 20;
    final isHighDrawdown = drawdown > 10;
    final loginCount = _loginCounts[userId] ?? 0;
    final isFrequentLogins = loginCount > 10; // More than 10 logins in 7 days

    if (isLargeSell && (isHighDrawdown || isFrequentLogins)) {
      // Generate intervention
      return await generatePanicSellIntervention(
        riskProfile: riskProfile,
        portfolioValue: portfolioValue,
        attemptedSellAmount: attemptedSellAmount,
        drawdownPercentage: drawdown,
      );
    }

    return null;
  }

  /// Track user login for panic detection
  void trackLogin(String userId) {
    final now = DateTime.now();
    final lastLogin = _lastLoginTimes[userId];
    
    // Reset count if more than 7 days since last login
    if (lastLogin == null || now.difference(lastLogin).inDays > 7) {
      _loginCounts[userId] = 1;
    } else {
      _loginCounts[userId] = (_loginCounts[userId] ?? 0) + 1;
    }
    
    _lastLoginTimes[userId] = now;
  }

  /// Check if cooling-off period is required for large sell
  bool requiresCoolingOffPeriod({
    required double sellAmount,
    required double portfolioValue,
    required double drawdownPercentage,
  }) {
    final sellPercentage = (sellAmount / portfolioValue) * 100;
    
    // Require cooling-off if:
    // - Sell > 20% of portfolio AND
    // - Drawdown > 10% in last 7 days
    return sellPercentage > 20 && drawdownPercentage > 10;
  }

  /// Get cooling-off period duration (24-48 hours)
  Duration getCoolingOffDuration({
    required double sellAmount,
    required double portfolioValue,
    required double drawdownPercentage,
  }) {
    final sellPercentage = (sellAmount / portfolioValue) * 100;
    
    // More severe = longer cooling-off
    if (sellPercentage > 50 || drawdownPercentage > 20) {
      return const Duration(hours: 48);
    }
    return const Duration(hours: 24);
  }

  /// Generate intervention for panic sell attempt (AI-powered)
  Future<Intervention> generatePanicSellIntervention({
    required RiskProfile riskProfile,
    required double portfolioValue,
    required double attemptedSellAmount,
    required double drawdownPercentage,
  }) async {
    // Use AI service for personalized messages
    return await _aiService.generatePanicSellIntervention(
      riskProfile: riskProfile,
      portfolioValue: portfolioValue,
      attemptedSellAmount: attemptedSellAmount,
      drawdownPercentage: drawdownPercentage,
    );
  }

  /// Generate intervention for portfolio drawdown (AI-powered)
  Future<Intervention> generateDrawdownIntervention({
    required RiskProfile riskProfile,
    required double drawdownPercentage,
    required int daysSincePeak,
  }) async {
    if (drawdownPercentage < 10) return _noInterventionNeeded();
    
    // Use AI service for personalized messages
    return await _aiService.generateDrawdownIntervention(
      riskProfile: riskProfile,
      drawdownPercentage: drawdownPercentage,
      daysSincePeak: daysSincePeak,
    );
  }

  /// Get historical recovery data for visualization
  Map<String, dynamic> getHistoricalRecoveryData(double drawdownPercentage) {
    // Simulated historical recovery data
    // In production, this would come from actual market data
    final recoveryMonths = _estimateRecoveryTime(drawdownPercentage);
    
    return {
      'drawdown': drawdownPercentage,
      'estimatedRecoveryMonths': recoveryMonths,
      'historicalRecoveries': [
        {'date': '2020-03', 'drawdown': 34.0, 'recoveryMonths': 6},
        {'date': '2018-12', 'drawdown': 19.8, 'recoveryMonths': 4},
        {'date': '2015-08', 'drawdown': 11.2, 'recoveryMonths': 3},
      ],
      'message': 'Historical data shows markets typically recover within $recoveryMonths months after similar drawdowns.',
    };
  }

  /// Demo intervention for demo scenarios (AI-powered)
  Future<Intervention> generateDemoIntervention({RiskProfile? riskProfile}) async {
    // Use AI service for personalized demo message
    return await _aiService.generateDemoIntervention(riskProfile: riskProfile);
  }

  int _estimateRecoveryTime(double drawdownPercentage) {
    if (drawdownPercentage > 30) return 18;
    if (drawdownPercentage > 20) return 12;
    if (drawdownPercentage > 10) return 6;
    return 3;
  }

  /// Detect emotional debt triggers
  /// Identifies stress cycles that lead to borrowing
  Future<Intervention?> detectDebtTrigger({
    required String userId,
    required List<DebtItem> debts,
    required List<Map<String, dynamic>> recentTransactions,
    double? monthlyIncome,
  }) async {
    // Analyze patterns
    final totalDebt = debts.fold<double>(0.0, (sum, d) => sum + d.currentBalance);
    final debtToIncomeRatio = monthlyIncome != null && monthlyIncome > 0
        ? (totalDebt / monthlyIncome) * 100
        : 0.0;
    
    // Check for stress spending patterns
    final stressIndicators = _detectStressIndicators(recentTransactions);
    
    // Check for borrowing patterns
    final borrowingPattern = _detectBorrowingPattern(debts, recentTransactions);
    
    // Trigger conditions:
    // 1. High debt-to-income ratio (>40%)
    // 2. Recent stress spending detected
    // 3. New debt added recently
    // 4. Multiple debts with high interest
    
    final isHighDebtBurden = debtToIncomeRatio > 40;
    final hasStressSpending = stressIndicators['hasStressSpending'] == true;
    final hasRecentBorrowing = borrowingPattern['hasRecentBorrowing'] == true;
    final hasHighInterestDebts = debts.any((d) => d.interestRate > 20);
    
    if ((isHighDebtBurden || hasStressSpending) && hasRecentBorrowing) {
      return await generateDebtTriggerIntervention(
        debts: debts,
        debtToIncomeRatio: debtToIncomeRatio,
        stressIndicators: stressIndicators,
        borrowingPattern: borrowingPattern,
      );
    }
    
    // Early warning for high interest debts
    if (hasHighInterestDebts && totalDebt > 500000) {
      return await generateDebtOptimizationIntervention(
        debts: debts,
        totalDebt: totalDebt,
      );
    }
    
    return null;
  }

  Map<String, dynamic> _detectStressIndicators(
    List<Map<String, dynamic>> transactions,
  ) {
    if (transactions.isEmpty) return {'hasStressSpending': false};
    
    final now = DateTime.now();
    final last7Days = transactions.where((t) {
      final timestamp = t['timestamp'];
      DateTime? date;
      if (timestamp != null) {
        if (timestamp is String) {
          date = DateTime.tryParse(timestamp);
        } else {
          date = timestamp.toDate();
        }
      }
      if (date == null) return false;
      return now.difference(date).inDays <= 7;
    }).toList();
    
    // Stress indicators:
    // - Multiple late-night transactions (after 10 PM)
    // - Rapid spending increase (>50% vs baseline)
    // - Multiple small transactions in short time
    // - Spending on categories like "entertainment", "food delivery" spiking
    
    int lateNightCount = 0;
    double totalSpent = 0.0;
    int transactionCount = 0;
    
    for (final t in last7Days) {
      final timestamp = t['timestamp'];
      DateTime? date;
      if (timestamp != null) {
        if (timestamp is String) {
          date = DateTime.tryParse(timestamp);
        } else {
          date = timestamp.toDate();
        }
      }
      if (date != null && date.hour >= 22) {
        lateNightCount++;
      }
      final amount = (t['amount'] as num?)?.toDouble() ?? 0.0;
      if (amount > 0) {
        totalSpent += amount;
        transactionCount++;
      }
    }
    
    final hasStressSpending = lateNightCount >= 3 || 
        (transactionCount > 10 && totalSpent > 50000);
    
    return {
      'hasStressSpending': hasStressSpending,
      'lateNightCount': lateNightCount,
      'transactionCount': transactionCount,
      'totalSpent': totalSpent,
    };
  }

  Map<String, dynamic> _detectBorrowingPattern(
    List<DebtItem> debts,
    List<Map<String, dynamic>> transactions,
  ) {
    if (debts.isEmpty) return {'hasRecentBorrowing': false};
    
    // Check for debts created in last 30 days
    final now = DateTime.now();
    final recentDebts = debts.where((d) {
      return now.difference(d.createdAt).inDays <= 30;
    }).toList();
    
    final hasRecentBorrowing = recentDebts.isNotEmpty;
    final newDebtAmount = recentDebts.fold<double>(
      0.0,
      (sum, d) => sum + d.principal,
    );
    
    return {
      'hasRecentBorrowing': hasRecentBorrowing,
      'recentDebtCount': recentDebts.length,
      'newDebtAmount': newDebtAmount,
    };
  }

  Future<Intervention> generateDebtTriggerIntervention({
    required List<DebtItem> debts,
    required double debtToIncomeRatio,
    required Map<String, dynamic> stressIndicators,
    required Map<String, dynamic> borrowingPattern,
  }) async {
    return await _aiService.generateDebtTriggerIntervention(
      debts: debts,
      debtToIncomeRatio: debtToIncomeRatio,
      stressIndicators: stressIndicators,
      borrowingPattern: borrowingPattern,
    );
  }

  Future<Intervention> generateDebtOptimizationIntervention({
    required List<DebtItem> debts,
    required double totalDebt,
  }) async {
    return await _aiService.generateDebtOptimizationIntervention(
      debts: debts,
      totalDebt: totalDebt,
    );
  }

  Intervention _noInterventionNeeded() {
    return Intervention(
      id: _uuid.v4(),
      trigger: InterventionTrigger.portfolioDrawdown,
      type: InterventionType.proactiveMessage,
      title: '',
      message: '',
      recommendation: '',
      createdAt: DateTime.now(),
    );
  }
}

