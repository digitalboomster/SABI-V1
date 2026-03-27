import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/chat_bubble.dart';
import '../../../widgets/chat_input.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/services/openai_service.dart';
import '../../../core/providers/portfolio_provider.dart';
import '../../../core/providers/savings_provider.dart';
import '../../../core/providers/dashboard_provider.dart';

class _ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  _ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

/// Aurora AI Chat Screen
/// General AI chat interface for Aurora AI Wealth Coach
class AuroraChatScreen extends StatefulWidget {
  const AuroraChatScreen({super.key});

  @override
  State<AuroraChatScreen> createState() => _AuroraChatScreenState();
}

class _AuroraChatScreenState extends State<AuroraChatScreen> {
  final ScrollController _scrollController = ScrollController();
  final AIOrchestrationService _aiService = AIOrchestrationService();
  
  List<_ChatMessage> _messages = [];
  bool _isLoading = false;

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
    _messages.add(_ChatMessage(
      text: 'Hi! I\'m Aurora, your AI Wealth Coach 🚀\n\nI\'m here to help you with:\n• Portfolio insights and analysis\n• Investment recommendations\n• Goal planning and strategy\n• Market trends and opportunities\n• Tax optimization tips\n\nWhat would you like to know?',
      isUser: false,
      timestamp: DateTime.now(),
    ));
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _isLoading) return;

    setState(() {
      _messages.add(_ChatMessage(
        text: text,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _isLoading = true;
    });
    _scrollToBottom();

    try {
      // Get context from providers
      final portfolioProvider = Provider.of<PortfolioProvider>(context, listen: false);
      final savingsProvider = Provider.of<SavingsProvider>(context, listen: false);
      final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);
      
      final portfolio = portfolioProvider.currentPortfolio;
      final healthScore = dashboardProvider.currentHealthScore;
      final savingsProducts = savingsProvider.currentProducts;
      final totalSavings = savingsProducts.fold<double>(0, (sum, product) => sum + product.balance);

      // Build context string
      String contextString = '';
      if (portfolio != null) {
        contextString += 'Portfolio Value: ₦${portfolio.totalValue.toStringAsFixed(2)}\n';
        contextString += 'Gain/Loss: ${portfolio.totalGainLossPercent.toStringAsFixed(2)}%\n';
        contextString += 'Holdings: ${portfolio.holdings.length}\n';
      }
      if (totalSavings > 0) {
        contextString += 'Total Savings: ₦${totalSavings.toStringAsFixed(2)}\n';
      }
      if (healthScore != null) {
        contextString += 'Portfolio Health: ${healthScore.overallScore}/100\n';
      }

      final systemPrompt = '''You are Aurora, an AI Wealth Coach for Savvy Bee Invest, a Nigerian investment platform. You help users with:
- Portfolio analysis and insights
- Investment recommendations
- Goal planning and strategy
- Market trends and opportunities
- Tax optimization
- Financial education

Be friendly, professional, and concise. Use Nigerian context when relevant. Provide actionable advice.

User's current financial context:
$contextString''';

      final conversationHistory = _messages
          .where((m) => !m.isUser || _messages.indexOf(m) < _messages.length - 1)
          .map((m) => ChatMessage(
                role: m.isUser ? 'user' : 'assistant',
                content: m.text,
              ))
          .toList();

      final response = await _aiService.generateResponse(
        useCase: AIUseCase.conversational,
        systemPrompt: systemPrompt,
        userMessage: text,
        conversationHistory: conversationHistory,
        temperature: 0.7,
        maxTokens: 500,
      );

      if (mounted) {
        setState(() {
          _messages.add(_ChatMessage(
            text: response,
            isUser: false,
            timestamp: DateTime.now(),
          ));
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(_ChatMessage(
            text: 'Sorry, I encountered an error. Please try again.',
            isUser: false,
            timestamp: DateTime.now(),
          ));
          _isLoading = false;
        });
        _scrollToBottom();
      }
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
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral50,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.brandPrimary, AppColors.brandMint],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Aurora AI',
              style: AppTypography.titleMedium.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: ChatBubble(
                    message: message.text,
                    isUser: message.isUser,
                    timestamp: message.timestamp,
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : AppColors.neutral100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ],
              ),
            ),
          ChatInput(
            onSend: _sendMessage,
            enabled: !_isLoading,
          ),
        ],
      ),
    );
  }
}
