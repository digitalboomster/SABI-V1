import 'package:flutter/foundation.dart';
import '../models/portfolio_holding.dart' show PortfolioSummary, PortfolioHolding;
import '../models/portfolio_allocation.dart';
import '../models/rebalance_event.dart';
import '../services/trading_service.dart';
import '../services/rebalance_history_service.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';
import 'package:uuid/uuid.dart';

/// Auto-Rebalancing Service
/// Monitors portfolio drift and triggers rebalancing when thresholds are exceeded
class AutoRebalancingService {
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;
  final TradingService _tradingService = ServiceLocator().tradingService;
  final RebalanceHistoryService _historyService = RebalanceHistoryService();
  final _uuid = const Uuid();
  static const double _driftThreshold = 0.05; // 5% drift threshold

  /// Check if portfolio needs rebalancing
  Future<RebalancingCheckResult> checkRebalancing({
    required PortfolioSummary currentPortfolio,
    required PortfolioRecommendation targetPortfolio,
    required double totalValue,
  }) async {
    try {
      // Calculate current allocations
      final currentAllocations = _calculateCurrentAllocations(
        currentPortfolio.holdings,
        totalValue,
      );

      // Calculate drift from target allocations
      final drift = _calculateDrift(
        currentAllocations: currentAllocations,
        targetAllocations: targetPortfolio.allocations,
      );

      // Check if drift exceeds threshold
      final needsRebalancing = drift.maxDrift > _driftThreshold;
      final overallDrift = drift.overallDrift;

      if (!needsRebalancing) {
        return RebalancingCheckResult(
          needsRebalancing: false,
          overallDrift: overallDrift,
          maxDrift: drift.maxDrift,
          driftDetails: drift.driftDetails,
          recommendations: [],
          aiExplanation: null,
        );
      }

      // Generate rebalancing recommendations
      final recommendations = _generateRebalancingRecommendations(
        currentAllocations: currentAllocations,
        targetAllocations: targetPortfolio.allocations,
        totalValue: totalValue,
        drift: drift,
      );

      // Generate AI explanation
      final aiExplanation = await _generateAIExplanation(
        drift: drift,
        recommendations: recommendations,
        riskProfile: targetPortfolio.riskCategory,
      );

      return RebalancingCheckResult(
        needsRebalancing: true,
        overallDrift: overallDrift,
        maxDrift: drift.maxDrift,
        driftDetails: drift.driftDetails,
        recommendations: recommendations,
        aiExplanation: aiExplanation,
      );
    } catch (e) {
      debugPrint('⚠️ Rebalancing check failed: $e');
      rethrow;
    }
  }

  /// Calculate current allocations from holdings
  Map<String, double> _calculateCurrentAllocations(
    List<PortfolioHolding> holdings,
    double totalValue,
  ) {
    if (totalValue == 0) return {};

    final allocations = <String, double>{};
    for (final holding in holdings) {
      final assetType = holding.type;
      final currentAllocation = allocations[assetType] ?? 0.0;
      allocations[assetType] = currentAllocation + holding.allocation;
    }

    return allocations;
  }

  /// Calculate drift from target allocations
  PortfolioDrift _calculateDrift({
    required Map<String, double> currentAllocations,
    required List<PortfolioAllocation> targetAllocations,
  }) {
    final driftDetails = <DriftDetail>[];
    double maxDrift = 0.0;
    double totalDrift = 0.0;

    // Convert target allocations to map
    final targetMap = <String, double>{};
    for (final allocation in targetAllocations) {
      targetMap[allocation.assetClass] = allocation.percentage;
    }

    // Calculate drift for each asset class
    final allClasses = <String>{...currentAllocations.keys, ...targetMap.keys};
    
    for (final assetClass in allClasses) {
      final current = currentAllocations[assetClass] ?? 0.0;
      final target = targetMap[assetClass] ?? 0.0;
      final drift = current - target;
      final driftPercent = (drift / (target > 0 ? target : 1)) * 100;

      driftDetails.add(DriftDetail(
        assetClass: assetClass,
        currentAllocation: current,
        targetAllocation: target,
        drift: drift,
        driftPercent: driftPercent,
      ));

      final absDrift = drift.abs();
      if (absDrift > maxDrift) {
        maxDrift = absDrift;
      }
      totalDrift += absDrift;
    }

    final overallDrift = allClasses.isNotEmpty ? totalDrift / allClasses.length : 0.0;

    return PortfolioDrift(
      overallDrift: overallDrift,
      maxDrift: maxDrift,
      driftDetails: driftDetails,
    );
  }

