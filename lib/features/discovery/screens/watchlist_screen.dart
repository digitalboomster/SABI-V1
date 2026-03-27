import 'package:flutter/material.dart';
import '../../../core/services/market_data_service.dart';
import '../../../core/services/watchlist_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/empty_state.dart';
import '../../portfolio/models/stock_quote.dart';
import '../../portfolio/screens/asset_details_screen.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  final _watchlist = WatchlistService();
  final _marketData = MarketDataService();

  bool _loading = true;
  List<StockQuote> _quotes = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final symbols = (await _watchlist.getAll()).toList();
      symbols.sort();

      final quotes = <StockQuote>[];
      for (final s in symbols) {
        try {
          final q = await _marketData.getQuote(s);
          quotes.add(q);
        } catch (_) {
          // ignore individual failures
        }
      }

      if (!mounted) return;
      setState(() {
        _quotes = quotes;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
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
          'Watchlist',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                color: AppColors.brandPrimary,
                onRefresh: _load,
                child: _quotes.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
                        children: [
                          const SizedBox(height: AppSpacing.xxl * 2),
                          EmptyState(
                            icon: Icons.star_outline_rounded,
                            title: 'Your Watchlist is Empty',
                            message: 'Star any stock or ETF to save it here for quick access. Tap the star icon on any asset to add it.',
                            actionLabel: 'Explore Assets',
                            onAction: () {
                              Navigator.of(context).pop();
                            },
                          ),
                        ],
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screenPadding,
                          vertical: AppSpacing.md,
                        ),
                        itemCount: _quotes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, i) {
                          final q = _quotes[i];
                          final isPositive = q.change >= 0;
                          return OriginCard(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => AssetDetailsScreen(symbol: q.symbol)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        q.symbol,
                                        style: AppTypography.titleMedium.copyWith(
                                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        q.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.bodySmall.copyWith(
                                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '₦${q.currentPrice.toStringAsFixed(2)}',
                                      style: AppTypography.titleSmall.copyWith(
                                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${isPositive ? '+' : ''}${q.changePercent.toStringAsFixed(2)}%',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: isPositive ? AppColors.success : AppColors.error,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
      ),
    );
  }
}

