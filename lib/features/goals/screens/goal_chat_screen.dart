import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/chat_bubble.dart';
import '../../../widgets/chat_input.dart';
import '../../../core/services/ai_orchestration_service.dart' show AIOrchestrationService, AIUseCase;
import '../../../core/di/service_locator.dart';
import '../models/goal.dart';
import '../repositories/goals_repository.dart';
import '../services/goal_portfolio_linker.dart';
import '../../portfolio/models/portfolio_holding.dart' show PortfolioSummary;
import '../../../core/providers/portfolio_provider.dart';

/// Goal Chat Screen - NAHL chat for goal questions
class GoalChatScreen extends StatefulWidget {
  final Goal? specificGoal; // If provided, focus on this goal

  const GoalChatScreen({super.key, this.specificGoal});

  @override
  State<GoalChatScreen> createState() => _GoalChatScreenState();
}

class _GoalChatScreenState extends State<GoalChatScreen> {
  final _aiService = ServiceLocator().aiOrchestrationService;
  final _goalsRepository = ServiceLocator().goalsRepository;
  final _goalLinker = ServiceLocator().goalPortfolioLinker;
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
    if (widget.specificGoal != null) {
      _messages.add(ChatMessage(
        text: 'Hey! I\'m NAHL, your goal assistant. I can help you with "${widget.specificGoal!.title}":\n\n• Explain your progress\n• Suggest adjustments\n• Answer questions about this goal',
        isUser: false,
        timestamp: DateTime.now(),
      ));
    } else {
      _messages.add(ChatMessage(
        text: 'Hey! I\'m NAHL, your goal assistant. I can help you:\n\n• Understand your goal progress\n• Suggest funding adjustments\n• Explain trade-offs between goals\n• Answer goal-related questions',
        isUser: false,
        timestamp: DateTime.now(),
      ));
    }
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
      // Get goal context
      final goals = await _goalsRepository.getGoals();
      final portfolio = ServiceLocator().portfolioProvider.currentPortfolio;
      final goalsWithProgress = await _goalLinker.getGoalsWithPortfolioProgress(portfolio: portfolio);

      // Build context for AI
      String context = 'Goal Context:\n';
      if (widget.specificGoal != null) {
        final goalProgress = goalsWithProgress.firstWhere(
          (g) => g.goal.id == widget.specificGoal!.id,
          orElse: () => GoalWithPortfolioProgress(
            goal: widget.specificGoal!,
            portfolioValue: 0.0,
            portfolioAllocation: 0.0,
            linkedHoldings: [],
          ),
        );
        context += '''
- Goal: ${widget.specificGoal!.title}
- Target: ₦${widget.specificGoal!.targetAmount.toStringAsFixed(0)}
- Current: ₦${widget.specificGoal!.currentAmount.toStringAsFixed(0)}
- Progress: ${(widget.specificGoal!.progress * 100).toStringAsFixed(0)}%
- Days Remaining: ${widget.specificGoal!.daysRemaining}
- Portfolio Contribution: ₦${goalProgress.portfolioValue.toStringAsFixed(0)}
''';
      } else {
        context += '- Total Goals: ${goals.length}\n';
        context += '- Active Goals: ${goals.where((g) => !g.isCompleted).length}\n';
      }

      context += '\nUser Question: $text';

      final response = await _aiService.generateResponse(
        useCase: AIUseCase.conversational,
        systemPrompt: 'You are NAHL, a helpful goal assistant. Answer questions about goals, progress, and financial planning in a friendly, empathetic way.',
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
              widget.specificGoal != null ? 'NAHL - ${widget.specificGoal!.title}' : 'NAHL - Goals',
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
              hintText: 'Ask about your goals...',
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
