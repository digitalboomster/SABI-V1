import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/config/demo_flags.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/enhanced_card.dart';
import '../../../widgets/status_badge.dart' show StatusBadge, BadgePriority, BadgeSize;
import '../../../widgets/illustration_container.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/gradient_app_bar.dart';
import '../../portfolio/models/transaction.dart' as tx;
import '../../portfolio/screens/order_receipt_screen.dart';
import '../../portfolio/screens/trading_screen.dart';
import '../../portfolio/services/local_transaction_store.dart';

/// Activity Screen (Brokerage)
/// Shows the user's order history (paper trading).
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  Future<List<tx.Transaction>> _loadLocal() async {
    final store = LocalTransactionStore();
    return (await store.list(limit: 200)).map((t) => t as tx.Transaction).toList();
  }

  CollectionReference<Map<String, dynamic>> _txCollectionForUser(String uid) {
    return FirebaseFirestore.instance.collection('users').doc(uid).collection('transactions');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final uid = kOfflineDemoMvp ? '' : (FirebaseAuth.instance.currentUser?.uid ?? '');

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.neutral50,
      appBar: GradientAppBar(
        title: 'Activity',
        icon: Icons.receipt_long_rounded,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: uid.isEmpty
            ? FutureBuilder<List<tx.Transaction>>(
                future: _loadLocal(),
                builder: (context, snap) {
                  final local = snap.data ?? const <tx.Transaction>[];
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (local.isEmpty) return _buildEmptyState(context, isDark);
                  return _buildList(isDark, local);
                },
              )
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _txCollectionForUser(uid)
                    .orderBy('timestamp', descending: true)
                    .limit(100)
                    .snapshots(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    // Firestore unavailable: fall back to local activity
                    return FutureBuilder<List<tx.Transaction>>(
                      future: _loadLocal(),
                      builder: (context, localSnap) {
                        final local = localSnap.data ?? const <tx.Transaction>[];
                        if (localSnap.connectionState != ConnectionState.done) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (local.isNotEmpty) {
                          return _buildList(isDark, local);
                        }
                        return _buildError(isDark, 'Failed to load activity.');
                      },
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snap.data!.docs;
                  if (docs.isEmpty) {
                    return _buildEmptyState(context, isDark);
                  }

                  final formatter = NumberFormat('#,##0.00');
                  final parsed = <tx.Transaction>[];
                  for (final doc in docs) {
                    try {
                      parsed.add(tx.Transaction.fromFirestore(doc.data(), doc.id));
                    } catch (_) {}
                  }
                  return _buildList(isDark, parsed, formatter: formatter);
                },
              ),
      ),
    );
  }

  Widget _buildList(bool isDark, List<tx.Transaction> items, {NumberFormat? formatter}) {
    final fmt = formatter ?? NumberFormat('#,##0.00');
    return ListView.separated(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenPadding,
        vertical: AppSpacing.md,
      ),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, i) {
        final transaction = items[i];
        final isBuy = transaction.type == tx.TransactionType.buy;
        final side = isBuy ? 'Buy' : 'Sell';
        final sideColor = isBuy ? AppColors.success : AppColors.error;

        return EnhancedCard(
          elevated: true,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => OrderReceiptScreen(
                  orderId: transaction.id,
                  transaction: transaction,
                ),
              ),
            );
          },
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Row(
            children: [
              IllustrationContainer(
                icon: isBuy ? Icons.call_received_rounded : Icons.call_made_rounded,
                color: sideColor,
                size: 44,
                elevated: true,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          transaction.symbol,
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(
                          label: side,
                          priority: isBuy ? BadgePriority.success : BadgePriority.high,
                          size: BadgeSize.small,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${transaction.shares} shares • ₦${fmt.format(transaction.price)}',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₦${fmt.format(transaction.totalValue)}',
                    style: AppTypography.titleSmall.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('MMM d').format(transaction.timestamp),
                    style: AppTypography.bodySmall.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    return EmptyState.noTransactions(
      actionLabel: 'Start Trading',
      onAction: () {
        // Navigate to trading screen
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const TradingScreen(),
          ),
        );
      },
    );
  }

  Widget _buildError(bool isDark, String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IllustrationContainer(
              icon: Icons.error_outline,
              color: AppColors.error,
              size: 64,
              elevated: true,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              message,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

