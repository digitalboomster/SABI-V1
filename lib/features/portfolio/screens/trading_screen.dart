import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/services/market_data_service.dart';
import '../../../widgets/origin_input_field.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/enhanced_card.dart';
import '../../../widgets/illustration_container.dart';
import '../models/transaction.dart';
import '../models/stock_quote.dart';
import 'trade_preview_screen.dart';
import '../../behavioral_intervention/services/intervention_service.dart';
import '../../behavioral_intervention/models/intervention.dart';
import '../../risk_profiling/services/risk_profile_repository.dart';
import '../../../core/providers/portfolio_provider.dart';
import '../../navigation/main_navigation.dart';
import 'package:provider/provider.dart';

/// Trading Screen - Buy/Sell stocks interface
class TradingScreen extends StatefulWidget {
  final String? initialSymbol;
  final TransactionType? initialType;
  final int? initialShares;

  const TradingScreen({
    super.key,
    this.initialSymbol,
    this.initialType,
    this.initialShares,
  });

  @override
  State<TradingScreen> createState() => _TradingScreenState();
}

class _TradingScreenState extends State<TradingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _symbolController = TextEditingController();
  final _sharesController = TextEditingController();
  final _marketData = ServiceLocator().marketDataService;
  final _interventionService = InterventionService();
  final _riskProfileRepository = RiskProfileRepository();

  TransactionType _transactionType = TransactionType.buy;
  StockQuote? _currentQuote;
  bool _isLoading = false;
  bool _isSearching = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.initialSymbol != null) {
      _symbolController.text = widget.initialSymbol!;
      _loadQuote(widget.initialSymbol!);
    }
    if (widget.initialType != null) {
      _transactionType = widget.initialType!;
    }
    if (widget.initialShares != null && widget.initialShares! > 0) {
      _sharesController.text = widget.initialShares!.toString();
    }
  }

  @override
  void dispose() {
    _symbolController.dispose();
    _sharesController.dispose();
    super.dispose();
  }

  Future<void> _loadQuote(String symbol) async {
    if (symbol.isEmpty) return;

    setState(() {
      _isSearching = true;
      _errorMessage = null;
    });

    try {
      final quote = await _marketData.getQuote(symbol);
      setState(() {
        _currentQuote = quote;
        _isSearching = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load quote: ${e.toString()}';
        _isSearching = false;
        _currentQuote = null;
      });
    }
  }

  Future<void> _executeTrade() async {
    // Deprecated: trading now uses Review → Preview → Place order.
    await _reviewOrder();
  }

  Future<void> _reviewOrder() async {
    if (!_formKey.currentState!.validate()) return;
    if (_currentQuote == null) {
      setState(() => _errorMessage = 'Please search for a stock first');
      return;
    }

    setState(() {
      _errorMessage = null;
    });

    try {
      final shares = int.parse(_sharesController.text);
      final sellAmount = _currentQuote!.currentPrice * shares;

      // Check for panic sell intervention (only for sell orders)
      if (_transactionType == TransactionType.sell) {
        final portfolioProvider = Provider.of<PortfolioProvider>(context, listen: false);
        final portfolio = portfolioProvider.currentPortfolio;
        final riskProfile = await _riskProfileRepository.getCurrentRiskProfile();

        if (portfolio != null && riskProfile != null) {
          // Detect panic sell
          final intervention = await _interventionService.detectPanicSell(
            userId: '', // Will be set from auth provider
            riskProfile: riskProfile,
            portfolio: portfolio,
            attemptedSellAmount: sellAmount,
            symbol: _currentQuote!.symbol,
          );

          if (intervention != null) {
            // Check if cooling-off period is required
            final requiresCoolingOff = _interventionService.requiresCoolingOffPeriod(
              sellAmount: sellAmount,
              portfolioValue: portfolio.totalValue,
              drawdownPercentage: 0.0, // Would calculate from portfolio history
            );

            if (requiresCoolingOff) {
              final coolingOffDuration = _interventionService.getCoolingOffDuration(
                sellAmount: sellAmount,
                portfolioValue: portfolio.totalValue,
                drawdownPercentage: 0.0,
              );

              // Show intervention dialog with cooling-off period
              final proceed = await _showInterventionDialog(
                intervention,
                coolingOffDuration,
                isDark: Theme.of(context).brightness == Brightness.dark,
              );

              if (!proceed) {
                setState(() {
                });
                return; // User cancelled
              }
            } else {
              // Show intervention message but allow proceed
              final proceed = await _showInterventionDialog(
                intervention,
                null,
                isDark: Theme.of(context).brightness == Brightness.dark,
              );

              if (!proceed) {
                setState(() {
                });
                return; // User cancelled
              }
            }
          }
        }
      }

      // Route to Preview (canonical brokerage flow)
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TradePreviewScreen(
            quote: _currentQuote!,
            side: _transactionType,
            shares: shares,
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: ${e.toString()}';
      });
    }
  }

  Future<bool> _showInterventionDialog(
    Intervention intervention,
    Duration? coolingOffDuration, {
    required bool isDark,
  }) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.white,
        title: Row(
          children: [
            Icon(
              Icons.psychology,
              color: AppColors.gold,
              size: 24,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                intervention.title,
                style: AppTypography.titleMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                intervention.message,
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                intervention.recommendation,
                style: AppTypography.bodySmall.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              if (coolingOffDuration != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.schedule,
                        color: AppColors.gold,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Cooling-off period: ${coolingOffDuration.inHours} hours. You can proceed after this period.',
                          style: AppTypography.bodySmall.copyWith(
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancel',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ),
          if (coolingOffDuration == null)
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                'Proceed Anyway',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral50,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: Navigator.of(context).canPop()
            ? Container(
                margin: const EdgeInsets.only(left: AppSpacing.xs),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurface
                      : AppColors.neutral100,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                  onPressed: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    } else {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => const MainNavigation(initialIndex: 2),
                        ),
                      );
                    }
                  },
                ),
              )
            : null,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.brandAmber, AppColors.brandLilac],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brandAmber.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.swap_horiz_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Trade',
              style: AppTypography.titleLarge.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.lg),

                // Transaction Type Toggle (Visual Pills)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurfaceElevated : AppColors.neutral100,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildTypeButton(
                          TransactionType.buy,
                          'Buy',
                          Icons.trending_up,
                          AppColors.success,
                          isDark,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _buildTypeButton(
                          TransactionType.sell,
                          'Sell',
                          Icons.trending_down,
                          AppColors.error,
                          isDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),

                // Stock Search
                OriginInputField(
                  label: 'Stock Symbol',
                  hint: 'e.g. DANGCEM, GTCO, AAPL',
                  controller: _symbolController,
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
                      : _symbolController.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.refresh,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.neutral500,
                              ),
                              onPressed: () {
                                if (_symbolController.text.isNotEmpty) {
                                  _loadQuote(_symbolController.text.toUpperCase());
                                }
                              },
                            )
                          : null,
                  textCapitalization: TextCapitalization.characters,
                  onSubmitted: (value) {
                    if (value.isNotEmpty) {
                      _loadQuote(value.toUpperCase());
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.lg),

                // Current Quote Display (Gradient Hero Card)
                if (_currentQuote != null) ...[
                  _buildQuoteCard(_currentQuote!, isDark),
                  const SizedBox(height: AppSpacing.lg),
                ],

                // Shares Input
                OriginInputField(
                  label: 'Shares',
                  hint: 'Enter quantity',
                  controller: _sharesController,
                  prefixIcon: Icon(
                    Icons.numbers,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.neutral500,
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter number of shares';
                    }
                    final shares = int.tryParse(value);
                    if (shares == null || shares <= 0) {
                      return 'Please enter a valid number of shares';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),

                // Estimated Cost/Value (Visual Card)
                if (_currentQuote != null && _sharesController.text.isNotEmpty)
                  _buildEstimatedValue(isDark),

                // Error Message
                if (_errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  EnhancedCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    backgroundColor: AppColors.error.withOpacity(0.1),
                    child: Row(
                      children: [
                        IllustrationContainer(
                          icon: Icons.error_outline,
                          color: AppColors.error,
                          size: 32,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.error,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.xl),

                // Execute Button (Gradient)
                OriginButton(
                  text: _transactionType == TransactionType.buy ? 'Buy Stock' : 'Sell Stock',
                  icon: _transactionType == TransactionType.buy ? Icons.add_shopping_cart : Icons.sell,
                  onPressed: _isLoading ? null : _executeTrade,
                  isLoading: _isLoading,
                  backgroundColor: _transactionType == TransactionType.buy
                      ? AppColors.success
                      : AppColors.error,
                  textColor: AppColors.neutral0,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeButton(
    TransactionType type,
    String label,
    IconData icon,
    Color color,
    bool isDark,
  ) {
    final isSelected = _transactionType == type;
    return GestureDetector(
      onTap: () {
        setState(() {
          _transactionType = type;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected
              ? color
              : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                    spreadRadius: 1,
                  ),
                  BoxShadow(
                    color: color.withOpacity(0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected
                  ? AppColors.neutral0
                  : (isDark ? AppColors.darkTextSecondary : AppColors.neutral500),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.labelLarge.copyWith(
                color: isSelected
                    ? AppColors.neutral0
                    : (isDark ? AppColors.darkTextSecondary : AppColors.neutral500),
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuoteCard(StockQuote quote, bool isDark) {
    final isPositive = quote.change >= 0;
    final gradientColors = isPositive
        ? [AppColors.success.withOpacity(0.9), AppColors.brandMint.withOpacity(0.7)]
        : [AppColors.error.withOpacity(0.9), AppColors.brandCoral.withOpacity(0.7)];
    
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.cardBorderRadius),
        boxShadow: [
          BoxShadow(
            color: (isPositive ? AppColors.success : AppColors.error).withOpacity(0.4),
            blurRadius: 24,
            offset: const Offset(0, 12),
            spreadRadius: 2,
          ),
          BoxShadow(
            color: (isPositive ? AppColors.success : AppColors.error).withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quote.symbol,
                    style: AppTypography.labelMedium.copyWith(
                      color: Colors.white.withOpacity(0.9),
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    quote.name,
                    style: AppTypography.titleMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositive ? Icons.trending_up : Icons.trending_down,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '${isPositive ? '+' : ''}${quote.changePercent.toStringAsFixed(2)}%',
                      style: AppTypography.labelSmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            '₦${NumberFormat('#,##0.00').format(quote.currentPrice)}',
            style: AppTypography.displaySmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${isPositive ? '+' : ''}₦${NumberFormat('#,##0.00').format(quote.change)} today',
            style: AppTypography.bodyMedium.copyWith(
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEstimatedValue(bool isDark) {
    final shares = int.tryParse(_sharesController.text) ?? 0;
    if (shares <= 0 || _currentQuote == null) return const SizedBox.shrink();

    final totalValue = shares * _currentQuote!.currentPrice;
    final isBuy = _transactionType == TransactionType.buy;
    
    return EnhancedCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      elevated: true,
      gradient: LinearGradient(
        colors: [
          (isBuy ? AppColors.success : AppColors.error).withOpacity(0.1),
          (isBuy ? AppColors.success : AppColors.error).withOpacity(0.05),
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
                icon: isBuy ? Icons.shopping_cart : Icons.sell,
                color: isBuy ? AppColors.success : AppColors.error,
                size: 44,
                elevated: true,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isBuy ? 'Estimated Cost' : 'Estimated Value',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.neutral500,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '₦${NumberFormat('#,##0.00').format(totalValue)}',
                      style: AppTypography.headlineSmall.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.neutral900,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showSettlementPreview(Transaction transaction, int shares) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final expectedSettlement = transaction.timestamp.add(const Duration(days: 1)); // T+1

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.white,
        title: Text(
          'Trade Submitted',
          style: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Badge
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.schedule,
                    size: 16,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'Pending Settlement',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            
            // Trade Details
            _buildSettlementRow('Symbol', transaction.symbol, isDark),
            _buildSettlementRow('Shares', shares.toString(), isDark),
            _buildSettlementRow('Price', '₦${NumberFormat('#,##0.00').format(transaction.price)}', isDark),
            _buildSettlementRow('Total', '₦${NumberFormat('#,##0.00').format(transaction.totalValue)}', isDark),
            
            const Divider(height: AppSpacing.lg),
            
            // Settlement Info
            Text(
              'Settlement',
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Expected settlement: ${DateFormat('MMM dd, yyyy • hh:mm a').format(expectedSettlement)}',
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Settlement delay: T+1 (1 business day)',
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(true); // Return to previous screen
            },
            child: Text(
              'View Transaction History',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.gold,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(true); // Return to previous screen
            },
            child: Text(
              'Done',
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettlementRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

