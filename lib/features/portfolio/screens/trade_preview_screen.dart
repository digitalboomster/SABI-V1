import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_card.dart';
import '../models/stock_quote.dart';
import '../models/transaction.dart';
import '../services/virtual_wallet_service.dart';
import 'order_receipt_screen.dart';

/// Trade preview (market order, paper trading)
class TradePreviewScreen extends StatefulWidget {
  final StockQuote quote;
  final TransactionType side;
  final int shares;

  const TradePreviewScreen({
    super.key,
    required this.quote,
    required this.side,
    required this.shares,
  });

  @override
  State<TradePreviewScreen> createState() => _TradePreviewScreenState();
}

class _TradePreviewScreenState extends State<TradePreviewScreen> {
  final _tradingService = ServiceLocator().tradingService;
  final _walletService = VirtualWalletService();

  bool _submitting = false;
  String? _error;
  double? _buyingPower;

  @override
  void initState() {
    super.initState();
    _loadBuyingPower();
  }

  Future<void> _loadBuyingPower() async {
    try {
      final w = await _walletService.getWallet();
      if (!mounted) return;
      setState(() => _buyingPower = w?.availableCash ?? 0.0);
    } catch (_) {
      // ignore
    }
  }

  Future<void> _confirm() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final isBuy = widget.side == TransactionType.buy;
      final result = isBuy
          ? await _tradingService.buyStock(widget.quote.symbol, widget.shares)
          : await _tradingService.sellStock(widget.quote.symbol, widget.shares);

      if (!mounted) return;

      if (!result.success || result.transaction == null) {
        setState(() {
          _submitting = false;
          _error = result.errorMessage ?? 'Trade failed.';
        });
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderReceiptScreen(
            orderId: result.transaction!.id,
            transaction: result.transaction!,
            newCashBalance: result.newCashBalance,
            newPortfolioValue: result.newPortfolioValue,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBuy = widget.side == TransactionType.buy;
    final total = widget.quote.currentPrice * widget.shares;
    final fmt = NumberFormat('#,##0.00');

    final after = (_buyingPower ?? 0) + (isBuy ? -total : total);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Preview',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.md),
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isBuy ? 'Buy order' : 'Sell order',
                      style: AppTypography.titleMedium.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _row(isDark, 'Symbol', widget.quote.symbol),
                    _row(isDark, 'Shares', '${widget.shares}'),
                    _row(isDark, 'Market price', '₦${fmt.format(widget.quote.currentPrice)}'),
                    _row(isDark, 'Estimated total', '₦${fmt.format(total)}'),
                    const SizedBox(height: AppSpacing.md),
                    _row(isDark, 'Buying power', '₦${fmt.format(_buyingPower ?? 0)}'),
                    _row(isDark, 'After trade', '₦${fmt.format(after)}'),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Quotes may be delayed. Market orders execute at the current simulated price.',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _error!,
                  style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              OriginButton(
                text: _submitting ? 'Submitting…' : 'Place order',
                icon: isBuy ? Icons.add : Icons.remove,
                onPressed: _submitting ? null : _confirm,
              ),
              const SizedBox(height: AppSpacing.md),
              OriginButton(
                text: 'Cancel',
                isOutlined: true,
                onPressed: _submitting ? null : () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(bool isDark, String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              k,
              style: AppTypography.bodySmall.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            v,
            style: AppTypography.bodyMedium.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