  /// Generate rebalancing recommendations
  List<RebalancingAction> _generateRebalancingRecommendations({
    required Map<String, double> currentAllocations,
    required List<PortfolioAllocation> targetAllocations,
    required double totalValue,
    required PortfolioDrift drift,
  }) {
    final actions = <RebalancingAction>[];

    // Sort drift details by absolute drift (descending)
    final sortedDrift = drift.driftDetails.toList()
      ..sort((a, b) => b.drift.abs().compareTo(a.drift.abs()));

    for (final detail in sortedDrift) {
      if (detail.drift.abs() < 0.02) continue; // Skip if drift < 2%

      final targetValue = totalValue * (detail.targetAllocation / 100);
      final currentValue = totalValue * (detail.currentAllocation / 100);
      final adjustmentValue = targetValue - currentValue;

      actions.add(RebalancingAction(
        assetClass: detail.assetClass,
        action: adjustmentValue > 0 ? RebalancingActionType.buy : RebalancingActionType.sell,
        currentAllocation: detail.currentAllocation,
        targetAllocation: detail.targetAllocation,
        adjustmentAmount: adjustmentValue.abs(),
        adjustmentPercent: detail.drift.abs(),
        reason: _generateActionReason(detail),
      ));
    }

    // Prioritize actions (largest drift first, but group by type)
    actions.sort((a, b) {
      if (a.action != b.action) {
        // Sell first (reduce risk), then buy
        return a.action == RebalancingActionType.sell ? -1 : 1;
      }
      return b.adjustmentPercent.compareTo(a.adjustmentPercent);
    });

    return actions;
  }

  /// Generate AI explanation for rebalancing
  Future<String> _generateAIExplanation({
    required PortfolioDrift drift,
    required List<RebalancingAction> recommendations,
    required String riskProfile,
  }) async {
    try {
      final driftSummary = drift.driftDetails
          .where((d) => d.drift.abs() > 0.02)
          .map((d) => '${d.assetClass}: ${d.drift > 0 ? "+" : ""}${d.drift.toStringAsFixed(1)}% from target')
          .join(', ');

      final systemPrompt = '''You are an AI portfolio advisor for Savvy Bee Invest, a Nigerian investment platform.
Explain why portfolio rebalancing is needed in clear, empathetic language.
Focus on:
- Why drift occurred (market movements, growth)
- Why rebalancing matters (risk management, alignment with goals)
- What will happen (sell overperformers, buy underperformers)
- Nigerian market context if relevant
Be concise (2-3 sentences).''';

      final userPrompt = '''Portfolio Drift Analysis:
Risk Profile: $riskProfile
Drift Details: $driftSummary
Max Drift: ${(drift.maxDrift * 100).toStringAsFixed(1)}%

Recommendations:
${recommendations.take(3).map((r) => '- ${r.action.name.toUpperCase()} ${r.assetClass}: ${r.adjustmentPercent.toStringAsFixed(1)}%').join('\n')}

Explain why this rebalancing is needed and what it will achieve.''';

      return await _aiService.generateResponse(
        useCase: AIUseCase.conversational,
        systemPrompt: systemPrompt,
        userMessage: userPrompt,
        temperature: 0.6,
        maxTokens: 150,
      );
    } catch (e) {
      debugPrint('⚠️ AI explanation generation failed: $e');
      return 'Portfolio has drifted ${(drift.maxDrift * 100).toStringAsFixed(1)}% from target. '
          'Rebalancing will restore your portfolio to the optimal allocation.';
    }
  }

  String _generateActionReason(DriftDetail detail) {
    if (detail.drift > 0) {
      return '${detail.assetClass} allocation is ${detail.drift.toStringAsFixed(1)}% above target. '
          'Selling to restore target allocation.';
    } else {
      return '${detail.assetClass} allocation is ${detail.drift.abs().toStringAsFixed(1)}% below target. '
          'Buying to restore target allocation.';
    }
  }

