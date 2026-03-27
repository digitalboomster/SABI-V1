import 'package:flutter/foundation.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/interfaces/savings_repository.dart';
import '../models/savings_product.dart';

/// Transaction Chat Service
/// Handles natural language transaction processing
class TransactionChatService {
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;
  final ISavingsRepository _repository = ServiceLocator().savingsRepository;

  /// Parse transaction intent from natural language
  Future<TransactionIntent> parseIntent(String message) async {
    try {
      final prompt = '''
Parse this transaction request: "$message"

Extract:
1. Action: "deposit", "withdraw", "transfer", or "send"
2. Amount: numeric value
3. Product/Recipient: product name or recipient name
4. Intent/Purpose: why this transaction (optional)
5. Emotional context: stress, celebration, boredom, routine (optional)

Respond in format:
ACTION: deposit
AMOUNT: 10000
PRODUCT: FlexiSave
INTENT: for rent
EMOTION: routine
''';

      final response = await _aiService.generateResponse(
        useCase: AIUseCase.fastAnalysis,
        systemPrompt: 'You are a financial AI parsing transaction requests from natural language.',
        userMessage: prompt,
        temperature: 0.3,
        maxTokens: 150,
      );

      return _parseResponse(response, message);
    } catch (e) {
      debugPrint('Error parsing transaction intent: $e');
      return TransactionIntent(
        action: TransactionAction.unknown,
        rawMessage: message,
      );
    }
  }

  /// Execute transaction from intent
  Future<TransactionResult> executeTransaction(TransactionIntent intent) async {
    try {
      // Get products to find target
      final products = await _repository.getAllProducts();
      
      // Find target product
      SavingsProduct? targetProduct;
      if (intent.productName != null) {
        targetProduct = products.firstWhere(
          (p) => p.getSummary().productName.toLowerCase()
              .contains(intent.productName!.toLowerCase()),
          orElse: () => products.firstWhere(
            (p) => p.type == SavingsProductType.flexisave,
          ),
        );
      } else {
        // Default to FlexiSave
        targetProduct = products.firstWhere(
          (p) => p.type == SavingsProductType.flexisave,
          orElse: () => products.first,
        );
      }

      if (targetProduct == null) {
        throw Exception('No suitable product found');
      }

      // Execute based on action
      switch (intent.action) {
        case TransactionAction.deposit:
          await _repository.depositToProduct(
            targetProduct.id,
            intent.amount,
            intent: intent.purpose,
            emotionalTag: intent.emotionalTag,
          );
          break;
        case TransactionAction.withdraw:
          await _repository.withdrawFromProduct(
            targetProduct.id,
            intent.amount,
            intent: intent.purpose,
          );
          break;
        case TransactionAction.transfer:
          // For transfers, need source and destination
          // Default implementation - can be enhanced
          throw Exception('Transfer requires source and destination');
        case TransactionAction.send:
          // Similar to withdraw but with recipient
          await _repository.withdrawFromProduct(
            targetProduct.id,
            intent.amount,
            intent: intent.purpose ?? 'Send to ${intent.recipient}',
          );
          break;
        default:
          throw Exception('Unknown action: ${intent.action}');
      }

      return TransactionResult(
        success: true,
        message: 'Transaction completed successfully',
        productId: targetProduct.id,
        amount: intent.amount,
      );
    } catch (e) {
      debugPrint('Error executing transaction: $e');
      return TransactionResult(
        success: false,
        message: e.toString(),
      );
    }
  }

