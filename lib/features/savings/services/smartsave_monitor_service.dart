import 'dart:async';
import 'package:flutter/foundation.dart';
import '../products/smartsave/smartsave_service.dart';
import '../products/flexisave/flexisave_service.dart';
import '../services/savings_wallet_service.dart';
import '../models/savings_product.dart';
import '../../budget/services/safe_to_spend_service.dart';
import '../../portfolio/services/virtual_wallet_service.dart';
import '../../../core/di/service_locator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// SmartSave Monitor Service
/// Continuously monitors wallet balance and triggers auto-save when safe
class SmartSaveMonitorService {
  final SmartSaveService _smartSaveService;
  final SavingsWalletService _savingsWallet;
  final SafeToSpendService _safeToSpendService;
  final VirtualWalletService _walletService;
  
  Timer? _monitorTimer;
  static const Duration _monitorInterval = Duration(hours: 6); // Check every 6 hours

  SmartSaveMonitorService({
    SmartSaveService? smartSaveService,
    SavingsWalletService? savingsWallet,
    SafeToSpendService? safeToSpendService,
    VirtualWalletService? walletService,
  })  :         _smartSaveService = smartSaveService ?? SmartSaveService(
          ServiceLocator().savingsWalletService,
          FlexiSaveService(ServiceLocator().savingsWalletService),
        ),
        _savingsWallet = savingsWallet ?? ServiceLocator().savingsWalletService,
        _safeToSpendService = safeToSpendService ?? SafeToSpendService(),
        _walletService = walletService ?? VirtualWalletService();

  /// Start continuous monitoring
  void startMonitoring() {
    if (_monitorTimer != null && _monitorTimer!.isActive) {
      debugPrint('SmartSaveMonitorService: Monitoring already active.');
      return;
    }

    debugPrint('SmartSaveMonitorService: Starting monitoring...');
    
    // Initial check
    _checkAndAutoSave();
    
    // Schedule periodic checks
    _monitorTimer = Timer.periodic(_monitorInterval, (_) {
      _checkAndAutoSave();
    });
  }

  /// Stop monitoring
  void stopMonitoring() {
    _monitorTimer?.cancel();
    _monitorTimer = null;
    debugPrint('SmartSaveMonitorService: Monitoring stopped.');
  }

  /// Check conditions and trigger auto-save if safe
  Future<void> _checkAndAutoSave() async {
    try {
      // Get current wallet balance
      final wallet = await _walletService.getOrCreateWallet();
      final flexiSaveBalance = wallet.availableCash;

      // Check if SmartSave is enabled
      final smartSaveProducts = await _savingsWallet.getProductsByType(
        SavingsProductType.smartsave,
      );
      
      if (smartSaveProducts.isEmpty) {
        debugPrint('SmartSaveMonitorService: SmartSave not set up, skipping.');
        return;
      }

      final smartSaveProduct = smartSaveProducts.first;
      // Check if SmartSave is active (would be stored in product metadata)
      final isActive = smartSaveProduct.metadata['isActive'] as bool? ?? false;
      if (!isActive) {
        debugPrint('SmartSaveMonitorService: SmartSave is disabled, skipping.');
        return;
      }

      // Get aggressiveness level
      final aggressivenessString = smartSaveProduct.metadata['aggressiveness'] as String? ?? 'medium';
      final aggressiveness = _parseAggressiveness(aggressivenessString);

      // Calculate safe-to-spend to determine surplus
      final safeToSpend = await _safeToSpendService.calculateSafeToSpend();
      final surplus = flexiSaveBalance - safeToSpend.safeToSpend;

      // Only auto-save if there's meaningful surplus (>₦5,000)
      if (surplus < 5000) {
        debugPrint('SmartSaveMonitorService: Insufficient surplus (₦${surplus.toStringAsFixed(0)}), skipping.');
        return;
      }

      // Check if it's safe to save using AI detection
      final recentTransactions = await _getRecentTransactions();
      final isSafe = await _smartSaveService.detectSafeToSaveWindow(
        currentBalance: flexiSaveBalance,
        recentTransactions: recentTransactions,
      );

      if (!isSafe) {
        debugPrint('SmartSaveMonitorService: AI detected unsafe window, skipping.');
        return;
      }

      // Execute auto-save
      debugPrint('SmartSaveMonitorService: Executing auto-save (surplus: ₦${surplus.toStringAsFixed(0)})');
      await _smartSaveService.autoSave(
        aggressiveness: aggressiveness,
        flexiSaveBalance: flexiSaveBalance,
      );

      debugPrint('SmartSaveMonitorService: Auto-save completed successfully.');
    } catch (e) {
      debugPrint('SmartSaveMonitorService: Error during check: $e');
    }
  }

  /// Get recent transactions for AI analysis
  Future<List<Map<String, dynamic>>> _getRecentTransactions() async {
    try {
      final allProducts = await _savingsWallet.getAllProducts();
      final allTransactions = <Map<String, dynamic>>[];

      for (final product in allProducts) {
        final transactions = await _savingsWallet.getProductTransactions(
          product.id,
          limit: 10,
        );
        allTransactions.addAll(transactions);
      }

      // Sort by timestamp and take most recent
      allTransactions.sort((a, b) {
        final aTime = a['timestamp'] as Timestamp?;
        final bTime = b['timestamp'] as Timestamp?;
        if (aTime == null || bTime == null) return 0;
        return bTime.compareTo(aTime);
      });

      return allTransactions.take(20).toList();
    } catch (e) {
      debugPrint('Error getting recent transactions: $e');
      return [];
    }
  }

  /// Parse aggressiveness from string
  SmartSaveAggressiveness _parseAggressiveness(String value) {
    switch (value.toLowerCase()) {
      case 'low':
        return SmartSaveAggressiveness.low;
      case 'high':
        return SmartSaveAggressiveness.high;
      default:
        return SmartSaveAggressiveness.medium;
    }
  }
}
