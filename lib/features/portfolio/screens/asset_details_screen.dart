import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../core/services/market_data_service.dart';
import '../../../core/services/asset_data_service.dart';
import '../../../core/services/watchlist_service.dart';
import '../../../core/services/price_alert_service.dart';
import '../models/stock_quote.dart';
import '../models/transaction.dart';
import 'trading_screen.dart';

/// Enhanced Asset Details Screen
/// Comprehensive asset information with stats, charts, and news
class AssetDetailsScreen extends StatefulWidget {
  final String symbol;

  const AssetDetailsScreen({
    super.key,
    required this.symbol,
  });

  @override
  State<AssetDetailsScreen> createState() => _AssetDetailsScreenState();
}

class _AssetDetailsScreenState extends State<AssetDetailsScreen> with SingleTickerProviderStateMixin {
  final _marketDataService = MarketDataService();
  final _assetDataService = AssetDataService();
  final _watchlistService = WatchlistService();
  final _priceAlertService = PriceAlertService();
  
  StockQuote? _quote;
  List<PricePoint> _priceHistory = [];
  String _selectedTimeframe = '1M';
  bool _isLoading = true;
  String? _errorMessage;
  AnimationController? _chartAnimationController;
  Animation<double>? _chartAnimation;
  double? _week52High;
  double? _week52Low;
  double? _marketCap;
  int? _volume;
  double? _peRatio;
  bool _isWatched = false;
  PriceAlert? _alert;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadAssetData();
  }

  void _initializeAnimations() {
    _chartAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _chartAnimation = CurvedAnimation(
      parent: _chartAnimationController!,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _chartAnimationController?.dispose();
    super.dispose();
  }

  Future<void> _loadAssetData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    // Use mock data directly - no API calls
    await Future.delayed(const Duration(milliseconds: 300)); // Simulate loading

    // Generate realistic price history using AssetDataService
    final historyData = _assetDataService.generatePriceHistory(
      symbol: widget.symbol,
      days: 365, // 1 year of data
    );

    // Convert to PricePoint format
    final mockHistory = historyData.map((p) => PricePoint(
      date: p.date,
      price: p.price,
    )).toList();

    // Calculate price data
    final priceData = _assetDataService.calculatePriceData(historyData);
    final marketStats = _assetDataService.getMarketStats(
      widget.symbol,
      priceData.currentPrice,
      historyData,
    );

    setState(() {
      _quote = StockQuote(
        symbol: widget.symbol,
        name: _assetDataService.getAssetName(widget.symbol),
        currentPrice: priceData.currentPrice,
        change: priceData.change,
        changePercent: priceData.changePercent,
        open: marketStats.open,
        high: marketStats.high,
        low: marketStats.low,
        marketCap: marketStats.marketCap,
        peRatio: marketStats.peRatio,
        volume: marketStats.volume.toDouble(),
        previousClose: priceData.previousClose,
        lastUpdated: DateTime.now(),
        isDelayed: true,
        delayMinutes: 15,
      );
      _priceHistory = mockHistory;
      _week52High = marketStats.week52High;
      _week52Low = marketStats.week52Low;
      _marketCap = marketStats.marketCap;
      _volume = marketStats.volume;
      _peRatio = marketStats.peRatio;
      _isLoading = false;
    });

    // Load watch + alert state (non-blocking best effort)
    try {
      final watched = await _watchlistService.isWatched(widget.symbol);
      final alert = await _priceAlertService.getFor(widget.symbol);
      if (mounted) {
        setState(() {
          _isWatched = watched;
          _alert = alert;
        });
      }
    } catch (_) {
      // ignore
    }

    // Animate chart after data loads
    _chartAnimationController?.forward();
  }

  Future<void> _toggleWatch() async {
    final updated = await _watchlistService.toggle(widget.symbol);
    if (!mounted) return;
    setState(() {
      _isWatched = updated.contains(_watchlistService.normalizeSymbol(widget.symbol));
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isWatched ? 'Added to watchlist' : 'Removed from watchlist')),
    );
  }

  Future<void> _showAlertSheet(bool isDark) async {
    final controller = TextEditingController(
      text: _alert != null ? _alert!.targetPrice.toStringAsFixed(2) : '',
    );
    var isAbove = _alert?.isAbove ?? true;

    final didChange = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.screenPadding,
            right: AppSpacing.screenPadding,
            top: AppSpacing.lg,
            bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Price alert',
                      style: AppTypography.titleLarge.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (_alert != null)
                    TextButton(
                      onPressed: () async {
                        await _priceAlertService.remove(widget.symbol);
                        if (!context.mounted) return;
                        Navigator.of(context).pop(true);
                      },
                      child: const Text('Remove'),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Target price',
                  hintText: 'e.g. 150.00',
                  filled: true,
                  fillColor: isDark ? AppColors.darkSurfaceElevated : AppColors.neutral100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              StatefulBuilder(
                builder: (context, setLocal) {
                  return Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          selected: isAbove,
                          label: const Text('Above'),
                          onSelected: (_) => setLocal(() => isAbove = true),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: ChoiceChip(
                          selected: !isAbove,
                          label: const Text('Below'),
                          onSelected: (_) => setLocal(() => isAbove = false),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              OriginButton(
                text: 'Save alert',
                onPressed: () async {
                  final value = double.tryParse(controller.text.trim());
                  if (value == null || value <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid price')));
                    return;
                  }
                  await _priceAlertService.upsert(
                    PriceAlert(
                      symbol: widget.symbol,
                      targetPrice: value,
                      isAbove: isAbove,
                      createdAt: DateTime.now(),
                    ),
                  );
                  if (!context.mounted) return;
                  Navigator.of(context).pop(true);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        );
      },
    );

    if (didChange == true && mounted) {
      final alert = await _priceAlertService.getFor(widget.symbol);
      setState(() => _alert = alert);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral0,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_quote == null) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral0,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Asset Details',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: AppColors.error,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _errorMessage ?? 'Failed to load asset data',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              OriginButton(
                text: 'Retry',
                onPressed: _loadAssetData,
              ),
            ],
          ),
        ),
      );
    }

    final isPositive = _quote!.change >= 0;
    final topInset = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding, vertical: AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: OriginButton(
                  text: 'Buy',
                  icon: Icons.add,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TradingScreen(
                          initialSymbol: widget.symbol,
                          initialType: TransactionType.buy,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: OriginButton(
                  text: 'Sell',
                  isOutlined: true,
                  icon: Icons.remove,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TradingScreen(
                          initialSymbol: widget.symbol,
                          initialType: TransactionType.sell,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          // Sticky Header with Price - Blue Gradient Style
          SliverAppBar(
            expandedHeight: 160,
            collapsedHeight: 120,
            floating: false,
            pinned: true,
            backgroundColor: isDark ? AppColors.darkSurface : AppColors.brandPrimary,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back,
                color: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              IconButton(
                tooltip: _isWatched ? 'Remove from watchlist' : 'Add to watchlist',
                icon: Icon(
                  _isWatched ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: Colors.white,
                ),
                onPressed: _toggleWatch,
              ),
              IconButton(
                tooltip: _alert == null ? 'Set price alert' : 'Edit price alert',
                icon: Icon(
                  _alert == null ? Icons.notifications_active_outlined : Icons.notifications_active_rounded,
                  color: Colors.white,
                ),
                onPressed: () => _showAlertSheet(isDark),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: EdgeInsets.zero,
              centerTitle: false,
              title: Container(
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                ),
                child: SafeArea(
                  bottom: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isCollapsed = constraints.maxHeight < 150;

                      return Padding(
                        padding: EdgeInsets.only(
                          left: AppSpacing.screenPadding,
                          right: AppSpacing.screenPadding,
                          bottom: isCollapsed ? 6 : 10,
                          top: AppSpacing.xs,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Symbol and Price on same line - White text
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  _quote!.symbol,
                                  style: AppTypography.titleLarge.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: isCollapsed ? 18 : 20,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '₦${NumberFormat('#,##0.00').format(_quote!.currentPrice)}',
                                      style: AppTypography.headlineMedium.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: isCollapsed ? 24 : 28,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: isCollapsed ? 4 : 8),
                            // Unified compact line (applies to both collapsed and expanded)
                            Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isPositive ? Icons.trending_up : Icons.trending_down,
                                      size: 14,
                                      color: Colors.white.withOpacity(0.95),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '₦${NumberFormat('#,##0.00').format(_quote!.change.abs())} (${isPositive ? '+' : ''}${_quote!.changePercent.toStringAsFixed(2)}%)',
                                      style: AppTypography.bodyMedium.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: isCollapsed ? 12 : 13,
                                      ),
                                    ),
                                  ],
                                ),
                                if (_quote!.isDelayed)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.schedule,
                                        size: 12,
                                        color: Colors.white.withOpacity(0.85),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _quote!.delayMinutes != null
                                            ? '${_quote!.delayMinutes}m delay'
                                            : 'Delayed',
                                        style: AppTypography.labelSmall.copyWith(
                                          color: Colors.white.withOpacity(0.9),
                                          fontSize: isCollapsed ? 10.5 : 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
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
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Company Name
                  Text(
                    _quote!.name,
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),

                  // Price Chart
                  OriginCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Timeframe Selector
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Price Chart',
                              style: AppTypography.titleMedium.copyWith(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                              ),
                            ),
                            Flexible(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: ['1D', '1W', '1M', '3M', '1Y', 'ALL'].map((tf) {
                                    final isSelected = tf == _selectedTimeframe;
                                    return GestureDetector(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(() {
                                          _selectedTimeframe = tf;
                                        });
                                        // Animate chart transition
                                        _chartAnimationController?.reset();
                                        _chartAnimationController?.forward();
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 200),
                                        curve: Curves.easeInOut,
                                        margin: const EdgeInsets.only(left: AppSpacing.xs),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.sm,
                                          vertical: AppSpacing.xs,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? (isDark ? AppColors.brandPrimary : AppColors.brandPrimary)
                                                  .withOpacity(isDark ? 0.2 : 0.12)
                                              : (isDark
                                                  ? AppColors.darkSurface.withOpacity(0.5)
                                                  : AppColors.neutral100),
                                          borderRadius: BorderRadius.circular(8),
                                          border: isSelected
                                              ? Border.all(
                                                  color: isDark
                                                      ? AppColors.brandPrimary
                                                      : AppColors.brandPrimary,
                                                  width: 1.5,
                                                )
                                              : Border.all(
                                                  color: isDark
                                                      ? AppColors.darkBorder.withOpacity(0.3)
                                                      : AppColors.borderLight,
                                                  width: 1,
                                                ),
                                        ),
                                        child: Text(
                                          tf,
                                          style: AppTypography.labelSmall.copyWith(
                                            color: isSelected
                                                ? (isDark ? Colors.white : Colors.white)
                                                : (isDark
                                                    ? AppColors.darkTextSecondary
                                                    : AppColors.textSecondary),
                                            fontWeight:
                                                isSelected ? FontWeight.w700 : FontWeight.w500,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Chart
                        _chartAnimation != null && _chartAnimationController != null
                            ? AnimatedBuilder(
                                animation: _chartAnimation!,
                                builder: (context, child) {
                                  return SizedBox(
                                    height: 250,
                                    child: Opacity(
                                      opacity: _chartAnimation!.value,
                                      child: Transform.scale(
                                        scale: 0.95 + (_chartAnimation!.value * 0.05),
                                        child: _buildPriceChart(isDark),
                                      ),
                                    ),
                                  );
                                },
                              )
                            : SizedBox(
                                height: 250,
                                child: _buildPriceChart(isDark),
                              ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Key Statistics
                  Text(
                    'Key Statistics',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  OriginCard(
                    padding: const EdgeInsets.all(AppSpacing.cardPadding),
                    child: Column(
                      children: [
                        _buildStatRow('Open', '₦${NumberFormat('#,##0.00').format(_quote!.open)}', isDark),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: isDark
                              ? AppColors.darkBorder.withOpacity(0.2)
                              : AppColors.borderLight.withOpacity(0.5),
                        ),
                        _buildStatRow('High', '₦${NumberFormat('#,##0.00').format(_quote!.high)}', isDark),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: isDark
                              ? AppColors.darkBorder.withOpacity(0.2)
                              : AppColors.borderLight.withOpacity(0.5),
                        ),
                        _buildStatRow('Low', '₦${NumberFormat('#,##0.00').format(_quote!.low)}', isDark),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: isDark
                              ? AppColors.darkBorder.withOpacity(0.2)
                              : AppColors.borderLight.withOpacity(0.5),
                        ),
                        _buildStatRow('52-Wk High', '₦${NumberFormat('#,##0.00').format(_week52High ?? _quote!.currentPrice * 1.15)}', isDark),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: isDark
                              ? AppColors.darkBorder.withOpacity(0.2)
                              : AppColors.borderLight.withOpacity(0.5),
                        ),
                        _buildStatRow('Market Cap', '₦${NumberFormat('#,##0.00').format(_marketCap ?? _quote!.currentPrice * 1000000)}', isDark),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: isDark
                              ? AppColors.darkBorder.withOpacity(0.2)
                              : AppColors.borderLight.withOpacity(0.5),
                        ),
                        _buildStatRow('Volume', '${NumberFormat('#,##0').format(_volume ?? 1000000)}', isDark),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: isDark
                              ? AppColors.darkBorder.withOpacity(0.2)
                              : AppColors.borderLight.withOpacity(0.5),
                        ),
                        _buildStatRow('P/E Ratio', '${(_peRatio ?? 28.5).toStringAsFixed(1)}x', isDark),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: isDark
                              ? AppColors.darkBorder.withOpacity(0.2)
                              : AppColors.borderLight.withOpacity(0.5),
                        ),
                        _buildStatRow('52-Wk Low', '₦${NumberFormat('#,##0.00').format(_week52Low ?? _quote!.currentPrice * 0.78)}', isDark),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),

                  // About Section
                  Text(
                    'About',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OriginCard(
                    child: Text(
                      '${_quote!.name} is a leading company in its sector. This asset represents ownership in the company and provides exposure to its business performance and market movements.',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),

                  // News Section
                  Text(
                    'News',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _buildNewsItem(
                    '${_quote!.name} Q4 Earnings Beat Expectations',
                    'Reuters',
                    '5 min ago',
                    isDark,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _buildNewsItem(
                    'Analysts Upgrade ${_quote!.symbol} Stock Target Price',
                    'Bloomberg',
                    '1 hour ago',
                    isDark,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _buildNewsItem(
                    'New ${_quote!.name} Product Rumors Emerge',
                    'TechCrunch',
                    '3 hours ago',
                    isDark,
                  ),
                  const SizedBox(height: AppSpacing.xxl),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OriginButton(
                          text: 'Buy',
                          backgroundColor: AppColors.success,
                          textColor: Colors.white,
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => TradingScreen(
                                  initialSymbol: widget.symbol,
                                  initialType: TransactionType.buy,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: OriginButton(
                          text: 'Sell',
                          isOutlined: true,
                          backgroundColor: AppColors.error,
                          textColor: AppColors.error,
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => TradingScreen(
                                  initialSymbol: widget.symbol,
                                  initialType: TransactionType.sell,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<PricePoint> _getFilteredHistory() {
    if (_priceHistory.isEmpty) return [];
    
    final now = DateTime.now();
    Duration? lookback;
    
    switch (_selectedTimeframe) {
      case '1D':
        lookback = const Duration(days: 1);
        break;
      case '1W':
        lookback = const Duration(days: 7);
        break;
      case '1M':
        lookback = const Duration(days: 30);
        break;
      case '3M':
        lookback = const Duration(days: 90);
        break;
      case '1Y':
        lookback = const Duration(days: 365);
        break;
      case 'ALL':
      default:
        return _priceHistory;
    }
    
    final cutoffDate = now.subtract(lookback);
    return _priceHistory.where((point) => point.date.isAfter(cutoffDate)).toList();
  }

  Widget _buildPriceChart(bool isDark) {
    final filteredHistory = _getFilteredHistory();
    
    if (filteredHistory.isEmpty) {
      return Center(
        child: Text(
          'No price history available',
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      );
    }

    final minValue = filteredHistory.map((e) => e.price).reduce((a, b) => a < b ? a : b);
    final maxValue = filteredHistory.map((e) => e.price).reduce((a, b) => a > b ? a : b);
    final range = maxValue - minValue;
    final padding = range * 0.1;
    
    // Determine chart color based on price change
    final priceChange = _quote?.change ?? 0.0;
    final isPositive = priceChange >= 0;
    final chartColor = isPositive ? AppColors.success : AppColors.error;

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: _calculateNiceInterval(range, 5),
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: isDark
                  ? AppColors.darkBorder.withOpacity(0.1)
                  : AppColors.borderLight.withOpacity(0.5),
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: filteredHistory.length > 10
                  ? (filteredHistory.length / 3).round().toDouble()
                  : 1,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= 0 && value.toInt() < filteredHistory.length) {
                  final date = filteredHistory[value.toInt()].date;
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      DateFormat('MMM d').format(date),
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 50,
              interval: _calculateNiceInterval(range, 5),
              getTitlesWidget: (value, meta) {
                // Format Y-axis labels with proper precision
                final formattedValue = value >= 1000
                    ? NumberFormat('#,##0').format(value)
                    : NumberFormat('#,##0.00').format(value);
                return Padding(
                  padding: const EdgeInsets.only(right: 4.0),
                  child: Text(
                    '₦$formattedValue',
                    textAlign: TextAlign.right,
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(
            color: isDark
                ? AppColors.darkBorder.withOpacity(0.2)
                : AppColors.borderLight.withOpacity(0.3),
          ),
        ),
        minX: 0,
        maxX: (filteredHistory.length - 1).toDouble(),
        minY: minValue - padding,
        maxY: maxValue + padding,
        lineBarsData: [
          LineChartBarData(
            spots: filteredHistory.asMap().entries.map((entry) {
              return FlSpot(entry.key.toDouble(), entry.value.price);
            }).toList(),
            isCurved: true,
            color: chartColor,
            barWidth: 3.0,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: false,
              getDotPainter: (spot, percent, barData, index) {
                // Show dot on last point
                if (index == filteredHistory.length - 1) {
                  return FlDotCirclePainter(
                    radius: 4,
                    color: chartColor,
                    strokeWidth: 2,
                    strokeColor: isDark ? AppColors.darkBackground : AppColors.white,
                  );
                }
                return FlDotCirclePainter(radius: 0);
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  chartColor.withOpacity(0.25),
                  chartColor.withOpacity(0.05),
                  chartColor.withOpacity(0.0),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Calculate a nice interval for chart axes
  double _calculateNiceInterval(double range, int targetTicks) {
    if (range <= 0) return 1.0;
    
    final roughStep = range / targetTicks;
    final magnitude = (roughStep).toStringAsExponential().split('e')[1];
    final mag = magnitude.startsWith('-') ? -int.parse(magnitude.substring(1)) : int.parse(magnitude);
    final normalizedStep = roughStep / math.pow(10, mag);
    
    double niceStep;
    if (normalizedStep <= 1.0) {
      niceStep = 1.0;
    } else if (normalizedStep <= 2.0) {
      niceStep = 2.0;
    } else if (normalizedStep <= 5.0) {
      niceStep = 5.0;
    } else {
      niceStep = 10.0;
    }
    
    return niceStep * math.pow(10, mag);
  }

  Widget _buildNewsItem(String title, String source, String time, bool isDark) {
    return OriginCard(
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

class PricePoint {
  final DateTime date;
  final double price;

  PricePoint({required this.date, required this.price});
}

