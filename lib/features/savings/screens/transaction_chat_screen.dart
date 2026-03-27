import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/haptic_feedback.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/providers/savings_provider.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/chat_bubble.dart';
import '../services/transaction_chat_service.dart';
import '../models/savings_product.dart';
import 'package:intl/intl.dart';

/// Transaction Chat Screen - Hybrid Voice + Text
/// Allows users to transact via natural language conversation
class TransactionChatScreen extends StatefulWidget {
  const TransactionChatScreen({super.key});

  @override
  State<TransactionChatScreen> createState() => _TransactionChatScreenState();
}

class _TransactionChatScreenState extends State<TransactionChatScreen> {
  final _chatService = TransactionChatService();
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  
  List<ChatMessage> _messages = [];
  bool _isListening = false;
  bool _isProcessing = false;
  TransactionIntent? _pendingIntent;

  @override
  void initState() {
    super.initState();
    _initializeChat();
    _initializeSpeech();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _initializeChat() {
    _messages.add(ChatMessage(
      text: 'Hey Bee 🐝! I\'m Nahl, your savings assistant. How can I help you today?\n\nTry saying:\n• "Deposit ₦10,000 to FlexiSave"\n• "Send ₦5,000 to Bolu for rent"\n• "Withdraw ₦2,000 for mom\'s meds"',
      isUser: false,
      timestamp: DateTime.now(),
    ));
  }

  Future<void> _initializeSpeech() async {
    // Voice input will be implemented when speech_to_text package is added
    // For now, voice button is disabled
    debugPrint('Voice input feature coming soon');
  }

  Future<void> _sendMessage(String text) async {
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
      // Parse intent
      final intent = await _chatService.parseIntent(text);

      if (intent.action == TransactionAction.unknown || intent.amount == 0.0) {
        setState(() {
          _messages.add(ChatMessage(
            text: 'I didn\'t quite understand that. Could you try again? For example: "Deposit ₦10,000 to FlexiSave"',
            isUser: false,
            timestamp: DateTime.now(),
          ));
          _isProcessing = false;
        });
        _scrollToBottom();
        return;
      }

      // Generate insight
      final insight = await _chatService.generateInsight(intent);
      
      setState(() {
        _pendingIntent = intent;
        _messages.add(ChatMessage(
          text: insight,
          isUser: false,
          timestamp: DateTime.now(),
          showActions: true,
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

  Future<void> _confirmTransaction() async {
    if (_pendingIntent == null) return;

    setState(() => _isProcessing = true);

    try {
      final result = await _chatService.executeTransaction(_pendingIntent!);

      if (result.success) {
        // Refresh provider
        final provider = context.read<SavingsProvider>();
        await provider.loadProducts(forceRefresh: true);
        await provider.loadTransactions();

        setState(() {
          _messages.add(ChatMessage(
            text: '✅ Transaction completed! ${result.message}',
            isUser: false,
            timestamp: DateTime.now(),
          ));
          _pendingIntent = null;
          _isProcessing = false;
        });

        HapticFeedbackService.success();
      } else {
        setState(() {
          _messages.add(ChatMessage(
            text: '❌ Transaction failed: ${result.message}',
            isUser: false,
            timestamp: DateTime.now(),
          ));
          _isProcessing = false;
        });
      }
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
          text: '❌ Error: ${e.toString()}',
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isProcessing = false;
      });
    }

    _scrollToBottom();
  }

  void _cancelTransaction() {
    setState(() {
      _pendingIntent = null;
      _messages.add(ChatMessage(
        text: 'Transaction cancelled. How else can I help?',
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
    _scrollToBottom();
  }

  Future<void> _startListening() async {
    // Voice input will be implemented when speech_to_text package is added
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Voice input coming soon. Please type your message.')),
    );
  }

  void _stopListening() {
    setState(() => _isListening = false);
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
              'Nahl',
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
            // Chat Messages
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                itemCount: _messages.length + (_isProcessing ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return _buildTypingIndicator(isDark);
                  }
                  return _buildMessage(_messages[index], isDark);
                },
              ),
            ),
            // Input Area
            _buildInputArea(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildMessage(ChatMessage message, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ChatBubble(
        message: message.text,
        isUser: message.isUser,
        timestamp: message.timestamp,
      ),
    );
  }

  Widget _buildTypingIndicator(bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          OriginCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 8,
                  height: 8,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.brandPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Nahl is thinking...',
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceHigh,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.borderLight,
          ),
        ),
      ),
      child: Column(
        children: [
          // Action buttons if pending transaction
          if (_pendingIntent != null) ...[
            OriginCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: OriginButton(
                      text: 'Confirm',
                      onPressed: _isProcessing ? null : _confirmTransaction,
                      backgroundColor: AppColors.success,
                      textColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OriginButton(
                      text: 'Cancel',
                      onPressed: _isProcessing ? null : _cancelTransaction,
                      isOutlined: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          // Input field
          Row(
            children: [
              // Voice button
              GestureDetector(
                onTap: _isListening ? _stopListening : _startListening,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _isListening
                        ? AppColors.error
                        : AppColors.brandPrimary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isListening ? Icons.mic : Icons.mic_none,
                    color: _isListening ? Colors.white : AppColors.brandPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Text input
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    hintText: 'Type or speak your transaction...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(
                        color: isDark ? AppColors.darkBorder : AppColors.borderLight,
                      ),
                    ),
                    filled: true,
                    fillColor: isDark ? AppColors.darkSurface : AppColors.neutral100,
                  ),
                  onSubmitted: _sendMessage,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Send button
              GestureDetector(
                onTap: () => _sendMessage(_messageController.text),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.brandPrimary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.send,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool showActions;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.showActions = false,
  });
}

