import 'package:flutter/foundation.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';
import '../services/savings_wallet_service.dart';
import '../models/savings_product.dart';

/// AI Savings Plan Recommendation Engine
/// Creates personalized savings plans based on cash flow analysis
class AISavingsRecommendationService {
  final SavingsWalletService _walletService;
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;

  AISavingsRecommendationService(this._walletService);

  /// Generate personalized savings recommendations
  Future<List<SavingsRecommendation>> generateRecommendations({
    required double monthlyIncome,
    required double monthlyExpenses,
    required List<Map<String, dynamic>> transactionHistory,
  }) async {
    try {
      final availableFunds = monthlyIncome - monthlyExpenses;
      final savingsRate = availableFunds / monthlyIncome;

      // Build prompt for AI
      final prompt = '''
Analyze user's financial situation and recommend optimal savings product allocation:

Monthly Income: ₦${monthlyIncome.toStringAsFixed(0)}
Monthly Expenses: ₦${monthlyExpenses.toStringAsFixed(0)}
Available Funds: ₦${availableFunds.toStringAsFixed(0)}
Savings Rate: ${(savingsRate * 100).toStringAsFixed(1)}%

Available Products:
1. FlexiSave (Instant access, 3% APY)
2. Goal Pots (Goal-based, no yield)
3. Vaults (Locked, 5-12% APY based on duration)
4. SmartSave (Automated micro-savings)
5. SavvyDollar (USD savings, FX hedge)
6. GoldNest (Gold savings, inflation hedge)

Recommend optimal allocation across products. Consider:
- Liquidity needs
- Goal timelines
- Risk tolerance
- Inflation protection

Respond in format:
PRODUCT: AMOUNT: RATIONALE
''';

      final response = await _aiService.generateResponse(
        useCase: AIUseCase.fastAnalysis,
        systemPrompt: 'You are a financial AI advisor recommending optimal savings product allocation for Nigerian users.',
        userMessage: prompt,
        temperature: 0.5,
        maxTokens: 300,
      );

      return _parseRecommendations(response, availableFunds);
    } catch (e) {
      debugPrint('Error generating recommendations: $e');
      return _generateFallbackRecommendations(monthlyIncome, monthlyExpenses);
    }
  }

  List<SavingsRecommendation> _parseRecommendations(String response, double totalAvailable) {
    final recommendations = <SavingsRecommendation>[];
    final lines = response.split('\n');

    for (final line in lines) {
      if (line.contains(':')) {
        final parts = line.split(':');
        if (parts.length >= 2) {
          final productName = parts[0].trim();
          final amountPart = parts[1].trim().split(' ').first;
          final rationale = parts.length > 2 ? parts[2].trim() : '';

          try {
            final amount = double.tryParse(amountPart.replaceAll('₦', '').replaceAll(',', '')) ?? 0.0;
            if (amount > 0) {
              recommendations.add(SavingsRecommendation(
                productType: _mapProductName(productName),
                suggestedAmount: amount,
                rationale: rationale.isNotEmpty ? rationale : 'AI-recommended allocation',
                confidence: 0.85,
              ));
            }
          } catch (e) {
            debugPrint('Error parsing recommendation: $e');
          }
        }
      }
    }

    return recommendations;
  }

  SavingsProductType _mapProductName(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('flexi')) return SavingsProductType.flexisave;
    if (lower.contains('goal')) return SavingsProductType.goalPot;
    if (lower.contains('vault')) return SavingsProductType.vault;
    if (lower.contains('smart')) return SavingsProductType.smartsave;
    if (lower.contains('dollar') || lower.contains('usd')) return SavingsProductType.savvydollar;
    if (lower.contains('gold')) return SavingsProductType.goldnest;
    return SavingsProductType.flexisave;
  }

  List<SavingsRecommendation> _generateFallbackRecommendations(
    double monthlyIncome,
    double monthlyExpenses,
  ) {
    final available = monthlyIncome - monthlyExpenses;
    
    return [
      SavingsRecommendation(
        productType: SavingsProductType.flexisave,
        suggestedAmount: available * 0.3,
        rationale: 'Instant access for emergencies',
        confidence: 0.7,
      ),
      SavingsRecommendation(
        productType: SavingsProductType.goalPot,
        suggestedAmount: available * 0.4,
        rationale: 'Goal-based savings for specific targets',
        confidence: 0.7,
      ),
      SavingsRecommendation(
        productType: SavingsProductType.vault,
        suggestedAmount: available * 0.3,
        rationale: 'Higher yield for long-term savings',
        confidence: 0.7,
      ),
    ];
  }
}

class SavingsRecommendation {
  final SavingsProductType productType;
  final double suggestedAmount;
  final String rationale;
  final double confidence; // 0.0 to 1.0

  SavingsRecommendation({
    required this.productType,
    required this.suggestedAmount,
    required this.rationale,
    required this.confidence,
  });
}

