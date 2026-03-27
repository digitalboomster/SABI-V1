import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/portfolio_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../core/services/ai_orchestration_service.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/services/ai_orchestration_service.dart' show AIUseCase;
import '../../portfolio/models/portfolio_holding.dart' show PortfolioSummary;
import '../../../core/providers/portfolio_provider.dart';
import '../widgets/relevant_news_card.dart';

/// News Relevance Screen
/// Shows market news filtered by portfolio relevance
class NewsRelevanceScreen extends StatefulWidget {
  const NewsRelevanceScreen({super.key});

  @override
  State<NewsRelevanceScreen> createState() => _NewsRelevanceScreenState();
}

class _NewsRelevanceScreenState extends State<NewsRelevanceScreen> {
  final AIOrchestrationService _aiService = ServiceLocator().aiOrchestrationService;
  
  List<RelevantNewsItem> _newsItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNews();
  }

  Future<void> _loadNews() async {
    setState(() => _isLoading = true);
    try {
      // Get portfolio holdings
      final portfolioProvider = Provider.of<PortfolioProvider>(context, listen: false);
      final portfolio = portfolioProvider.currentPortfolio;
      
      if (portfolio == null || portfolio.holdings.isEmpty) {
        setState(() {
          _newsItems = [];
          _isLoading = false;
        });
        return;
      }

      // Get symbols from portfolio
      final symbols = portfolio.holdings.map((h) => h.symbol).toList();
      
      // Mock news items (in production, would fetch from news API)
      final mockNews = _generateMockNews(symbols);
      
      // Analyze relevance for each news item
      final analyzedNews = <RelevantNewsItem>[];
      for (final news in mockNews) {
        try {
          final relevance = await _analyzeRelevance(news, symbols);
          analyzedNews.add(RelevantNewsItem(
            headline: news['headline'] as String,
            source: news['source'] as String,
            publishedAt: news['publishedAt'] as DateTime,
            relevanceScore: relevance['score'] as NewsRelevanceScore,
            portfolioImpact: relevance['impact'] as String?,
            suggestedAction: relevance['action'] as String?,
            imageUrl: news['imageUrl'] as String?,
          ));
        } catch (e) {
          // Skip if analysis fails
          continue;
        }
      }

      // Sort by relevance (high first)
      analyzedNews.sort((a, b) {
        final scoreOrder = {
          NewsRelevanceScore.high: 3,
          NewsRelevanceScore.medium: 2,
          NewsRelevanceScore.low: 1,
        };
        return (scoreOrder[b.relevanceScore] ?? 0)
            .compareTo(scoreOrder[a.relevanceScore] ?? 0);
      });

      setState(() {
        _newsItems = analyzedNews;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<Map<String, dynamic>> _analyzeRelevance(
    Map<String, dynamic> news,
    List<String> portfolioSymbols,
  ) async {
    try {
      final analysis = await _aiService.generateResponse(
        useCase: AIUseCase.newsRelevance,
        systemPrompt: 'You are a news relevance analyzer for Savvy Bee Invest.',
        userMessage: 'Analyze relevance of: ${news['headline'] as String}',
        contextData: {
          'symbol': portfolioSymbols.first,
          'newsHeadline': news['headline'] as String,
          'newsContent': news['content'] as String? ?? news['headline'] as String,
          'portfolioContext': {
            'symbols': portfolioSymbols,
            'holdings': portfolioSymbols.length,
          },
        },
      );

      // Parse AI response to extract relevance score
      final score = _parseRelevanceScore(analysis);
      final impact = _extractImpact(analysis);
      final action = _extractAction(analysis);

      return {
        'score': score,
        'impact': impact,
        'action': action,
      };
    } catch (e) {
      // Fallback to medium relevance
      return {
        'score': NewsRelevanceScore.medium,
        'impact': null,
        'action': null,
      };
    }
  }

  NewsRelevanceScore _parseRelevanceScore(String analysis) {
    final lower = analysis.toLowerCase();
    if (lower.contains('high') || lower.contains('critical')) {
      return NewsRelevanceScore.high;
    } else if (lower.contains('medium') || lower.contains('moderate')) {
      return NewsRelevanceScore.medium;
    }
    return NewsRelevanceScore.low;
  }

  String? _extractImpact(String analysis) {
    // Simple extraction - look for impact-related phrases
    if (analysis.contains('impact') || analysis.contains('affect')) {
      final lines = analysis.split('\n');
      for (final line in lines) {
        if (line.toLowerCase().contains('impact') ||
            line.toLowerCase().contains('affect')) {
          return line.trim();
        }
      }
    }
    return null;
  }

  String? _extractAction(String analysis) {
    // Simple extraction - look for action-related phrases
    if (analysis.contains('suggest') || analysis.contains('consider')) {
      final lines = analysis.split('\n');
      for (final line in lines) {
        if (line.toLowerCase().contains('suggest') ||
            line.toLowerCase().contains('consider')) {
          return line.trim();
        }
      }
    }
    return null;
  }

  List<Map<String, dynamic>> _generateMockNews(List<String> symbols) {
    // Mock news items with images (in production, would fetch from news API)
    return [
      {
        'headline': '${symbols.isNotEmpty ? symbols.first : "Market"} sees significant movement',
        'source': 'Financial Times',
        'content': 'Market analysis shows significant price movements affecting portfolio holdings.',
        'publishedAt': DateTime.now().subtract(const Duration(hours: 2)),
        'imageUrl': 'https://images.unsplash.com/photo-1611974789855-9c2a0a7236a3?w=800&h=400&fit=crop',
      },
      {
        'headline': 'Nigerian stock market shows resilience',
        'source': 'Business Day',
        'content': 'Nigerian equities demonstrate strong performance despite global headwinds.',
        'publishedAt': DateTime.now().subtract(const Duration(days: 1)),
        'imageUrl': 'https://images.unsplash.com/photo-1590283603385-17ffb3a7f29f?w=800&h=400&fit=crop',
      },
      {
        'headline': 'Tech stocks rally on positive earnings',
        'source': 'Bloomberg',
        'content': 'Technology sector sees gains following better-than-expected quarterly results.',
        'publishedAt': DateTime.now().subtract(const Duration(days: 2)),
        'imageUrl': 'https://images.unsplash.com/photo-1460925895917-afdab827c52f?w=800&h=400&fit=crop',
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Relevant News',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadNews,
                child: _newsItems.isEmpty
                    ? Center(
                        child: Text(
                          'No relevant news at this time.',
                          style: AppTypography.bodyMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screenPadding,
                        ),
                        children: [
                          const SizedBox(height: AppSpacing.lg),
                          // Header
                          OriginCard(
                            padding: const EdgeInsets.all(AppSpacing.cardPadding),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Portfolio-Relevant News',
                                  style: AppTypography.headlineSmall.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'News filtered by relevance to your portfolio holdings.',
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          // News List
                          ..._newsItems.map((news) => Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                                child: RelevantNewsCard(
                                  headline: news.headline,
                                  source: news.source,
                                  publishedAt: news.publishedAt,
                                  relevanceScore: news.relevanceScore,
                                  portfolioImpact: news.portfolioImpact,
                                  suggestedAction: news.suggestedAction,
                                  imageUrl: news.imageUrl,
                                ),
                              )),
                          const SizedBox(height: AppSpacing.xl),
                        ],
                      ),
              ),
      ),
    );
  }
}

class RelevantNewsItem {
  final String headline;
  final String source;
  final DateTime publishedAt;
  final NewsRelevanceScore relevanceScore;
  final String? portfolioImpact;
  final String? suggestedAction;
  final String? imageUrl;

  RelevantNewsItem({
    required this.headline,
    required this.source,
    required this.publishedAt,
    required this.relevanceScore,
    this.portfolioImpact,
    this.suggestedAction,
    this.imageUrl,
  });
}
