import 'package:flutter/foundation.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/interfaces/savings_repository.dart';

/// QuickSplit AI Service
/// Auto-detects shared expenses and suggests splitting
class QuickSplitService {
  final ISavingsRepository _repository = ServiceLocator().savingsRepository;
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;

  /// Detect potential split expenses from transaction
  Future<List<SplitSuggestion>> detectSplitOpportunities(
    List<Map<String, dynamic>> recentTransactions,
  ) async {
    try {
      // Analyze transactions for patterns indicating shared expenses
      final prompt = '''
Analyze these recent transactions for potential shared expenses:

${recentTransactions.take(10).map((t) {
  final amount = (t['amount'] as num?)?.toDouble() ?? 0.0;
  final merchant = t['merchant'] as String? ?? 'Unknown';
  final category = t['category'] as String? ?? 'Unknown';
  return '- ₦${amount.toStringAsFixed(0)} at $merchant ($category)';
}).join('\n')}

Identify transactions that might be shared expenses (e.g., restaurant bills, group activities, shared services).
For each, suggest:
1. Transaction amount
2. Suggested split (equal or custom)
3. Potential participants
4. Confidence level

Respond in format:
SPLIT: [amount]: [merchant]: [suggested split]: [participants]: [confidence]
''';

      final response = await _aiService.generateResponse(
        useCase: AIUseCase.fastAnalysis,
        systemPrompt: 'You are a financial AI detecting shared expense opportunities.',
        userMessage: prompt,
        temperature: 0.4,
        maxTokens: 300,
      );

      return _parseSplitSuggestions(response, recentTransactions);
    } catch (e) {
      debugPrint('Error detecting split opportunities: $e');
      return [];
    }
  }

  List<SplitSuggestion> _parseSplitSuggestions(
    String response,
    List<Map<String, dynamic>> transactions,
  ) {
    final suggestions = <SplitSuggestion>[];

    final lines = response.split('\n');
    for (final line in lines) {
      if (line.contains('SPLIT:')) {
        try {
          final parts = line.split(':');
          if (parts.length >= 5) {
            final amount = double.tryParse(
              parts[1].trim().replaceAll('₦', '').replaceAll(',', ''),
            ) ?? 0.0;
            final merchant = parts[2].trim();
            final splitType = parts[3].trim();
            final participants = parts[4].trim().split(',').map((p) => p.trim()).toList();
            final confidence = double.tryParse(parts[5].trim()) ?? 0.5;

            if (amount > 0 && confidence > 0.6) {
              suggestions.add(SplitSuggestion(
                transactionId: _findTransactionId(transactions, amount, merchant),
                amount: amount,
                merchant: merchant,
                splitType: splitType,
                suggestedParticipants: participants,
                confidence: confidence,
              ));
            }
          }
        } catch (e) {
          debugPrint('Error parsing split suggestion: $e');
        }
      }
    }

    return suggestions;
  }

  String? _findTransactionId(
    List<Map<String, dynamic>> transactions,
    double amount,
    String merchant,
  ) {
    for (final t in transactions) {
      final tAmount = (t['amount'] as num?)?.toDouble() ?? 0.0;
      final tMerchant = t['merchant'] as String? ?? '';
      if ((tAmount - amount).abs() < 1.0 && 
          tMerchant.toLowerCase().contains(merchant.toLowerCase())) {
        return t['id'] as String?;
      }
    }
    return null;
  }

  /// Create split request
  Future<SplitRequest> createSplitRequest({
    required String transactionId,
    required double totalAmount,
    required List<String> participants,
    required SplitType splitType,
    Map<String, double>? customAmounts,
  }) async {
    final splitRequest = SplitRequest(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      transactionId: transactionId,
      totalAmount: totalAmount,
      participants: participants,
      splitType: splitType,
      customAmounts: customAmounts,
      createdAt: DateTime.now(),
      status: SplitStatus.pending,
    );

    // Store in repository (would need to add split requests collection)
    // For now, return the request
    return splitRequest;
  }
}

enum SplitType {
  equal,
  custom,
  percentage,
}

enum SplitStatus {
  pending,
  partial,
  completed,
  cancelled,
}

class SplitSuggestion {
  final String? transactionId;
  final double amount;
  final String merchant;
  final String splitType;
  final List<String> suggestedParticipants;
  final double confidence;

  SplitSuggestion({
    this.transactionId,
    required this.amount,
    required this.merchant,
    required this.splitType,
    required this.suggestedParticipants,
    required this.confidence,
  });
}

class SplitRequest {
  final String id;
  final String transactionId;
  final double totalAmount;
  final List<String> participants;
  final SplitType splitType;
  final Map<String, double>? customAmounts;
  final DateTime createdAt;
  SplitStatus status;

  SplitRequest({
    required this.id,
    required this.transactionId,
    required this.totalAmount,
    required this.participants,
    required this.splitType,
    this.customAmounts,
    required this.createdAt,
    required this.status,
  });

  double get amountPerPerson {
    switch (splitType) {
      case SplitType.equal:
        return totalAmount / participants.length;
      case SplitType.custom:
        if (customAmounts != null) {
          return customAmounts!.values.reduce((a, b) => a + b) / participants.length;
        }
        return totalAmount / participants.length;
      case SplitType.percentage:
        return totalAmount / participants.length;
    }
  }
}

