import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/chat_bubble.dart';
import '../../../widgets/chat_input.dart';
import '../../../core/services/ai_orchestration_service.dart' show AIOrchestrationService, AIUseCase;
import '../../../core/di/service_locator.dart';
import '../services/budget_storage_service.dart';
import '../services/safe_to_spend_service.dart';

/// Budget Chat Screen - NAHL chat for budget questions
class BudgetChatScreen extends StatefulWidget {
  const BudgetChatScreen({super.key});

  @override
  State<BudgetChatScreen> createState() => _BudgetChatScreenState();
}

class _BudgetChatScreenState extends State<BudgetChatScreen> {
  final _aiService = ServiceLocator().aiOrchestrationService;
  final _budgetStorage = BudgetStorageService();
  final _safeToSpendService = SafeToSpendService();
  final _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _initializeChat() {
    _messages.add(ChatMessage(
      text: 'Hey! I\'m NAHL, your budget assistant. I can help you:\n\n• Check if you can afford something\n• Explain your spending patterns\n• Suggest envelope adjustments\n• Answer budget questions',
      isUser: false,
      timestamp: DateTime.now(),
    ));
  }

  Future<void> _handleUserMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _isProcessing = true;
    });

    _scrollToBottom();

    try {
      // Get budget context
      final envelopes = await _budgetStorage.getEnvelopes();
      final obligations = await _budgetStorage.getObligations();
      final safeToSpend = await _safeToSpendService.calculateSafeToSpend();

      // Build context for AI
      final context = '''
Current Budget Context:
- Envelopes: ${envelopes.length} active
- Obligations: ${obligations.length} upcoming
- Safe to Spend: ₦${safeToSpend.safeToSpend.toStringAsFixed(0)}
- Available Cash: ₦${safeToSpend.availableCash.toStringAsFixed(0)}

User Question: $text
''';

      final response = await _aiService.generateResponse(
        useCase: AIUseCase.conversational,
        systemPrompt: 'You are NAHL, a helpful budget assistant. Answer questions about budgeting, spending, and financial planning in a friendly, empathetic way.',
        userMessage: context,
      );

      setState(() {
        _messages.add(ChatMessage(
          text: response,
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isProcessing = false;
      });

      _scrollToBottom();
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
          text: 'Sorry, I encountered an error. Please try again.',
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isProcessing = false;
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            const Text('🐝', style: TextStyle(fontSize: 24)),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'NAHL - Budget',
              style: AppTypography.titleLarge.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                itemCount: _messages.length + (_isProcessing ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return ChatBubble(
                      message: 'Thinking...',
                      isUser: false,
                      isTyping: true,
                    );
                  }
                  final message = _messages[index];
                  return ChatBubble(
                    message: message.text,
                    isUser: message.isUser,
                    timestamp: message.timestamp,
                  );
                },
              ),
            ),
            ChatInput(
              onSend: _handleUserMessage,
              hintText: 'Ask about your budget...',
              enabled: !_isProcessing,
              isLoading: _isProcessing,
            ),
          ],
        ),
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}
