import 'package:flutter/foundation.dart';
import '../../services/savings_wallet_service.dart';
import '../../models/savings_product.dart';
import '../flexisave/flexisave_service.dart';
import '../../../../core/services/ai_orchestration_service.dart';
import '../../../../core/di/service_locator.dart';
import '../../services/savings_investments_integration_service.dart';

/// SmartSave Service - Automated Micro-Savings
/// AI detects safe-to-save windows from spending patterns
class SmartSaveService {
  final SavingsWalletService _walletService;
  final FlexiSaveService _flexiSave;
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;

  SmartSaveService(this._walletService, this._flexiSave);

  /// Get or create SmartSave account
  Future<SmartSaveProduct> getOrCreateAccount() async {
    final products = await _walletService.getProductsByType(
      SavingsProductType.smartsave,
    );

    if (products.isNotEmpty) {
      return products.first as SmartSaveProduct;
    }

    final account = SmartSaveProduct(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '',
      balance: 0.0,
      createdAt: DateTime.now(),
    );

    await _walletService.createProduct(account);
    return account;
  }

  /// Detect safe-to-save window (AI-powered)
  Future<bool> detectSafeToSaveWindow({
    required double currentBalance,
    required List<Map<String, dynamic>> recentTransactions,
  }) async {
    try {
      // Analyze spending patterns
      final prompt = '''
Analyze if it's safe to auto-save based on:
- Current balance: ₦${currentBalance.toStringAsFixed(0)}
- Recent transactions: ${recentTransactions.length} transactions
- Transaction amounts: ${recentTransactions.map((t) => t['amount']).join(', ')}

Respond with "SAFE" if user has sufficient buffer (at least 20% of balance remaining after potential savings), "UNSAFE" otherwise.
''';

      final response = await _aiService.generateResponse(
        useCase: AIUseCase.conversational,
        systemPrompt: 'You are a financial AI analyzing spending patterns for safe auto-save windows.',
        userMessage: prompt,
        temperature: 0.3,
        maxTokens: 10,
      );

      return response.trim().toUpperCase().contains('SAFE');
    } catch (e) {
      debugPrint('Error detecting safe-to-save window: $e');
      // Conservative fallback: only save if balance > ₦10,000
      return currentBalance > 10000;
    }
  }

  /// Auto-save based on aggressiveness level
  Future<void> autoSave({
    required SmartSaveAggressiveness aggressiveness,
    required double flexiSaveBalance,
  }) async {
    final account = await getOrCreateAccount();
    
    // Calculate save amount based on aggressiveness
    double saveAmount;
    switch (aggressiveness) {
      case SmartSaveAggressiveness.low:
        saveAmount = flexiSaveBalance * 0.01; // 1%
        break;
      case SmartSaveAggressiveness.medium:
        saveAmount = flexiSaveBalance * 0.02; // 2%
        break;
      case SmartSaveAggressiveness.high:
        saveAmount = flexiSaveBalance * 0.05; // 5%
        break;
    }

    // Minimum save amount
    saveAmount = saveAmount.clamp(100.0, 5000.0);

    // Transfer from FlexiSave to SmartSave
    final flexiAccount = await _flexiSave.getOrCreateAccount();
    if (flexiAccount.balance >= saveAmount) {
      await _walletService.transferBetweenProducts(
        flexiAccount.id,
        account.id,
        saveAmount,
      );

      // Trigger savings→investments integration
      try {
        final integrationService = SavingsInvestmentsIntegrationService();
        await integrationService.onSmartSaveTriggered(saveAmount);
      } catch (e) {
        // Integration failure shouldn't block save
        debugPrint('Savings→Investments integration failed: $e');
      }
    }
  }

  /// Get weekly savings summary
  Future<Map<String, dynamic>> getWeeklySummary() async {
    final account = await getOrCreateAccount();
    final transactions = await _walletService.getProductTransactions(account.id, limit: 7);
    
    final weeklyTotal = transactions
        .where((t) => t['type'] == 'deposit')
        .fold<double>(0.0, (sum, t) => sum + (t['amount'] as num).toDouble());

    return {
      'totalSaved': weeklyTotal,
      'transactionCount': transactions.length,
      'averageSave': weeklyTotal / 7,
    };
  }
}

enum SmartSaveAggressiveness {
  low,
  medium,
  high,
}

