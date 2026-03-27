import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../core/services/market_data_service.dart';
import '../../portfolio/models/stock_quote.dart';
import '../../portfolio/screens/asset_details_screen.dart';
import 'package:intl/intl.dart';

/// Nigerian Stocks Screen
/// Dedicated view for Nigerian market (NGX)
class NigerianStocksScreen extends StatefulWidget {
  const NigerianStocksScreen({super.key});

  @override
  State<NigerianStocksScreen> createState() => _NigerianStocksScreenState();
}

class _NigerianStocksScreenState extends State<NigerianStocksScreen> {
  final _marketDataService = MarketDataService();
  final _searchController = TextEditingController();
  
  List<StockQuote> _topMovers = [];
  List<StockQuote> _allStocks = [];
  bool _isLoading = true;
  String _selectedSector = 'All';

  // Popular Nigerian stocks
  final List<String> _nigerianStocks = [
    'DANGCEM', 'GTCO', 'MTNN', 'NESTLE', 'ZENITHBANK',
    'ACCESS', 'UBA', 'FBNH', 'FLOURMILL', 'GUARANTY',
  ];

  final List<String> _sectors = [
    'All',
    'Financial Services',
    'Consumer Goods',
    'Oil & Gas',
    'Industrial Goods',
    'Healthcare',
    'Agriculture',
  ];

  @override
  void initState() {
    super.initState();
    _loadNigerianStocks();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadNigerianStocks() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final quotes = <StockQuote>[];
      
      for (final symbol in _nigerianStocks) {
        try {
          final quote = await _marketDataService.getQuote(symbol);
          quotes.add(quote);
        } catch (e) {
          // Skip if quote fails
        }
      }

      // Sort by change percent (top movers)
      quotes.sort((a, b) => b.changePercent.compareTo(a.changePercent));

      setState(() {
        _topMovers = quotes.take(5).toList();
        _allStocks = quotes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<StockQuote> get _filteredStocks {
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      return _allStocks.where((stock) {
        return stock.symbol.toLowerCase().contains(query) ||
               stock.name.toLowerCase().contains(query);
      }).toList();
    }
    return _allStocks;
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
        title: Text(
          'Nigerian Stocks',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search NG stocks...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: isDark ? AppColors.darkSurface : AppColors.white,
                ),
                style: AppTypography.bodyLarge,
                textCapitalization: TextCapitalization.characters,
                onChanged: (value) => setState(() {}),
              ),
            ),

            // Sector Filter
            SizedBox(
              height: 50,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
                itemCount: _sectors.length,
                itemBuilder: (context, index) {
                  final sector = _sectors[index];
                  final isSelected = _selectedSector == sector;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedSector = sector;
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: AppSpacing.sm),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? (isDark ? AppColors.gold : AppColors.charcoal)
                                .withOpacity(0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: isSelected
                            ? Border.all(
                                color: isDark ? AppColors.gold : AppColors.charcoal,
                                width: 1.5,
                              )
                            : Border.all(
                                color: isDark
                                    ? AppColors.darkBorder
                                    : AppColors.borderLight,
                                width: 1,
                              ),
                      ),
                      child: Center(
                        child: Text(
                          sector,
                          style: AppTypography.labelMedium.copyWith(
                            color: isSelected
                                ? (isDark ? AppColors.gold : AppColors.charcoal)
                                : (isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary),
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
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
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenPadding,
                      ),
                      children: [
                        // NGX All-Share Index
                        OriginCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'NGX All-Share Index',
                                style: AppTypography.titleMedium.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                '₦0.00',
                                style: AppTypography.headlineMedium.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '+0.00% Today',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColors.success,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Top Movers
                        Text(
                          'Top Movers',
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ..._topMovers.map((quote) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: _buildStockCard(quote, isDark),
                          );
                        }),

                        const SizedBox(height: AppSpacing.xxl),

                        // Top Losers
                        Text(
                          'Top Losers',
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ..._allStocks
                            .where((q) => q.changePercent < 0)
                            .toList()
                            .take(5)
                            .map((quote) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: _buildStockCard(quote, isDark),
                          );
                        }),

                        const SizedBox(height: AppSpacing.xxl),

                        // Trending Sectors
                        Text(
                          'Trending Sectors',
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _buildSectorCard('Financials', '+2.1%', isDark),
                        const SizedBox(height: AppSpacing.sm),
                        _buildSectorCard('Consumer Goods', '+1.5%', isDark),
                        const SizedBox(height: AppSpacing.sm),
                        _buildSectorCard('Industrial', '+0.8%', isDark),

                        const SizedBox(height: AppSpacing.xxl),

                        // Educational Snippets
                        Text(
                          'Learn',
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _buildEducationalCard(
                          'What is a P/E Ratio?',
                          'Price-to-Earnings ratio measures stock valuation',
                          isDark,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _buildEducationalCard(
                          'How to read a balance sheet',
                          'Understanding company financial health',
                          isDark,
                        ),

                        const SizedBox(height: AppSpacing.xxl),

                        // Market News
                        Text(
                          'Market News',
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _buildNewsCard(
                          'NGX Market Update: Banking Sector Leads Gains',
                          'Bloomberg',
                          '2 hours ago',
                          isDark,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _buildNewsCard(
                          'Nigerian Stocks Rally on Economic Outlook',
                          'Reuters',
                          '5 hours ago',
                          isDark,
                        ),

                        const SizedBox(height: AppSpacing.xxl),

                        // All Stocks
                        Text(
                          'All Nigerian Stocks',
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ..._filteredStocks.map((quote) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: _buildStockCard(quote, isDark),
                          );
                        }),

                        const SizedBox(height: AppSpacing.xxl),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStockCard(StockQuote quote, bool isDark) {
    final isPositive = quote.change >= 0;

    return OriginCard(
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
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: (isDark ? AppColors.gold : AppColors.charcoal).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                quote.symbol.length > 4
                    ? quote.symbol.substring(0, 4)
                    : quote.symbol,
                style: AppTypography.labelMedium.copyWith(
                  color: isDark ? AppColors.gold : AppColors.charcoal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),

          // Stock Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quote.name,
                  style: AppTypography.titleSmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                  maxLines: null,
                  overflow: TextOverflow.visible,
                ),
                const SizedBox(height: 2),
                Text(
                  quote.symbol,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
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
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isPositive ? Icons.trending_up : Icons.trending_down,
                    size: 14,
                    color: isPositive ? AppColors.success : AppColors.error,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${isPositive ? '+' : ''}${quote.changePercent.toStringAsFixed(2)}%',
                    style: AppTypography.bodySmall.copyWith(
                      color: isPositive ? AppColors.success : AppColors.error,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectorCard(String sector, String change, bool isDark) {
    final isPositive = change.startsWith('+');
    return OriginCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            sector,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          Text(
            change,
            style: AppTypography.bodyMedium.copyWith(
              color: isPositive ? AppColors.success : AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEducationalCard(String title, String description, bool isDark) {
    return OriginCard(
      onTap: () {
        // TODO: Navigate to educational content
      },
      child: Row(
        children: [
          Icon(
            Icons.school_outlined,
            color: AppColors.gold,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  description,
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
    );
  }

  Widget _buildNewsCard(String headline, String source, String time, bool isDark) {
    return OriginCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            headline,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Text(
                source,
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '•',
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                time,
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
}

