import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_input_field.dart';
import '../../../widgets/enhanced_card.dart';
import '../../../widgets/status_badge.dart' show StatusBadge, BadgePriority, BadgeSize;
import '../../../widgets/illustration_container.dart';
import '../../../widgets/gradient_app_bar.dart';
import '../../../core/services/market_data_service.dart';
import '../../portfolio/models/stock_quote.dart';
import '../../portfolio/screens/asset_details_screen.dart';
import '../../portfolio/services/mock_portfolio_service.dart';
import '../../portfolio/models/mock_portfolio.dart';
import '../../portfolio/screens/review_mock_portfolio_screen.dart';
import '../../marketplace/screens/marketplace_screen.dart';
import 'savings_products_screen.dart';
import 'nigerian_stocks_screen.dart';
import 'watchlist_screen.dart';
import 'mutual_funds_screen.dart';
import 'bonds_screen.dart';
import 'managed_portfolios_screen.dart';
import 'etfs_screen.dart';
import 'real_estate_screen.dart';
import 'commodities_screen.dart';
import 'crypto_screen.dart';
import 'package:intl/intl.dart';

/// Asset Discovery Screen
/// Browse, search, and discover investment opportunities
class AssetDiscoveryScreen extends StatefulWidget {
  const AssetDiscoveryScreen({super.key});

  @override
  State<AssetDiscoveryScreen> createState() => _AssetDiscoveryScreenState();
}

class _AssetDiscoveryScreenState extends State<AssetDiscoveryScreen> {
  final _searchController = TextEditingController();
  final _marketDataService = MarketDataService();
  final _mockPortfolioService = MockPortfolioService();
  
  String _selectedFilter = 'All';
  // Stocks/ETFs only (Robinhood-style MVP scope)
  List<String> _filters = ['All', 'Stocks', 'ETFs'];
  List<StockQuote> _searchResults = [];
  List<StockQuote> _trendingInvestments = [];
  bool _isSearching = false;
  bool _isLoadingTrending = true;
  
  // Mock Portfolio Generator state
  double _riskTolerance = 50.0;
  String _investmentGoal = 'Retirement';
  final List<String> _investmentGoals = ['Retirement', 'Property', 'Education', 'Business Expansion'];
  MockPortfolio? _generatedMockPortfolio;
  bool _isGeneratingMock = false;

