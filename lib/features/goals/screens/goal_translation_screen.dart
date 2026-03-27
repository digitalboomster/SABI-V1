import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/chat_bubble.dart';
import '../../../widgets/chat_input.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';
import '../models/goal.dart';
import '../repositories/goals_repository.dart';
import 'create_goal_screen.dart';

/// Goal Translation Screen - Conversational goal creation using AI
class GoalTranslationScreen extends StatefulWidget {
  const GoalTranslationScreen({super.key});

  @override
  State<GoalTranslationScreen> createState() => _GoalTranslationScreenState();
}

class _GoalTranslationScreenState extends State<GoalTranslationScreen> {
  final _aiService = ServiceLocator().aiOrchestrationService;
  final _goalsRepository = ServiceLocator().goalsRepository;
  final _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isProcessing = false;
  Goal? _translatedGoal;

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
      text: 'Hey! I\'m NAHL, your goal assistant. Tell me about a goal you want to achieve, and I\'ll help you turn it into a concrete financial plan.\n\nFor example:\n• "I want to buy a house in 3 years"\n• "Save for my child\'s education"\n• "Build an emergency fund"',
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
      // Use AI to translate life intention to goal
      final prompt = '''
User's goal intention: $text

Extract the following information:
1. Goal title (short, clear)
2. Estimated cost/target amount (in Naira)
3. Timeline (number of months/years)
4. Goal type (retirement, property, education, emergency, vacation, business, other)
5. Monthly contribution needed

Return in JSON format:
{
  "title": "...",
  "targetAmount": 0.0,
  "timelineMonths": 0,
  "type": "...",
  "monthlyContribution": 0.0,
  "description": "..."
}
''';

      final response = await _aiService.generateResponse(
        prompt: prompt,
        systemPrompt: 'You are a financial goal planning assistant. Extract goal details from user intentions and return structured JSON.',
      );

      // Parse response (simplified - in production would use proper JSON parsing)
      final goal = _parseGoalFromResponse(response, text);
      
      if (goal != null) {
        setState(() {
          _translatedGoal = goal;
          _messages.add(ChatMessage(
            text: 'I\'ve translated your goal:\n\n• Title: ${goal.title}\n• Target: ₦${goal.targetAmount.toStringAsFixed(0)}\n• Timeline: ${goal.daysRemaining ~/ 30} months\n• Monthly: ₦${goal.monthlyContributionNeeded.toStringAsFixed(0)}\n\nWould you like to create this goal?',
            isUser: false,
            timestamp: DateTime.now(),
          ));
          _isProcessing = false;
        });
      } else {
        setState(() {
          _messages.add(ChatMessage(
            text: 'I had trouble understanding that. Could you describe your goal in more detail?',
            isUser: false,
            timestamp: DateTime.now(),
          ));
          _isProcessing = false;
        });
      }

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

  Goal? _parseGoalFromResponse(String response, String originalText) {
    // Simplified parsing - in production would use proper JSON parsing
    try {
      // Extract key information from response
      final targetMatch = RegExp(r'[₦]?([\d,]+)').firstMatch(originalText);
      final targetAmount = targetMatch != null
          ? double.tryParse(targetMatch.group(1)!.replaceAll(',', '')) ?? 1000000.0
          : 1000000.0;

      final timelineMatch = RegExp(r'(\d+)\s*(year|month)').firstMatch(originalText.toLowerCase());
      final timelineMonths = timelineMatch != null
          ? (int.tryParse(timelineMatch.group(1)!) ?? 12) * (timelineMatch.group(2) == 'year' ? 12 : 1)
          : 12;

      // Determine goal type from text
      GoalType type = GoalType.other;
      final lowerText = originalText.toLowerCase();
      if (lowerText.contains('house') || lowerText.contains('property') || lowerText.contains('home')) {
        type = GoalType.property;
      } else if (lowerText.contains('education') || lowerText.contains('school') || lowerText.contains('tuition')) {
        type = GoalType.education;
      } else if (lowerText.contains('retirement')) {
        type = GoalType.retirement;
      } else if (lowerText.contains('emergency')) {
        type = GoalType.emergency;
      } else if (lowerText.contains('vacation') || lowerText.contains('travel')) {
        type = GoalType.vacation;
      } else if (lowerText.contains('business')) {
        type = GoalType.business;
      }

      final targetDate = DateTime.now().add(Duration(days: timelineMonths * 30));
      final monthlyContribution = targetAmount / timelineMonths;

      return Goal(
        id: '',
        title: _extractTitle(originalText),
        description: originalText,
        type: type,
        targetAmount: targetAmount,
        currentAmount: 0.0,
        targetDate: targetDate,
        createdAt: DateTime.now(),
        isCompleted: false,
      );
    } catch (e) {
      return null;
    }
  }

  String _extractTitle(String text) {
    // Simple title extraction
    if (text.length < 50) return text;
    return text.substring(0, 47) + '...';
  }

  Future<void> _createGoal() async {
    if (_translatedGoal == null) return;

    try {
      await _goalsRepository.createGoal(_translatedGoal!);
      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Goal created successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create goal: $e')),
        );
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
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            const Text('🐝', style: TextStyle(fontSize: 24)),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'NAHL - Goal Translation',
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
                itemCount: _messages.length + (_isProcessing ? 1 : 0) + (_translatedGoal != null ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length && _translatedGoal != null) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: OriginCard(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        child: Column(
                          children: [
                            OriginButton(
                              text: 'Create This Goal',
                              onPressed: _createGoal,
                              isFullWidth: true,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            OriginButton(
                              text: 'Edit Before Creating',
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => CreateGoalScreen(presetType: _translatedGoal!.type),
                                  ),
                                ).then((result) {
                                  if (result == true) {
                                    Navigator.of(context).pop(true);
                                  }
                                });
                              },
                              isOutlined: true,
                              isFullWidth: true,
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  if (index == _messages.length + (_translatedGoal != null ? 1 : 0)) {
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
              hintText: 'Describe your goal...',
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
