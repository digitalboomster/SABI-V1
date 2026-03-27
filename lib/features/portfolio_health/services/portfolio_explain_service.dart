import 'dart:math' as math;
import '../../portfolio/models/portfolio_holding.dart' show PortfolioSummary, PortfolioHolding;
import '../models/health_score.dart';

/// Deterministic explanation engine for "Explain my portfolio".
/// No network calls; built to be crisp, honest, and actionable.
class PortfolioExplainService {
  const PortfolioExplainService();

  PortfolioExplanation build({
    required PortfolioSummary portfolio,
    required PortfolioHealthScore health,
  }) {
    final holdings = List<PortfolioHolding>.from(portfolio.holdings);
    holdings.sort((a, b) => b.totalValue.compareTo(a.totalValue));

    final top = holdings.isNotEmpty ? holdings.first : null;
    final topConcentration = top?.allocation ?? 0.0;

    final hasHighConcentration = topConcentration >= 35;
    final hasLowLiquidity = health.metrics.liquidityScore < 60;
    final hasHighVolatility = health.metrics.volatilityScore < 60;
    final needsRebalance = health.metrics.rebalancingScore < 75;

    final strengths = <String>[];
    final risks = <String>[];
    final actions = <PortfolioExplainAction>[];

    // Strengths
    if (health.metrics.diversificationScore >= 80) {
      strengths.add('Diversification is strong — your exposure is spread instead of concentrated.');
    } else if (health.metrics.diversificationScore >= 65) {
      strengths.add('Diversification is decent — you’re not overly dependent on one position.');
    }

    if (health.metrics.riskAlignmentScore >= 80) {
      strengths.add('Risk alignment looks solid — the portfolio matches the target risk profile.');
    }

    // Risks
    if (hasHighConcentration && top != null) {
      risks.add('You’re concentrated in ${top.symbol} (~${topConcentration.toStringAsFixed(0)}%). One move can dominate your outcome.');
    } else if (top != null && topConcentration >= 25) {
      risks.add('Top holding ${top.symbol} is meaningful (~${topConcentration.toStringAsFixed(0)}%). Keep an eye on drift.');
    }

    if (hasLowLiquidity) {
      risks.add('Liquidity buffer is thin. That increases the chance you’ll sell at the wrong time.');
    }

    if (hasHighVolatility) {
      risks.add('Volatility is elevated. Expect bigger drawdowns — you need conviction and time.');
    }

    if (needsRebalance) {
      risks.add('Rebalance drift is building. Your actual allocation is moving away from the target.');
    }

    // Actions (ranked)
    if (hasLowLiquidity) {
      actions.add(
        const PortfolioExplainAction(
          type: PortfolioExplainActionType.increaseLiquidity,
          title: 'Raise your liquidity buffer',
          subtitle: 'Aim for 5–15% buying power before adding risk.',
        ),
      );
    }
    if (hasHighConcentration && top != null) {
      actions.add(
        PortfolioExplainAction(
          type: PortfolioExplainActionType.reduceConcentration,
          title: 'Reduce concentration in ${top.symbol}',
          subtitle: 'Trim or add counter-weights until no holding dominates.',
          symbol: top.symbol,
        ),
      );
    }
    if (needsRebalance) {
      actions.add(
        const PortfolioExplainAction(
          type: PortfolioExplainActionType.rebalance,
          title: 'Rebalance back to target',
          subtitle: 'Start with the biggest drift to reduce risk creep.',
        ),
      );
    }
    if (actions.isEmpty) {
      actions.add(
        const PortfolioExplainAction(
          type: PortfolioExplainActionType.reviewMonthly,
          title: 'Set a monthly review',
          subtitle: 'Check drift and contributions once a month.',
        ),
      );
    }

    // Always offer a direct handle to the top holding if we have one.
    if (top != null) {
      actions.insert(
        0,
        PortfolioExplainAction(
          type: PortfolioExplainActionType.viewHolding,
          title: 'View ${top.symbol}',
          subtitle: 'Open the asset and review price, stats, and trade.',
          symbol: top.symbol,
        ),
      );
    } else {
      actions.add(
        const PortfolioExplainAction(
          type: PortfolioExplainActionType.goDiscover,
          title: 'Discover stocks & ETFs',
          subtitle: 'Browse the universe and build your watchlist.',
        ),
      );
    }

    // Teachable moment (single concept)
    final teachable = _teachableMoment(
      health: health,
      topConcentration: topConcentration,
    );

    final headline = _headlineFor(health);
    final narrative = _narrative(
      portfolio: portfolio,
      health: health,
      top: top,
      hasHighConcentration: hasHighConcentration,
      hasLowLiquidity: hasLowLiquidity,
      hasHighVolatility: hasHighVolatility,
    );

    return PortfolioExplanation(
      headline: headline,
      narrative: narrative,
      strengths: strengths.take(3).toList(),
      risks: risks.take(3).toList(),
      actions: actions.take(4).toList(),
      teachableTitle: teachable.title,
      teachableBody: teachable.body,
    );
  }