  /// Generate contextual insight before transaction
  Future<String> generateInsight(TransactionIntent intent) async {
    try {
      final products = await _repository.getAllProducts();
      final targetProduct = products.firstWhere(
        (p) => p.getSummary().productName.toLowerCase()
            .contains(intent.productName?.toLowerCase() ?? 'flexisave'),
        orElse: () => products.firstWhere(
          (p) => p.type == SavingsProductType.flexisave,
        ),
      );

      String insight = '';
      
      if (intent.action == TransactionAction.deposit) {
        final newBalance = targetProduct.balance + intent.amount;
        
        // Check if it's a goal product
        if (targetProduct is GoalPotProduct) {
          final progress = newBalance / targetProduct.targetAmount;
          final daysRemaining = targetProduct.targetDate.difference(DateTime.now()).inDays;
          
          insight = 'Depositing ₦${intent.amount.toStringAsFixed(0)} will bring your ${targetProduct.goalName} goal to ${(progress * 100).toStringAsFixed(0)}% complete. ';
          
          if (daysRemaining > 0) {
            final dailyNeeded = (targetProduct.targetAmount - newBalance) / daysRemaining;
            insight += 'You need to save ₦${dailyNeeded.toStringAsFixed(0)}/day to reach your target.';
          } else {
            insight += 'You\'ve reached your target! 🎉';
          }
        } else {
          insight = 'Your ${targetProduct.getSummary().productName} balance will be ₦${newBalance.toStringAsFixed(0)} after this deposit.';
        }
      } else if (intent.action == TransactionAction.withdraw) {
        final newBalance = targetProduct.balance - intent.amount;
        
        if (newBalance < 0) {
          insight = '⚠️ This withdrawal will exceed your available balance.';
        } else {
          insight = 'After this withdrawal, your ${targetProduct.getSummary().productName} balance will be ₦${newBalance.toStringAsFixed(0)}.';
        }
      }

      return insight;
    } catch (e) {
      debugPrint('Error generating insight: $e');
      return 'Ready to process your transaction.';
    }
  }

  TransactionIntent _parseResponse(String response, String rawMessage) {
    final lines = response.split('\n');
    TransactionAction action = TransactionAction.unknown;
    double amount = 0.0;
    String? productName;
    String? purpose;
    String? recipient;
    String? emotionalTag;

    for (final line in lines) {
      final lower = line.toLowerCase();
      if (lower.contains('action:')) {
        final actionStr = line.split(':').last.trim().toLowerCase();
        if (actionStr.contains('deposit')) action = TransactionAction.deposit;
        else if (actionStr.contains('withdraw')) action = TransactionAction.withdraw;
        else if (actionStr.contains('transfer')) action = TransactionAction.transfer;
        else if (actionStr.contains('send')) action = TransactionAction.send;
      } else if (lower.contains('amount:')) {
        final amountStr = line.split(':').last.trim().replaceAll(RegExp(r'[^\d.]'), '');
        amount = double.tryParse(amountStr) ?? 0.0;
      } else if (lower.contains('product:')) {
        productName = line.split(':').last.trim();
      } else if (lower.contains('intent:') || lower.contains('purpose:')) {
        purpose = line.split(':').last.trim();
      } else if (lower.contains('recipient:') || lower.contains('to:')) {
        recipient = line.split(':').last.trim();
      } else if (lower.contains('emotion:')) {
        emotionalTag = line.split(':').last.trim().toLowerCase();
      }
    }

    // Fallback: try to extract amount from raw message
    if (amount == 0.0) {
      final amountMatch = RegExp(r'₦?\s*([\d,]+)').firstMatch(rawMessage);
      if (amountMatch != null) {
        amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
      }
    }

    return TransactionIntent(
      action: action,
      amount: amount,
      productName: productName,
      purpose: purpose,
      recipient: recipient,
      emotionalTag: emotionalTag,
      rawMessage: rawMessage,
    );
  }
}

enum TransactionAction {
  deposit,
  withdraw,
  transfer,
  send,
  unknown,
}

class TransactionIntent {
  final TransactionAction action;
  final double amount;
  final String? productName;
  final String? purpose;
  final String? recipient;
  final String? emotionalTag;
  final String rawMessage;

  TransactionIntent({
    required this.action,
    this.amount = 0.0,
    this.productName,
    this.purpose,
    this.recipient,
    this.emotionalTag,
    required this.rawMessage,
  });
}

class TransactionResult {
  final bool success;
  final String message;
  final String? productId;
  final double? amount;

  TransactionResult({
    required this.success,
    required this.message,
    this.productId,
    this.amount,
  });
}

