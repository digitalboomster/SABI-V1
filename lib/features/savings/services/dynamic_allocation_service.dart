import 'package:flutter/foundation.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/interfaces/savings_repository.dart';
import '../models/savings_product.dart';
import 'ai_savings_recommendation_service.dart';

/// Dynamic Goal Allocation Engine
/// Suggests optimal distribution of received income across goals and products
class DynamicAllocationService {
  final ISavingsRepository _repository = ServiceLocator().savingsRepository;
  final AISavingsRecommendationService _aiService = 
      ServiceLocator().aiSavingsRecommendationService;
  final AIOrchestrationService _aiOrchestration = 
      ServiceLocator().aiOrchestrationService;

  /// Generate allocation suggestions for received income
  Future<AllocationSuggestion> suggestAllocation({
    required double amount,
    required List<SavingsProduct> currentProducts,
    required List<Map<String, dynamic>> recentTransactions,
  }) async {
    try {
      // Get all goal pots
      final goalPots = currentProducts
          .where((p) => p.type == SavingsProductType.goalPot)
          .cast<GoalPotProduct>()
          .toList();

      // Build AI prompt
      final prompt = '''
You've just received ₦${amount.toStringAsFixed(0)}. 

Current Goals:
${goalPots.map((g) => '- ${g.goalName}: ₦${g.balance.toStringAsFixed(0)} / ₦${g.targetAmount.toStringAsFixed(0)} (${(g.progress * 100).toStringAsFixed(0)}% complete, ${g.targetDate.difference(DateTime.now()).inDays} days remaining)').join('\n')}

Available Products:
- FlexiSave (instant access, 3% APY)
- Vaults (locked, 5-12% APY)
- SmartSave (automated savings)

Suggest optimal allocation considering:
1. Goal deadlines and shortfalls
2. Emergency fund needs
3. Long-term savings
4. User's spending patterns

Respond in format:
GOAL: [goal name]: [amount]: [rationale]
PRODUCT: [product name]: [amount]: [rationale]
SPENDING: [amount]: [rationale]
''';

      final response = await _aiOrchestration.generateResponse(
        useCase: AIUseCase.fastAnalysis,
        systemPrompt: 'You are a financial AI suggesting optimal income allocation for Nigerian users.',
        userMessage: prompt,
        temperature: 0.5,
        maxTokens: 400,
      );

      return _parseAllocation(response, amount, goalPots);
    } catch (e) {
      debugPrint('Error generating allocation: $e');
      final goalPots = currentProducts
          .where((p) => p.type == SavingsProductType.goalPot)
          .cast<GoalPotProduct>()
          .toList();
      return _generateFallbackAllocation(amount, goalPots);
    }
  }

  AllocationSuggestion _parseAllocation(
    String response,
    double totalAmount,
    List<GoalPotProduct> goalPots,
  ) {
    final allocations = <AllocationItem>[];
    double allocated = 0.0;

    final lines = response.split('\n');
    for (final line in lines) {
      if (line.contains(':')) {
        final parts = line.split(':');
        if (parts.length >= 3) {
          final type = parts[0].trim().toUpperCase();
          final target = parts[1].trim();
          final amountPart = parts[2].trim().split(' ').first;
          final rationale = parts.length > 3 ? parts.sublist(3).join(':').trim() : '';

          try {
            final amount = double.tryParse(
              amountPart.replaceAll('₦', '').replaceAll(',', ''),
            ) ?? 0.0;

            if (amount > 0 && allocated + amount <= totalAmount) {
              allocations.add(AllocationItem(
                type: _parseAllocationType(type),
                target: target,
                amount: amount,
                rationale: rationale.isNotEmpty ? rationale : 'AI-recommended allocation',
              ));
              allocated += amount;
            }
          } catch (e) {
            debugPrint('Error parsing allocation line: $e');
          }
        }
      }
    }

    // Add remaining to spending if not fully allocated
    if (allocated < totalAmount) {
      allocations.add(AllocationItem(
        type: AllocationType.spending,
        target: 'Available Spending',
        amount: totalAmount - allocated,
        rationale: 'Remaining funds for expenses',
      ));
    }

    return AllocationSuggestion(
      items: allocations,
      totalAmount: totalAmount,
      confidence: 0.85,
    );
  }