  /// Execute rebalancing by calculating and executing required trades
  /// Returns the rebalance event with all changes
  Future<RebalanceExecutionResult> executeRebalance({
    required PortfolioSummary currentPortfolio,
    required PortfolioRecommendation targetPortfolio,
    required double totalValue,
    String? reason,
    bool isAutoRebalance = false,
  }) async {
    try {
      // Calculate current and target allocations
      final currentAllocations = _calculateCurrentAllocations(
        currentPortfolio.holdings,
        totalValue,
      );

      final drift = _calculateDrift(
        currentAllocations: currentAllocations,
        targetAllocations: targetPortfolio.allocations,
      );

      // Generate rebalancing recommendations
      final recommendations = _generateRebalancingRecommendations(
        currentAllocations: currentAllocations,
        targetAllocations: targetPortfolio.allocations,
        totalValue: totalValue,
        drift: drift,
      );

      if (recommendations.isEmpty) {
        return RebalanceExecutionResult(
          success: false,
          message: 'No rebalancing needed',
          event: null,
        );
      }

      // Map asset classes to holdings
      final assetClassToHoldings = _mapAssetClassToHoldings(currentPortfolio.holdings);

      // Execute trades
      final changes = <RebalanceChange>[];
      final beforeAllocations = Map<String, double>.from(currentAllocations);

      for (final action in recommendations) {
        final assetClass = action.assetClass;
        final holdings = assetClassToHoldings[assetClass] ?? [];

        if (action.action == RebalancingActionType.sell) {
          // Sell from overweight holdings
          if (holdings.isEmpty) continue;

          // Distribute sell across holdings proportionally
          for (final holding in holdings) {
            if (holding.shares <= 0) continue;

            // Calculate how much to sell from this holding
            final holdingValue = holding.totalValue;
            final holdingAllocation = (holdingValue / totalValue) * 100;
            final targetAllocation = targetPortfolio.allocations
                .firstWhere(
                  (a) => _matchesAssetClass(holding.type, a.assetClass),
                  orElse: () => PortfolioAllocation(
                    assetClass: assetClass,
                    percentage: 0,
                    description: '',
                    icon: '',
                  ),
                )
                .percentage;

            final excessAllocation = holdingAllocation - targetAllocation;
            if (excessAllocation <= 0) continue;

            // Calculate shares to sell
            final excessValue = (excessAllocation / 100) * totalValue;
            final sharesToSell = (excessValue / holding.currentPrice).ceil();

            if (sharesToSell <= 0 || sharesToSell > holding.shares) continue;

            // Execute sell
            final sellResult = await _tradingService.sellStock(
              holding.symbol,
              sharesToSell,
            );

            if (sellResult.success && sellResult.transaction != null) {
              changes.add(RebalanceChange(
                fromAsset: assetClass,
                toAsset: 'Cash',
                units: sharesToSell.toDouble(),
                symbol: holding.symbol,
                value: sellResult.transaction!.totalValue,
              ));
            }
          }
        } else if (action.action == RebalancingActionType.buy) {
          // Buy into underweight holdings
          if (holdings.isEmpty) continue;

          // Distribute buy across holdings proportionally
          final totalBuyValue = action.adjustmentAmount;
          final perHoldingValue = totalBuyValue / holdings.length;

          for (final holding in holdings) {
            if (perHoldingValue <= 0) continue;

            // Calculate shares to buy
            final sharesToBuy = (perHoldingValue / holding.currentPrice).floor();

            if (sharesToBuy <= 0) continue;

            // Execute buy
            final buyResult = await _tradingService.buyStock(
              holding.symbol,
              sharesToBuy,
            );

            if (buyResult.success && buyResult.transaction != null) {
              changes.add(RebalanceChange(
                fromAsset: 'Cash',
                toAsset: assetClass,
                units: sharesToBuy.toDouble(),
                symbol: holding.symbol,
                value: buyResult.transaction!.totalValue,
              ));
            }
          }
        }
      }

      // Get updated portfolio to calculate after allocations
      // Note: In a real implementation, we'd reload the portfolio here
      // For now, we'll estimate based on the trades executed
      final afterAllocations = _estimateAfterAllocations(
        beforeAllocations,
        changes,
        totalValue,
      );

      // Create rebalance event
      final event = RebalanceEvent(
        id: _uuid.v4(),
        timestamp: DateTime.now(),
        reason: reason ??
            'Portfolio rebalanced to restore target allocation (drift: ${(drift.maxDrift * 100).toStringAsFixed(1)}%)',
        changes: changes,
        beforeAllocations: beforeAllocations,
        afterAllocations: afterAllocations,
        totalValue: totalValue,
        wasAutoRebalance: isAutoRebalance,
      );

      // Save to history
      await _historyService.saveRebalanceEvent(event);

      return RebalanceExecutionResult(
        success: true,
        message: 'Portfolio rebalanced successfully',
        event: event,
      );
    } catch (e) {
      debugPrint('❌ Rebalance execution failed: $e');
      return RebalanceExecutionResult(
        success: false,
        message: 'Failed to execute rebalance: ${e.toString()}',
        event: null,
      );
    }
  }

