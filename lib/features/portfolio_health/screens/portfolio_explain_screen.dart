import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/providers/portfolio_provider.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/health_score.dart';
import '../services/portfolio_explain_service.dart';
import '../../portfolio/screens/add_funds_screen.dart';
import '../../portfolio/screens/asset_details_screen.dart';
import '../../portfolio/screens/rebalance_center_screen.dart';
import '../../portfolio/screens/trading_screen.dart';
import '../../portfolio/models/transaction.dart';
import '../../discovery/screens/asset_discovery_screen.dart';
import '../../../widgets/coming_soon_screen.dart';
import '../../portfolio/services/virtual_wallet_service.dart';
import '../../portfolio/models/virtual_wallet.dart';

class PortfolioExplainScreen extends StatefulWidget {
  final PortfolioHealthScore score;

  const PortfolioExplainScreen({
    super.key,
    required this.score,
  });

  @override
  State<PortfolioExplainScreen> createState() => _PortfolioExplainScreenState();
}

class _PortfolioExplainScreenState extends State<PortfolioExplainScreen> {
  final _walletService = VirtualWalletService();
  VirtualWallet? _wallet;
  double? _recommendedTopUp;

  @override
  void initState() {
    super.initState();
    _loadWalletAndTopUp();
  }

  Future<void> _loadWalletAndTopUp() async {
    try {
      final w = await _walletService.getWallet();
      if (!mounted) return;
      setState(() {
        _wallet = w;
        _recommendedTopUp = _computeRecommendedTopUp(w);
      });
    } catch (_) {
      // ignore
    }
  }

  double? _computeRecommendedTopUp(VirtualWallet? w) {
    if (w == null) return null;
    final total = w.totalValue;
    if (total <= 0) return null;
    final targetMin = total * 0.05;
    final delta = (targetMin - w.availableCash);
    if (delta <= 0) return 0;
    // Round to a sensible number for UX
    final rounded = (delta / 1000).ceil() * 1000;
    return rounded.toDouble();
  }