  AllocationType _parseAllocationType(String type) {
    switch (type) {
      case 'GOAL':
        return AllocationType.goal;
      case 'PRODUCT':
        return AllocationType.product;
      case 'SPENDING':
        return AllocationType.spending;
      default:
        return AllocationType.product;
    }
  }

  AllocationSuggestion _generateFallbackAllocation(
    double amount,
    List<GoalPotProduct> goalPots,
  ) {
    final allocations = <AllocationItem>[];
    double remaining = amount;

    // Allocate to goals first (40%)
    final goalAllocation = amount * 0.4;
    if (goalPots.isNotEmpty) {
      final perGoal = goalAllocation / goalPots.length;
      for (final goal in goalPots) {
        final allocation = perGoal.clamp(0.0, remaining);
        if (allocation > 0) {
          allocations.add(AllocationItem(
            type: AllocationType.goal,
            target: goal.goalName,
            amount: allocation,
            rationale: 'Goal-based savings',
          ));
          remaining -= allocation;
        }
      }
    }

    // FlexiSave for emergencies (30%)
    final flexiAllocation = amount * 0.3;
    if (flexiAllocation > 0 && remaining >= flexiAllocation) {
      allocations.add(AllocationItem(
        type: AllocationType.product,
        target: 'FlexiSave',
        amount: flexiAllocation,
        rationale: 'Instant access for emergencies',
      ));
      remaining -= flexiAllocation;
    }

    // Remaining to spending
    if (remaining > 0) {
      allocations.add(AllocationItem(
        type: AllocationType.spending,
        target: 'Available Spending',
        amount: remaining,
        rationale: 'Funds for expenses',
      ));
    }

    return AllocationSuggestion(
      items: allocations,
      totalAmount: amount,
      confidence: 0.7,
    );
  }

  /// Apply allocation suggestion
  Future<void> applyAllocation(AllocationSuggestion suggestion) async {
    for (final item in suggestion.items) {
      try {
        switch (item.type) {
          case AllocationType.goal:
            // Find goal pot by name
            final products = await _repository.getAllProducts();
            final goal = products.firstWhere(
              (p) => p is GoalPotProduct && p.goalName == item.target,
            ) as GoalPotProduct?;
            
            if (goal != null) {
              await _repository.depositToProduct(
                goal.id,
                item.amount,
                intent: item.rationale,
              );
            }
            break;
          case AllocationType.product:
            // Find product by name
            final products = await _repository.getAllProducts();
            final product = products.firstWhere(
              (p) => p.getSummary().productName.toLowerCase()
                  .contains(item.target.toLowerCase()),
            );
            
            await _repository.depositToProduct(
              product.id,
              item.amount,
              intent: item.rationale,
            );
            break;
          case AllocationType.spending:
            // No action needed - this is for spending
            break;
        }
      } catch (e) {
        debugPrint('Error applying allocation item: $e');
      }
    }
  }
}

enum AllocationType {
  goal,
  product,
  spending,
}

class AllocationItem {
  final AllocationType type;
  final String target;
  final double amount;
  final String rationale;

  AllocationItem({
    required this.type,
    required this.target,
    required this.amount,
    required this.rationale,
  });
}

class AllocationSuggestion {
  final List<AllocationItem> items;
  final double totalAmount;
  final double confidence;

  AllocationSuggestion({
    required this.items,
    required this.totalAmount,
    required this.confidence,
  });

  double get totalAllocated {
    return items.fold(0.0, (sum, item) => sum + item.amount);
  }
}

