import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../services/savings_wallet_service.dart';
import '../../models/savings_product.dart';
import '../flexisave/flexisave_service.dart';

/// Challenge Save Service - Gamified Savings
/// Streak tracking, badges, challenges
class ChallengeSaveService {
  final SavingsWalletService _walletService;
  final FlexiSaveService _flexiSave;

  ChallengeSaveService(this._walletService, this._flexiSave);

  /// Get or create Challenge account
  Future<ChallengeSaveProduct> getOrCreateAccount() async {
    final products = await _walletService.getProductsByType(
      SavingsProductType.challenge,
    );

    if (products.isNotEmpty) {
      return products.first as ChallengeSaveProduct;
    }

    final account = ChallengeSaveProduct(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '',
      balance: 0.0,
      createdAt: DateTime.now(),
      metadata: {},
    );

    await _walletService.createProduct(account);
    return account;
  }

  /// Start a challenge
  Future<void> startChallenge(Challenge challenge) async {
    final account = await getOrCreateAccount();
    // Update metadata by recreating product with new metadata
    final updatedMetadata = Map<String, dynamic>.from(account.metadata);
    updatedMetadata.addAll({
      'activeChallengeId': challenge.id,
      'challengeName': challenge.name,
      'challengeStartDate': DateTime.now().toIso8601String(),
      'targetAmount': challenge.targetAmount,
      'durationDays': challenge.durationDays,
      'dailyAmount': challenge.dailyAmount,
    });
    final updatedAccount = ChallengeSaveProduct(
      id: account.id,
      userId: account.userId,
      balance: account.balance,
      createdAt: account.createdAt,
      metadata: updatedMetadata,
    );
    // Update by creating again (will overwrite)
    await _walletService.createProduct(updatedAccount);
  }

  /// Get active challenge
  Future<Challenge?> getActiveChallenge() async {
    final account = await getOrCreateAccount();
    final challengeId = account.metadata['activeChallengeId'] as String?;
    if (challengeId == null) return null;
    
    final challenges = getAvailableChallenges();
    return challenges.firstWhere(
      (c) => c.id == challengeId,
      orElse: () => challenges.first,
    );
  }

  /// Record daily contribution
  Future<void> recordContribution(double amount) async {
    final account = await getOrCreateAccount();
    await _walletService.depositToProduct(
      account.id,
      amount,
      intent: 'Challenge contribution',
    );
  }

  /// Get current streak
  Future<int> getCurrentStreak() async {
    final account = await getOrCreateAccount();
    final transactions = await _walletService.getProductTransactions(account.id, limit: 100);
    
    // Calculate consecutive days with contributions
    int streak = 0;
    DateTime? lastDate;
    
    for (final transaction in transactions) {
      if (transaction['type'] == 'deposit') {
        final date = (transaction['timestamp'] as Timestamp).toDate();
        final today = DateTime.now();
        final daysDiff = today.difference(date).inDays;
        
        if (lastDate == null || daysDiff == streak + 1) {
          streak++;
          lastDate = date;
        } else {
          break;
        }
      }
    }
    
    return streak;
  }

  /// Get available challenges
  List<Challenge> getAvailableChallenges() {
    return [
      Challenge(
        id: '30_day_1k',
        name: '30-Day ₦1,000 Challenge',
        description: 'Save ₦1,000 every day for 30 days',
        targetAmount: 30000,
        durationDays: 30,
        dailyAmount: 1000,
        icon: '🔥',
      ),
      Challenge(
        id: 'no_spend_weekend',
        name: 'No-Spend Weekend',
        description: 'No spending on weekends',
        targetAmount: 0,
        durationDays: 2,
        dailyAmount: 0,
        icon: '💪',
      ),
      Challenge(
        id: 'weekly_5k',
        name: 'Weekly ₦5,000',
        description: 'Save ₦5,000 every week',
        targetAmount: 20000,
        durationDays: 28,
        dailyAmount: 0,
        icon: '📈',
      ),
    ];
  }

  /// Get badges earned
  Future<List<Badge>> getBadges() async {
    final streak = await getCurrentStreak();
    final account = await getOrCreateAccount();
    final badges = <Badge>[];

    if (streak >= 7) {
      badges.add(Badge(name: 'Week Warrior', icon: '🏅', description: '7-day streak'));
    }
    if (streak >= 30) {
      badges.add(Badge(name: 'Month Master', icon: '👑', description: '30-day streak'));
    }
    if (account.balance >= 100000) {
      badges.add(Badge(name: 'Centurion', icon: '💯', description: 'Saved ₦100k'));
    }

    return badges;
  }
}

class Challenge {
  final String id;
  final String name;
  final String description;
  final double targetAmount;
  final int durationDays;
  final double dailyAmount;
  final String icon;

  Challenge({
    required this.id,
    required this.name,
    required this.description,
    required this.targetAmount,
    required this.durationDays,
    required this.dailyAmount,
    required this.icon,
  });
}

class Badge {
  final String name;
  final String icon;
  final String description;

  Badge({
    required this.name,
    required this.icon,
    required this.description,
  });
}