  @override
  void initState() {
    super.initState();
    _loadTrendingInvestments();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTrendingInvestments() async {
    setState(() {
      _isLoadingTrending = true;
    });

    try {
      // Load popular Nigerian and US stocks
      final symbols = ['DANGCEM', 'GTCO', 'MTNN', 'NESTLE', 'AAPL', 'GOOGL', 'MSFT', 'TSLA'];
      final quotes = <StockQuote>[];

      for (final symbol in symbols) {
        try {
          final quote = await _marketDataService.getQuote(symbol);
          quotes.add(quote);
        } catch (e) {
          // Skip if quote fails
        }
      }

      setState(() {
        _trendingInvestments = quotes;
        _isLoadingTrending = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingTrending = false;
      });
    }
  }

  Future<void> _searchAssets(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    try {
      // In production, this would call a search API
      // For now, try to fetch the quote directly
      final quote = await _marketDataService.getQuote(query.toUpperCase());
      setState(() {
        _searchResults = [quote];
        _isSearching = false;
      });
    } catch (e) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral50,
      appBar: GradientAppBar(
        title: 'Discover',
        icon: Icons.search_rounded,
        automaticallyImplyLeading: false,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: AppSpacing.xs),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              tooltip: 'Watchlist',
              icon: const Icon(
                Icons.star_outline_rounded,
                color: Colors.white,
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WatchlistScreen()),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.md),
            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
              child: OriginInputField(
                hint: 'Search stocks & ETFs…',
                controller: _searchController,
                prefixIcon: Icon(
                  Icons.search,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.neutral500,
                ),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.clear,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.neutral500,
                            ),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _searchAssets('');
                              });
                            },
                          )
                        : null,
                textCapitalization: TextCapitalization.characters,
                onChanged: (value) {
                  if (value.length >= 2) {
                    _searchAssets(value);
                  } else {
                    setState(() {
                      _searchResults = [];
                    });
                  }
                },
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Filter Tabs (Pill Chips)
            SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
                itemCount: _filters.length,
                itemBuilder: (context, index) {
                  final filter = _filters[index];
                  final isSelected = _selectedFilter == filter;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedFilter = filter;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: AppSpacing.sm),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.brandPrimary
                            : (isDark ? AppColors.darkSurface : AppColors.neutral100),
                        borderRadius: BorderRadius.circular(22),
                        border: isSelected
                            ? null
                            : Border.all(
                                color: isDark ? AppColors.darkBorder : AppColors.neutral200,
                                width: 1,
                              ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: AppColors.brandPrimary.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          filter,
                          style: AppTypography.labelMedium.copyWith(
                            color: isSelected
                                ? AppColors.neutral0
                                : (isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.neutral600),
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Content
            Expanded(
              child: _searchController.text.isNotEmpty
                  ? _buildSearchResults(isDark)
                  : _buildMainContent(isDark),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(bool isDark) {
    if (_isSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No results found',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        return _buildAssetCard(_searchResults[index], isDark);
      },
    );
  }

  Widget _buildMainContent(bool isDark) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      children: [
        // Mock Portfolio Generator
        _buildMockPortfolioGenerator(isDark),
        const SizedBox(height: AppSpacing.xxl),
        
        // Trending Investments
        Text(
          'Trending Investments',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        if (_isLoadingTrending)
          const Center(child: CircularProgressIndicator())
        else
          ..._trendingInvestments.map((quote) => _buildAssetCard(quote, isDark)),

        const SizedBox(height: AppSpacing.xxl),

        // Personalized Investment Card
        EnhancedCard(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          elevated: true,
          gradient: LinearGradient(
            colors: [
              AppColors.brandPrimary.withValues(alpha: 0.1),
              AppColors.brandMint.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IllustrationContainer(
                    icon: Icons.auto_awesome,
                    color: AppColors.brandPrimary,
                    size: 40,
                    elevated: true,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Personalized Investment',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Get AI-powered recommendations tailored to your risk profile',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    // Navigate to marketplace with personalized recommendations
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const MarketplaceScreen(),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    side: BorderSide(color: AppColors.gold, width: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Explore Now',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.gold,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),

        // Marketplace
        EnhancedCard(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          elevated: true,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const MarketplaceScreen(),
              ),
            );
          },
          child: Row(
            children: [
              IllustrationContainer(
                icon: Icons.storefront_outlined,
                color: AppColors.brandPrimary,
                size: 40,
                elevated: true,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Partner Marketplace',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Explore partner funds and investment opportunities',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),

        // Asset Categories
        Text(
          'Explore Asset Classes',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _buildAssetCategory('Nigerian Stocks', Icons.business, isDark),
        const SizedBox(height: AppSpacing.sm),
        _buildAssetCategory('Savvy Bee Savings', Icons.savings, isDark),
        const SizedBox(height: AppSpacing.sm),
        _buildAssetCategory('Managed Portfolios', Icons.pie_chart, isDark),
        const SizedBox(height: AppSpacing.sm),
        _buildAssetCategory('Mutual Funds', Icons.account_balance, isDark),
        const SizedBox(height: AppSpacing.sm),
        _buildAssetCategory('Bonds', Icons.receipt_long, isDark),
        const SizedBox(height: AppSpacing.sm),
        _buildAssetCategory('Real Estate', Icons.home, isDark),
        const SizedBox(height: AppSpacing.sm),
        _buildAssetCategory('Commodities', Icons.agriculture, isDark),
        const SizedBox(height: AppSpacing.sm),
        _buildAssetCategory('Crypto', Icons.currency_bitcoin, isDark),
        const SizedBox(height: AppSpacing.sm),
        _buildAssetCategory('ETFs', Icons.show_chart, isDark),
        const SizedBox(height: AppSpacing.xxl),

        // Market Indices Section
        Text(
          'Market Indices',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const NigerianStocksScreen(),
              ),
            );
          },
          child: _buildIndexCard('NGX All-Share', 'NGX', 0.0, 0.0, isDark),
        ),
        const SizedBox(height: AppSpacing.sm),
        GestureDetector(
          onTap: () {
            // Navigate to Nigerian Stocks with filter for US stocks
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const NigerianStocksScreen(),
              ),
            );
          },
          child: _buildIndexCard('S&P 500', 'SPX', 0.0, 0.0, isDark),
        ),
        const SizedBox(height: AppSpacing.sm),
        GestureDetector(
          onTap: () {
            // Navigate to Nigerian Stocks with filter for US stocks
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const NigerianStocksScreen(),
              ),
            );
          },
          child: _buildIndexCard('NASDAQ', 'NDX', 0.0, 0.0, isDark),
        ),

        const SizedBox(height: AppSpacing.xxl),

        // Trending Sectors Section
        Text(
          'Trending Sectors',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const NigerianStocksScreen(),
              ),
            );
          },
          child: _buildSectorCard('Financial Services', '+2.4%', isDark),
        ),
        const SizedBox(height: AppSpacing.sm),
        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const NigerianStocksScreen(),
              ),
            );
          },
          child: _buildSectorCard('Consumer Goods', '+1.8%', isDark),
        ),
        const SizedBox(height: AppSpacing.sm),
        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const NigerianStocksScreen(),
              ),
            );
          },
          child: _buildSectorCard('Oil & Gas', '+1.2%', isDark),
        ),
        const SizedBox(height: AppSpacing.sm),
        GestureDetector(
          onTap: () {
            // Navigate to Nigerian Stocks screen (can filter by sector later)
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const NigerianStocksScreen(),
              ),
            );
          },
          child: _buildSectorCard('Technology', '+0.9%', isDark),
        ),

        const SizedBox(height: AppSpacing.xxl),

        // Recommended for You Section
        Text(
          'Recommended for You',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'AI-powered recommendations based on your risk profile',
          style: AppTypography.bodySmall.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  Widget _buildMockPortfolioGenerator(bool isDark) {
    return EnhancedCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      elevated: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mock Portfolio Generator',
            style: AppTypography.titleMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          
          // Risk Tolerance Slider
          Text(
            'Risk Tolerance',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Text(
                'Conservative',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              Expanded(
                child: Slider(
                  value: _riskTolerance,
                  min: 0,
                  max: 100,
                  divisions: 10,
                  label: _getRiskLabel(_riskTolerance),
                  onChanged: (value) {
                    setState(() {
                      _riskTolerance = value;
                    });
                  },
                  activeColor: AppColors.gold,
                ),
              ),
              Text(
                'Aggressive',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          Center(
            child: Text(
              _getRiskLabel(_riskTolerance),
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.gold,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          
          // Investment Goal Selector
          Text(
            'Investment Goal',
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            value: _investmentGoal,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              filled: true,
              fillColor: isDark ? AppColors.darkSurface : AppColors.white,
            ),
            items: _investmentGoals.map((goal) {
              return DropdownMenuItem(
                value: goal,
                child: Text(goal),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _investmentGoal = value;
                });
              }
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          
          // Generate Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isGeneratingMock ? null : _generateMockPortfolio,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _isGeneratingMock
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      'Generate Mock Portfolio',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
          
          // Simulated Performance Display
          if (_generatedMockPortfolio != null) ...[
            const SizedBox(height: AppSpacing.lg),
            const Divider(),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Simulated 1Y Performance',
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_generatedMockPortfolio!.simulated1YPerformancePercent >= 0 ? '+' : ''}${_generatedMockPortfolio!.simulated1YPerformancePercent.toStringAsFixed(2)}%',
                  style: AppTypography.titleLarge.copyWith(
                    color: _generatedMockPortfolio!.simulated1YPerformancePercent >= 0
                        ? AppColors.success
                        : AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '₦${NumberFormat('#,##0.00').format(_generatedMockPortfolio!.simulated1YPerformance)}',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Based on ₦${NumberFormat('#,##0').format(_generatedMockPortfolio!.initialInvestment)} virtual investment',
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ReviewMockPortfolioScreen(
                        mockPortfolio: _generatedMockPortfolio!,
                      ),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  side: BorderSide(color: AppColors.gold),
                ),
                child: Text(
                  'Review Portfolio',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _getRiskLabel(double tolerance) {
    if (tolerance < 30) return 'Conservative';
    if (tolerance < 70) return 'Moderate';
    return 'Aggressive';
  }

  Future<void> _generateMockPortfolio() async {
    setState(() {
      _isGeneratingMock = true;
    });

    try {
      final mockPortfolio = await _mockPortfolioService.generateMockPortfolio(
        riskTolerance: _riskTolerance,
        investmentGoal: _investmentGoal,
        initialInvestment: 10000.0,
      );

      setState(() {
        _generatedMockPortfolio = mockPortfolio;
        _isGeneratingMock = false;
      });
    } catch (e) {
      setState(() {
        _isGeneratingMock = false;
      });
      // Show error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating portfolio: $e')),
        );
      }
    }
  }

  Widget _buildAssetCard(StockQuote quote, bool isDark) {
    final isPositive = quote.change >= 0;

    return EnhancedCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      elevated: true,
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => AssetDetailsScreen(symbol: quote.symbol),
          ),
        );
      },
      child: Row(
        children: [
          // Symbol Badge
          IllustrationContainer(
            size: 50,
            color: isDark ? AppColors.gold : AppColors.charcoal,
            child: Text(
              quote.symbol.length > 4 ? quote.symbol.substring(0, 4) : quote.symbol,
              style: AppTypography.labelMedium.copyWith(
                color: isDark ? AppColors.gold : AppColors.charcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),

          // Asset Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quote.name,
                  style: AppTypography.titleSmall.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: null,
                  overflow: TextOverflow.visible,
                ),
                const SizedBox(height: 2),
                Text(
                  quote.symbol,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Price & Change
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₦${NumberFormat('#,##0.00').format(quote.currentPrice)}',
                style: AppTypography.titleSmall.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              StatusBadge(
                label: '${isPositive ? '+' : ''}${quote.changePercent.toStringAsFixed(2)}%',
                priority: isPositive ? BadgePriority.success : BadgePriority.high,
                size: BadgeSize.small,
                icon: isPositive ? Icons.trending_up : Icons.trending_down,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIndexCard(String name, String symbol, double value, double change, bool isDark) {
    final isPositive = change >= 0;

    return EnhancedCard(
      elevated: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: AppTypography.titleSmall.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                symbol,
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₦${NumberFormat('#,##0.00').format(value)}',
                style: AppTypography.titleSmall.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              StatusBadge(
                label: '${isPositive ? '+' : ''}${change.toStringAsFixed(2)}%',
                priority: isPositive ? BadgePriority.success : BadgePriority.high,
                size: BadgeSize.small,
                icon: isPositive ? Icons.trending_up : Icons.trending_down,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectorCard(String sectorName, String change, bool isDark) {
    final isPositive = change.startsWith('+');

    return EnhancedCard(
      elevated: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              IllustrationContainer(
                icon: isPositive ? Icons.trending_up : Icons.trending_down,
                color: isPositive ? AppColors.success : AppColors.error,
                size: 40,
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sectorName,
                    style: AppTypography.titleSmall.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'NGX Sector',
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                change,
                style: AppTypography.titleSmall.copyWith(
                  color: isPositive ? AppColors.success : AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Today',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAssetCategory(String name, IconData icon, bool isDark) {
    return EnhancedCard(
      elevated: true,
      onTap: () {
        // Navigate to appropriate screen based on asset class
        switch (name) {
          case 'Nigerian Stocks':
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const NigerianStocksScreen(),
              ),
            );
            break;
          case 'Savvy Bee Savings':
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const SavingsProductsScreen(),
              ),
            );
            break;
          case 'Mutual Funds':
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const MutualFundsScreen(),
              ),
            );
            break;
          case 'Bonds':
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const BondsScreen(),
              ),
            );
            break;
          case 'Managed Portfolios':
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const ManagedPortfoliosScreen(),
              ),
            );
            break;
          case 'ETFs':
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const ETFsScreen(),
              ),
            );
            break;
          case 'Real Estate':
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const RealEstateScreen(),
              ),
            );
            break;
          case 'Commodities':
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const CommoditiesScreen(),
              ),
            );
            break;
          case 'Crypto':
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const CryptoScreen(),
              ),
            );
            break;
        }
      },
      child: Row(
        children: [
          IllustrationContainer(
            icon: icon,
            usePrimaryColor: true,
            size: 44,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              name,
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Icon(
            Icons.arrow_forward_ios,
            size: 16,
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