  int? _suggestSharesToSellTo30Percent({
    required String symbol,
    required dynamic portfolio,
  }) {
    try {
      final upper = symbol.toUpperCase();
      dynamic holding;
      try {
        holding = portfolio.holdings.firstWhere(
          (h) => (h.symbol as String).toUpperCase() == upper,
        );
      } catch (_) {
        return null;
      }

      final totalAccountValue = (_wallet?.totalValue ?? (portfolio.totalValue as num).toDouble()).toDouble();
      if (totalAccountValue <= 0) return null;

      final holdingValue = (holding.totalValue as num).toDouble();
      final price = (holding.currentPrice as num).toDouble();
      final owned = (holding.shares as num).toInt();
      if (owned <= 0 || price <= 0) return null;

      const targetPct = 0.30;
      final targetValue = totalAccountValue * targetPct;
      final sellValue = holdingValue - targetValue;
      if (sellValue <= 0) return 0;

      final shares = (sellValue / price).ceil();
      if (shares <= 0) return 0;
      return shares.clamp(1, owned);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final portfolio = context.watch<PortfolioProvider>().currentPortfolio;

    if (portfolio == null) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Explain',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
            child: Center(
              child: Text(
                'No portfolio found to explain.',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    final explain = const PortfolioExplainService().build(
      portfolio: portfolio,
      health: widget.score,
    );

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Explain',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          children: [
            const SizedBox(height: AppSpacing.md),
            OriginCard(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    explain.headline,
                    style: AppTypography.headlineSmall.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    explain.narrative,
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OriginCard(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Strengths',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ...explain.strengths.map((s) => _bullet(isDark, s)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OriginCard(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Risks',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ...explain.risks.map((r) => _bullet(isDark, r)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OriginCard(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Next moves',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ...explain.actions.map((a) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _actionButton(context, isDark, a, portfolio),
                      )),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OriginCard(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Teachable moment',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    explain.teachableTitle,
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    explain.teachableBody,
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            OriginButton(
              text: 'Back to home',
              icon: Icons.home_rounded,
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            OriginButton(
              text: 'Done',
              isOutlined: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  Widget _bullet(bool isDark, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(BuildContext context, bool isDark, PortfolioExplainAction action, dynamic portfolio) {
    final title = action.title;
    final reduceSuggestion = (action.type == PortfolioExplainActionType.reduceConcentration && action.symbol != null)
        ? _suggestSharesToSellTo30Percent(symbol: action.symbol!, portfolio: portfolio)
        : null;

    final subtitle = (action.type == PortfolioExplainActionType.increaseLiquidity && _recommendedTopUp != null && _recommendedTopUp! > 0)
        ? '${action.subtitle} Suggested top‑up: ₦${_recommendedTopUp!.toStringAsFixed(0)}'
        : (action.type == PortfolioExplainActionType.reduceConcentration && reduceSuggestion != null)
            ? (reduceSuggestion == 0
                ? '${action.subtitle} You’re already ≤30%.'
                : '${action.subtitle} Suggested: sell ~${reduceSuggestion} shares to get under 30%.')
            : action.subtitle;

    IconData icon;
    switch (action.type) {
      case PortfolioExplainActionType.viewHolding:
        icon = Icons.show_chart_rounded;
        break;
      case PortfolioExplainActionType.reduceConcentration:
        icon = Icons.call_made_rounded;
        break;
      case PortfolioExplainActionType.increaseLiquidity:
        icon = Icons.account_balance_wallet_outlined;
        break;
      case PortfolioExplainActionType.rebalance:
        icon = Icons.tune_rounded;
        break;
      case PortfolioExplainActionType.addFunds:
        icon = Icons.add;
        break;
      case PortfolioExplainActionType.goDiscover:
        icon = Icons.search_rounded;
        break;
      case PortfolioExplainActionType.reviewMonthly:
        icon = Icons.calendar_month_rounded;
        break;
    }

    return OriginCard(
      onTap: () async {
        switch (action.type) {
          case PortfolioExplainActionType.viewHolding:
            if (action.symbol == null) return;
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => AssetDetailsScreen(symbol: action.symbol!)),
            );
            return;
          case PortfolioExplainActionType.reduceConcentration:
            if (action.symbol == null) return;
            final shares = reduceSuggestion != null && reduceSuggestion > 0 ? reduceSuggestion : null;
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => TradingScreen(
                  initialSymbol: action.symbol,
                  initialType: TransactionType.sell,
                  initialShares: shares,
                ),
              ),
            );
            return;
          case PortfolioExplainActionType.increaseLiquidity:
            // Liquidity buffer = buying power. In MVP, direct the user to funding.
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AddFundsScreen(
                  initialAmount: (_recommendedTopUp != null && _recommendedTopUp! > 0) ? _recommendedTopUp : null,
                ),
              ),
            );
            return;
          case PortfolioExplainActionType.rebalance:
            final reb = widget.score.metrics.rebalancingScore;
            final suggested = reb < 60 ? 3.0 : 5.0;
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => RebalanceCenterScreen(
                  entryReason: 'Rebalancing score is ${reb.toStringAsFixed(0)}. Reduce drift to match your target risk.',
                  suggestedDriftThreshold: suggested,
                ),
              ),
            );
            return;
          case PortfolioExplainActionType.addFunds:
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AddFundsScreen(
                  initialAmount: (_recommendedTopUp != null && _recommendedTopUp! > 0) ? _recommendedTopUp : null,
                ),
              ),
            );
            return;
          case PortfolioExplainActionType.goDiscover:
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AssetDiscoveryScreen()),
            );
            return;
          case PortfolioExplainActionType.reviewMonthly:
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ComingSoonScreen(
                  title: 'Monthly review',
                  description:
                      'Scheduled portfolio reviews are coming soon.\n\nFor now: check drift monthly, rebalance when needed, and keep contributions consistent.',
                ),
              ),
            );
            return;
        }
      },
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (isDark ? AppColors.brandMint : AppColors.brandPrimary).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              color: isDark ? AppColors.brandMint : AppColors.brandPrimary,
            ),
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
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(
            Icons.chevron_right_rounded,
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

