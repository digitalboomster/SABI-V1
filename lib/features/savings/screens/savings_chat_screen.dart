import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/chat_bubble.dart';
import '../../../widgets/chat_input.dart';
import '../../../core/services/ai_orchestration_service.dart' show AIOrchestrationService, AIUseCase;
import '../../../core/di/service_locator.dart';
import '../services/savings_wallet_service.dart';
import '../services/savings_health_score_service.dart';

/// Savings Chat Screen - NAHL chat for savings questions
class SavingsChatScreen extends StatefulWidget {
  const SavingsChatScreen({super.key});

  @override
  State<SavingsChatScreen> createState() => _SavingsChatScreenState();
}

class _SavingsChatScreenState extends State<SavingsChatScreen> {
  final _aiService = ServiceLocator().aiOrchestrationService;
  late final _savingsWallet = ServiceLocator().savingsWalletService;
  late final _healthScoreService = SavingsHealthScoreService(_savingsWallet);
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
      text: 'Hey! I\'m NAHL, your savings coach. I can help you:\n\n• Understand your savings progress\n• Explain why money was saved\n• Warn before risky withdrawals\n• Celebrate milestones\n• Answer savings questions',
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
      // Get savings context
      final products = await _savingsWallet.getAllProducts();
      final totalSavings = await _savingsWallet.getTotalSavings();
      final healthResult = await _healthScoreService.calculateHealthScore();

      // Build context for AI
      final context = '''
Savings Context:
- Total Savings Products: ${products.length}
- Total Savings: ₦${totalSavings.toStringAsFixed(0)}
- Health Score: ${healthResult.score.toStringAsFixed(0)}/100 (${healthResult.status})
- Liquidity Score: ${healthResult.liquidityScore.toStringAsFixed(0)}/100
- Resilience Score: ${healthResult.resilienceScore.toStringAsFixed(0)}/100

User Question: $text
''';

      final response = await _aiService.generateResponse(
        useCase: AIUseCase.conversational,
        systemPrompt: 'You are NAHL, a supportive savings coach. Explain savings patterns, provide encouragement, and answer questions in a friendly, empathetic way.',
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
              'NAHL - Savings Coach',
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
              hintText: 'Ask about your savings...',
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
