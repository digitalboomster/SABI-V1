import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../widgets/chat_bubble.dart';
import '../../../widgets/chat_input.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_card.dart';
import '../models/risk_question.dart';
import '../services/risk_profiling_service.dart';
import '../services/risk_profile_repository.dart';
import '../services/ai_risk_profiling_service.dart';
import '../../portfolio/screens/portfolio_builder_screen.dart';
import '../../onboarding/screens/budget_archetype_screen.dart';
import '../../navigation/main_navigation.dart';
import '../../../core/providers/portfolio_provider.dart';
import '../../../core/services/mock_data_service.dart';
import '../../../core/di/service_locator.dart';
import '../../portfolio/repositories/firestore_portfolio_repository.dart';

/// Conversational Risk Profiling Screen
/// Uses LLM-driven chat interface instead of traditional Q&A form
class RiskProfilingChatScreen extends StatefulWidget {
  final double? startingCapital; // Starting capital from wallet selection
  
  const RiskProfilingChatScreen({
    super.key,
    this.startingCapital,
  });

  @override
  State<RiskProfilingChatScreen> createState() => _RiskProfilingChatScreenState();
}

class _RiskProfilingChatScreenState extends State<RiskProfilingChatScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  final RiskProfilingService _service = RiskProfilingService();
  final RiskProfileRepository _repository = RiskProfileRepository();
  final AIRiskProfilingService _aiService = AIRiskProfilingService();
  
  bool _isLoading = false;
  bool _isCalculating = false;
  RiskProfile? _result;
  String? _currentQuestionId;
  List<Map<String, String>> _conversationHistory = [];

  @override
  void initState() {
    super.initState();
    _startConversation();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _startConversation() async {
    // Start with AI greeting - mention starting capital if available
    String greeting = "Hi! I'm Bee, your AI investment advisor. I'm here to help understand your investment preferences and risk tolerance through a friendly conversation.";
    
    if (widget.startingCapital != null) {
      final capitalFormatted = widget.startingCapital! >= 1000 
          ? '₦${(widget.startingCapital! / 1000).toStringAsFixed(0)}K'
          : '₦${widget.startingCapital!.toStringAsFixed(0)}';
      greeting += " I see you've chosen to start with $capitalFormatted in your practice fund. Let's tailor your risk profile to match your investment goals!";
    } else {
      greeting += " Let's start!";
    }
    
    setState(() {
      _messages.add(ChatMessage(
        text: greeting,
        isUser: false,
        timestamp: DateTime.now(),
      ));
      _isLoading = true;
    });

    // Generate first question using LLM (with starting capital context)
    await Future.delayed(const Duration(milliseconds: 800));
    
    final firstQuestion = await _generateNextQuestion();
    
    if (mounted && firstQuestion != null) {
      setState(() {
        _messages.add(ChatMessage(
          text: firstQuestion,
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isLoading = false;
      });
      _scrollToBottom();
    }
  }

  Future<String?> _generateNextQuestion() async {
    try {
      final response = await _aiService.generateNextQuestion(
        conversationHistory: _conversationHistory,
        startingCapital: widget.startingCapital,
      );

      if (response == null || response.toUpperCase().contains('COMPLETE')) {
        return null; // Signal completion
      }

      return response;
    } catch (e) {
      debugPrint('Error generating question: $e');
      // Fallback to static question
      if (_conversationHistory.isEmpty) {
        return 'How would you describe your investment experience?';
      } else if (_conversationHistory.length == 1) {
        return 'What\'s your primary investment goal?';
      } else if (_conversationHistory.length == 2) {
        return 'How comfortable are you with market volatility?';
      } else {
        return null; // Complete after 3 questions
      }
    }
  }

  Future<void> _handleUserMessage(String message) async {
    // Check if user is asking a question or going off-topic
    final isQuestion = message.trim().endsWith('?') || 
                       message.toLowerCase().contains('what') ||
                       message.toLowerCase().contains('how') ||
                       message.toLowerCase().contains('why') ||
                       message.toLowerCase().contains('when') ||
                       message.toLowerCase().contains('where');
    
    // Get the last AI question
    String? lastQuestion;
    for (int i = _messages.length - 1; i >= 0; i--) {
      if (!_messages[i].isUser) {
        lastQuestion = _messages[i].text;
        break;
      }
    }

    // Add user message
    setState(() {
      _messages.add(ChatMessage(
        text: message,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _isLoading = true;
    });
    _scrollToBottom();

    // If user asked a question, handle it flexibly and steer back
    if (isQuestion && lastQuestion != null && !lastQuestion.contains('?')) {
      // User is asking a question - respond helpfully then steer back
      final helpfulResponse = await _aiService.handleUserQuestion(
        userQuestion: message,
        conversationHistory: _conversationHistory,
        startingCapital: widget.startingCapital,
      );
      
      if (mounted && helpfulResponse != null) {
        setState(() {
          _messages.add(ChatMessage(
            text: helpfulResponse,
            isUser: false,
            timestamp: DateTime.now(),
          ));
        });
        _scrollToBottom();
        await Future.delayed(const Duration(milliseconds: 800));
      }
    } else if (lastQuestion != null) {
      // Normal answer to assessment question
      _conversationHistory.add({
        'question': lastQuestion,
        'answer': message,
      });
    }

    // Analyze sentiment and detect biases
    if (lastQuestion != null && !isQuestion) {
      final biases = await _aiService.detectBiasesFromAnswer(
        question: lastQuestion,
        answer: message,
      );

      if (biases.isNotEmpty) {
        // Store biases for later use
        _service.addDetectedBiases(biases);
      }
    }

    // Generate next question or complete
    await Future.delayed(const Duration(milliseconds: 1000));
    
    final nextQuestion = await _generateNextQuestion();

    if (mounted) {
      if (nextQuestion == null || _conversationHistory.length >= 7) {
        // Complete risk profiling
        await _calculateRiskProfile();
      } else {
        setState(() {
          _messages.add(ChatMessage(
            text: nextQuestion,
            isUser: false,
            timestamp: DateTime.now(),
          ));
          _isLoading = false;
        });
        _scrollToBottom();
      }
    }
  }

  Future<void> _calculateRiskProfile() async {
    setState(() {
      _isCalculating = true;
      _isLoading = false;
      _messages.add(ChatMessage(
        text: 'Thank you for sharing! Let me analyze your responses and create your personalized risk profile...',
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
    _scrollToBottom();

    try {
      final userId = Provider.of<AuthProvider>(context, listen: false).userId ?? '';
      
      // Calculate risk profile from conversation (with starting capital context)
      final profile = await _service.calculateRiskProfileFromConversation(
        conversationHistory: _conversationHistory,
        userId: userId,
        startingCapital: widget.startingCapital,
      );

      // Generate AI summary
      final summary = await _aiService.generateRiskProfileSummary(
        riskProfile: profile,
        conversationHistory: _conversationHistory,
      );

      // Save to Firestore
      _repository.saveRiskProfile(profile).catchError((e) {
        debugPrint('Failed to save risk profile: $e');
      });

      if (mounted) {
        setState(() {
          _result = profile;
          _isCalculating = false;
          _messages.add(ChatMessage(
            text: summary,
            isUser: false,
            timestamp: DateTime.now(),
          ));
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCalculating = false;
          _result = _service.calculateFallbackRiskProfile();
          _messages.add(ChatMessage(
            text: 'Based on our conversation, I\'ve created your risk profile. Let me show you the results!',
            isUser: false,
            timestamp: DateTime.now(),
          ));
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

  void _handleProceedToDashboard() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const MainNavigation()),
      (route) => false,
    );
  }

  void _handleViewPortfolio() async {
    if (_result == null) {
      debugPrint('❌ No risk profile result available');
      return;
    }

    // For demo: Auto-create portfolio and navigate to it
    try {
      final portfolioProvider = Provider.of<PortfolioProvider>(context, listen: false);
      final mockDataService = MockDataService();
      
      debugPrint('🚀 Starting portfolio creation...');
      
      // Show loading
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Creating your portfolio...'),
            duration: Duration(seconds: 3),
          ),
        );
      }
      
      // Create portfolio automatically for demo
      debugPrint('📊 Creating mock portfolio with risk profile: ${_result!.riskCategory}');
      final portfolio = await mockDataService.createMockPortfolio(
        riskProfile: _result!,
        initialInvestment: 2000000.0,
      );
      
      debugPrint('✅ Portfolio created: ₦${portfolio.totalValue.toStringAsFixed(2)}');
      
      // CRITICAL: Directly inject the portfolio into the provider
      // This bypasses any repository reading issues
      debugPrint('📥 Injecting portfolio directly into provider...');
      portfolioProvider.setPortfolioDirectly(portfolio);
      
      // Verify it was set in provider
      final loadedPortfolio = portfolioProvider.currentPortfolio;
      if (loadedPortfolio == null) {
        throw Exception('Portfolio injection failed - provider still has null');
      }
      
      debugPrint('✅ Portfolio injected successfully: ₦${loadedPortfolio.totalValue.toStringAsFixed(2)}');
      
      // Navigate to main app (portfolio tab)
      if (context.mounted) {
        debugPrint('🧭 Navigating to Portfolio tab...');
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const MainNavigation(initialIndex: 1),
          ),
          (route) => false,
        );
        
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Portfolio created! Total value: ₦${loadedPortfolio.totalValue.toStringAsFixed(2)}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Error creating portfolio: $e');
      debugPrint('Stack trace: $stackTrace');
      
      // Show error to user
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create portfolio: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
        
        // If auto-create fails, go to budget archetype screen first
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => BudgetArchetypeScreen(riskProfile: _result!),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Show result card if profile is complete
    if (_result != null) {
      final riskScore = (_result!.overallRiskScore * 100).toInt();
      final riskColor = _getRiskColor(_result!.riskCategory, isDark);
      
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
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
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.lg),
                
                // Hero Card - Risk Category
                OriginCard(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Column(
                    children: [
                      // Risk Score Circle
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 140,
                            height: 140,
                            child: CircularProgressIndicator(
                              value: _result!.overallRiskScore,
                              strokeWidth: 12,
                              backgroundColor: isDark 
                                  ? AppColors.darkBorder 
                                  : AppColors.borderLight,
                              valueColor: AlwaysStoppedAnimation<Color>(riskColor),
                            ),
                          ),
                          Column(
                            children: [
                              Text(
                                '$riskScore',
                                style: AppTypography.displaySmall.copyWith(
                                  color: riskColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Risk Score',
                                style: AppTypography.labelSmall.copyWith(
                                  color: isDark 
                                      ? AppColors.darkTextSecondary 
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      
                      // Risk Category
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          color: riskColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: riskColor.withOpacity(0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          _result!.riskCategory,
                          style: AppTypography.headlineSmall.copyWith(
                            color: riskColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      
                      // Personalized Recommendation
                      Text(
                        _result!.personalizedRecommendation,
                        style: AppTypography.bodyLarge.copyWith(
                          color: isDark 
                              ? AppColors.darkTextSecondary 
                              : AppColors.textSecondary,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: null,
                        overflow: TextOverflow.visible,
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: AppSpacing.xl),
                
                // Dimension Scores
                if (_result!.dimensionScores.isNotEmpty) ...[
                  Text(
                    'Risk Dimensions',
                    style: AppTypography.titleLarge.copyWith(
                      color: isDark 
                          ? AppColors.darkTextPrimary 
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OriginCard(
                    padding: const EdgeInsets.all(AppSpacing.cardPadding),
                    child: Column(
                      children: _result!.dimensionScores.entries.map((entry) {
                        final dimensionName = _getDimensionName(entry.key);
                        final score = (entry.value * 100).toInt();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    dimensionName,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: isDark 
                                          ? AppColors.darkTextPrimary 
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '$score%',
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: riskColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: entry.value,
                                  minHeight: 6,
                                  backgroundColor: isDark 
                                      ? AppColors.darkBorder 
                                      : AppColors.borderLight,
                                  valueColor: AlwaysStoppedAnimation<Color>(riskColor),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
                
                // Detected Biases
                if (_result!.detectedBiases.isNotEmpty) ...[
                  Text(
                    'Behavioral Insights',
                    style: AppTypography.titleLarge.copyWith(
                      color: isDark 
                          ? AppColors.darkTextPrimary 
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OriginCard(
                    padding: const EdgeInsets.all(AppSpacing.cardPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.psychology,
                              color: isDark ? AppColors.brandAmber : AppColors.brandPrimary,
                              size: 24,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Detected Patterns',
                              style: AppTypography.titleMedium.copyWith(
                                color: isDark 
                                    ? AppColors.darkTextPrimary 
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ..._result!.detectedBiases.map((bias) => Padding(
                              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 4),
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isDark 
                                          ? AppColors.brandAmber 
                                          : AppColors.brandPrimary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      bias,
                                      style: AppTypography.bodyMedium.copyWith(
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.textSecondary,
                                        height: 1.5,
                                      ),
                                      maxLines: null,
                                      overflow: TextOverflow.visible,
                                    ),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
                
                // Action Buttons
                OriginButton(
                  text: 'Build My Portfolio',
                  onPressed: _handleViewPortfolio,
                  backgroundColor: riskColor,
                  textColor: Colors.white,
                  isFullWidth: true,
                ),
                const SizedBox(height: AppSpacing.md),
                OriginButton(
                  text: 'View Dashboard',
                  onPressed: _handleProceedToDashboard,
                  isOutlined: true,
                  isFullWidth: true,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ),
      );
    }

    // Chat interface
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Risk Profiling',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.lg,
              AppSpacing.screenPadding,
              AppSpacing.sm,
            ),
            child: _buildPersonaHeader(isDark),
          ),
          // Chat Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenPadding,
                vertical: AppSpacing.md,
              ),
              itemCount: _messages.length + (_isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length && _isLoading) {
                  return ChatBubble(
                    message: 'Analyzing your response...',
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

          // Chat Input
          if (!_isCalculating)
            ChatInput(
              onSend: _handleUserMessage,
              hintText: 'Type your answer...',
              enabled: !_isLoading,
              isLoading: _isLoading,
            ),
          if (_isCalculating)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: OriginCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Bee is crunching your answers and building your personalized risk profile...',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _getRiskColor(String category, bool isDark) {
    switch (category.toLowerCase()) {
      case 'conservative':
        return isDark ? AppColors.brandMint : AppColors.success;
      case 'moderate':
        return isDark ? AppColors.brandAmber : AppColors.warning;
      case 'aggressive':
        return isDark ? AppColors.brandCoral : AppColors.error;
      default:
        return isDark ? AppColors.brandPrimary : AppColors.brandPrimary;
    }
  }

  Widget _buildPersonaHeader(bool isDark) {
    final questionsAsked = _conversationHistory.length;
    final totalQuestions = 7;
    final remaining = (totalQuestions - questionsAsked).clamp(0, totalQuestions);
    final progress = (questionsAsked / totalQuestions).clamp(0.0, 1.0);
    final statusText = _isCalculating
        ? 'Analyzing your responses...'
        : remaining == 0
            ? 'Wrapping up your profile'
            : '$remaining quick ${remaining == 1 ? 'question' : 'questions'} left';

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.primaryGradient,
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bee · AI Wealth Partner',
                      style: AppTypography.titleSmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      statusText,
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
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.cardBorderRadius),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: isDark
                  ? AppColors.darkBorder
                  : AppColors.borderLight.withOpacity(0.6),
              valueColor: AlwaysStoppedAnimation<Color>(
                isDark ? AppColors.brandMint : AppColors.brandPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'I’m adapting each question based on what you’ve shared. Answer honestly for the best plan.',
            style: AppTypography.bodySmall.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  String _getDimensionName(RiskQuestionType type) {
    switch (type) {
      case RiskQuestionType.investmentExperience:
        return 'Investment Experience';
      case RiskQuestionType.riskTolerance:
        return 'Risk Tolerance';
      case RiskQuestionType.timeHorizon:
        return 'Time Horizon';
      case RiskQuestionType.financialGoals:
        return 'Financial Goals';
      case RiskQuestionType.lossAversion:
        return 'Loss Aversion';
      case RiskQuestionType.marketVolatility:
        return 'Volatility Comfort';
      case RiskQuestionType.investmentKnowledge:
        return 'Investment Knowledge';
      case RiskQuestionType.behavioralBias:
        return 'Behavioral Patterns';
    }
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

