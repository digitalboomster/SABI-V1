import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/savings_product.dart';
import '../services/savings_wallet_service.dart';

/// Round-Up Service
/// Transaction round-up engine for micro-saving
class RoundupService {
  final SavingsWalletService _savingsWallet = SavingsWalletService();

  /// Round-up configuration
  Future<RoundupConfig> getConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool('roundup_enabled') ?? false;
    final amount = prefs.getDouble('roundup_amount') ?? 100.0;
    final targetProductId = prefs.getString('roundup_target_product_id');
    final multiplier = prefs.getInt('roundup_multiplier') ?? 1;

    return RoundupConfig(
      enabled: enabled,
      roundupAmount: amount,
      targetProductId: targetProductId,
      multiplier: multiplier,
    );
  }

  /// Save round-up configuration
  Future<void> saveConfig(RoundupConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('roundup_enabled', config.enabled);
    await prefs.setDouble('roundup_amount', config.roundupAmount);
    if (config.targetProductId != null) {
      await prefs.setString('roundup_target_product_id', config.targetProductId!);
    }
    await prefs.setInt('roundup_multiplier', config.multiplier);
  }

  /// Calculate round-up for a transaction amount
  double calculateRoundup(double transactionAmount, RoundupConfig config) {
    if (!config.enabled) return 0.0;

    // Round up to nearest roundupAmount
    final rounded = (transactionAmount / config.roundupAmount).ceil() * config.roundupAmount;
    final roundup = (rounded - transactionAmount) * config.multiplier;

    return roundup.clamp(0.0, config.roundupAmount * 10); // Cap at 10x roundup amount
  }

  /// Process round-up for a transaction (would be called by transaction service)
  Future<void> processRoundup({
    required double transactionAmount,
    required String transactionId,
  }) async {
    try {
      final config = await getConfig();
      if (!config.enabled) return;

      final roundupAmount = calculateRoundup(transactionAmount, config);
      if (roundupAmount <= 0) return;

      // Deposit to target product
      if (config.targetProductId != null) {
        // TODO: Integrate with savings wallet service to deposit
        debugPrint('Round-up: ₦${roundupAmount.toStringAsFixed(0)} to product ${config.targetProductId}');
      }
    } catch (e) {
      debugPrint('⚠️ Failed to process round-up: $e');
    }
  }
}

/// Round-Up Configuration
class RoundupConfig {
  final bool enabled;
  final double roundupAmount; // Round to nearest (e.g., ₦100, ₦500)
  final String? targetProductId; // Which savings product to deposit to
  final int multiplier; // Multiply round-up (e.g., 2x, 3x)

  RoundupConfig({
    required this.enabled,
    required this.roundupAmount,
    this.targetProductId,
    this.multiplier = 1,
  });
}