  String _headlineFor(PortfolioHealthScore health) {
    final s = health.overallScore;
    if (s >= 85) return 'Healthy, resilient structure.';
    if (s >= 70) return 'Strong base — a few optimizations.';
    if (s >= 55) return 'Investable, but fragile in places.';
    return 'High risk of regret without changes.';
  }

  String _narrative({
    required PortfolioSummary portfolio,
    required PortfolioHealthScore health,
    required PortfolioHolding? top,
    required bool hasHighConcentration,
    required bool hasLowLiquidity,
    required bool hasHighVolatility,
  }) {
    final parts = <String>[];

    parts.add(
      'Your portfolio health is ${health.overallScore.toStringAsFixed(0)}/100 (${health.status}). '
      'That score summarizes diversification, drift, volatility, liquidity, and alignment — not just performance.',
    );

    if (top != null) {
      final topPct = top.allocation.toStringAsFixed(0);
      parts.add(
        hasHighConcentration
            ? 'Right now, ${top.symbol} is doing too much of the work (~$topPct%). That’s power when it goes up — and pain when it doesn’t.'
            : 'Your largest position is ${top.symbol} (~$topPct%). That’s normal — just keep drift controlled.',
      );
    }

    if (hasLowLiquidity) {
      parts.add('Liquidity is the weak point. Without a buffer, you’re forced to sell risk when life happens.');
    } else if (hasHighVolatility) {
      parts.add('Volatility is the pressure test. If you can’t hold through drawdowns, you don’t own the strategy — it owns you.');
    } else {
      parts.add('The structure is coherent. The goal now is consistency: contributions, controlled drift, and disciplined rebalancing.');
    }

    // Keep it tight: 2–3 paragraphs max worth of content, but as one string.
    return parts.join('\n\n');
  }

  _Teachable _teachableMoment({
    required PortfolioHealthScore health,
    required double topConcentration,
  }) {
    // Pick one teaching based on the weakest signal.
    final liquidity = health.metrics.liquidityScore;
    final vol = health.metrics.volatilityScore;
    final reb = health.metrics.rebalancingScore;

    // Lowest score drives the teachable moment.
    final minScore = math.min(liquidity, math.min(vol, reb));

    if (minScore == liquidity) {
      return const _Teachable(
        title: 'Liquidity is not “dead money.”',
        body: 'A small cash buffer reduces forced selling. In practice, it can improve long-term returns by preventing panic exits.',
      );
    }
    if (minScore == reb) {
      return const _Teachable(
        title: 'Rebalancing is risk control, not trading.',
        body: 'You rebalance to keep your risk profile stable. The goal is to reduce drift — not to predict markets.',
      );
    }
    if (topConcentration >= 35) {
      return const _Teachable(
        title: 'Concentration multiplies outcomes.',
        body: 'A concentrated portfolio can outperform — or implode. If one position dominates, your “strategy” becomes a single bet.',
      );
    }
    return const _Teachable(
      title: 'Volatility is the price of admission.',
      body: 'If you want equity-like returns, you accept drawdowns. The solution is sizing + time horizon, not constant reacting.',
    );
  }
}

class PortfolioExplanation {
  final String headline;
  final String narrative;
  final List<String> strengths;
  final List<String> risks;
  final List<PortfolioExplainAction> actions;
  final String teachableTitle;
  final String teachableBody;

  const PortfolioExplanation({
    required this.headline,
    required this.narrative,
    required this.strengths,
    required this.risks,
    required this.actions,
    required this.teachableTitle,
    required this.teachableBody,
  });
}

class _Teachable {
  final String title;
  final String body;
  const _Teachable({required this.title, required this.body});
}

enum PortfolioExplainActionType {
  viewHolding,
  reduceConcentration,
  increaseLiquidity,
  rebalance,
  addFunds,
  goDiscover,
  reviewMonthly,
}

class PortfolioExplainAction {
  final PortfolioExplainActionType type;
  final String title;
  final String subtitle;
  final String? symbol;

  const PortfolioExplainAction({
    required this.type,
    required this.title,
    required this.subtitle,
    this.symbol,
  });
}