  /// Map asset classes to holdings
  Map<String, List<PortfolioHolding>> _mapAssetClassToHoldings(
    List<PortfolioHolding> holdings,
  ) {
    final map = <String, List<PortfolioHolding>>{};

    for (final holding in holdings) {
      // Map holding type to asset class
      String assetClass;
      if (holding.type.toLowerCase().contains('stock') ||
          holding.type.toLowerCase().contains('equity') ||
          holding.type.toLowerCase().contains('etf')) {
        assetClass = 'Equities';
      } else if (holding.type.toLowerCase().contains('bond')) {
        assetClass = 'Bonds';
      } else if (holding.type.toLowerCase().contains('money')) {
        assetClass = 'Money Market';
      } else {
        assetClass = holding.type;
      }

      map.putIfAbsent(assetClass, () => []).add(holding);
    }

    return map;
  }

  /// Check if holding type matches asset class
  bool _matchesAssetClass(String holdingType, String assetClass) {
    final type = holdingType.toLowerCase();
    final cls = assetClass.toLowerCase();

    if (cls.contains('equit')) {
      return type.contains('stock') ||
          type.contains('equity') ||
          type.contains('etf');
    } else if (cls.contains('bond')) {
      return type.contains('bond');
    } else if (cls.contains('money')) {
      return type.contains('money');
    }

    return type == cls;
  }

  /// Estimate after allocations based on trades
  Map<String, double> _estimateAfterAllocations(
    Map<String, double> beforeAllocations,
    List<RebalanceChange> changes,
    double totalValue,
  ) {
    final after = Map<String, double>.from(beforeAllocations);

    for (final change in changes) {
      if (change.fromAsset != 'Cash') {
        // Selling from an asset class
        final current = after[change.fromAsset] ?? 0.0;
        after[change.fromAsset] = ((current / 100) * totalValue - change.value) /
            totalValue *
            100;
      }

      if (change.toAsset != 'Cash') {
        // Buying into an asset class
        final current = after[change.toAsset] ?? 0.0;
        after[change.toAsset] = ((current / 100) * totalValue + change.value) /
            totalValue *
            100;
      }
    }

    return after;
  }
}

/// Rebalance Execution Result
class RebalanceExecutionResult {
  final bool success;
  final String message;
  final RebalanceEvent? event;

  RebalanceExecutionResult({
    required this.success,
    required this.message,
    this.event,
  });
}

/// Rebalancing Check Result
class RebalancingCheckResult {
  final bool needsRebalancing;
  final double overallDrift;
  final double maxDrift;
  final List<DriftDetail> driftDetails;
  final List<RebalancingAction> recommendations;
  final String? aiExplanation;

  RebalancingCheckResult({
    required this.needsRebalancing,
    required this.overallDrift,
    required this.maxDrift,
    required this.driftDetails,
    required this.recommendations,
    this.aiExplanation,
  });
}

/// Portfolio Drift Information
class PortfolioDrift {
  final double overallDrift;
  final double maxDrift;
  final List<DriftDetail> driftDetails;

  PortfolioDrift({
    required this.overallDrift,
    required this.maxDrift,
    required this.driftDetails,
  });
}

/// Drift Detail for specific asset class
class DriftDetail {
  final String assetClass;
  final double currentAllocation; // Percentage
  final double targetAllocation; // Percentage
  final double drift; // Percentage difference
  final double driftPercent; // Drift as % of target

  DriftDetail({
    required this.assetClass,
    required this.currentAllocation,
    required this.targetAllocation,
    required this.drift,
    required this.driftPercent,
  });
}

/// Rebalancing Action
class RebalancingAction {
  final String assetClass;
  final RebalancingActionType action;
  final double currentAllocation;
  final double targetAllocation;
  final double adjustmentAmount; // Monetary value
  final double adjustmentPercent; // Percentage adjustment
  final String reason;

  RebalancingAction({
    required this.assetClass,
    required this.action,
    required this.currentAllocation,
    required this.targetAllocation,
    required this.adjustmentAmount,
    required this.adjustmentPercent,
    required this.reason,
  });
}

/// Rebalancing Action Type
enum RebalancingActionType {
  buy,
  sell,
}

