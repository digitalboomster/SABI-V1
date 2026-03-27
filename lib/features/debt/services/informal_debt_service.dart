import 'package:flutter/foundation.dart';
import '../models/debt_item.dart';
import '../services/debt_storage_service.dart';

/// Informal Debt Service
/// Handles reminders, nudges, and reputation tracking for informal debts
class InformalDebtService {
  final DebtStorageService _storage = DebtStorageService();

  /// Get all informal debts
  Future<List<DebtItem>> getInformalDebts() async {
    final allDebts = await _storage.getDebts();
    return allDebts.where((d) => d.isInformal).toList();
  }

  /// Get debts that need reminders
  /// Returns debts that are due soon (within 7 days) and haven't been reminded in 3 days
  Future<List<DebtItem>> getDebtsNeedingReminders() async {
    final informalDebts = await getInformalDebts();
    final now = DateTime.now();
    final sevenDaysFromNow = now.add(const Duration(days: 7));

    return informalDebts.where((debt) {
      // Due within 7 days
      final isDueSoon = debt.dueDate.isBefore(sevenDaysFromNow) &&
          debt.dueDate.isAfter(now);
      
      // Not reminded in last 3 days
      final canRemind = debt.lastReminderSent == null ||
          debt.lastReminderSent!.isBefore(now.subtract(const Duration(days: 3)));

      return isDueSoon && canRemind && debt.currentBalance > 0;
    }).toList();
  }

  /// Get overdue informal debts
  Future<List<DebtItem>> getOverdueInformalDebts() async {
    final informalDebts = await getInformalDebts();
    return informalDebts.where((d) => d.isOverdue).toList();
  }

  /// Calculate reputation score (0-100)
  /// Based on payment history, timeliness, and relationship preservation
  Future<double> calculateReputationScore(String counterpartyName) async {
    final informalDebts = await getInformalDebts();
    final debtsToPerson = informalDebts
        .where((d) => d.counterpartyName == counterpartyName)
        .toList();

    if (debtsToPerson.isEmpty) return 100.0; // No debts = perfect reputation

    int onTimePayments = 0;
    int totalPayments = 0;
    int overdueCount = 0;

    for (final debt in debtsToPerson) {
      if (debt.currentBalance <= 0) {
        // Debt is paid off
        totalPayments++;
        if (!debt.isOverdue || debt.payoffDate != null) {
          onTimePayments++;
        }
      } else if (debt.isOverdue) {
        overdueCount++;
      }
    }

    // Base score from on-time payments
    double score = totalPayments > 0
        ? (onTimePayments / totalPayments) * 80.0
        : 50.0;

    // Penalty for overdue debts
    score -= (overdueCount * 10.0).clamp(0.0, 50.0);

    return score.clamp(0.0, 100.0);
  }

  /// Get gentle nudge message for a debt
  String getNudgeMessage(DebtItem debt) {
    if (debt.isOverdue) {
      return 'Hi ${debt.counterpartyName ?? "there"}, just a friendly reminder about the ₦${debt.currentBalance.toStringAsFixed(0)} I owe you. I\'m working on it!';
    } else if (debt.daysUntilDue <= 3) {
      return 'Hi ${debt.counterpartyName ?? "there"}, just wanted to confirm I\'ll have the ₦${debt.currentBalance.toStringAsFixed(0)} ready by ${debt.dueDate.day}/${debt.dueDate.month}. Thanks for your patience!';
    } else {
      return 'Hi ${debt.counterpartyName ?? "there"}, just keeping you updated - I\'m on track to pay the ₦${debt.currentBalance.toStringAsFixed(0)} by ${debt.dueDate.day}/${debt.dueDate.month}.';
    }
  }

  /// Mark reminder as sent
  Future<void> markReminderSent(DebtItem debt) async {
    final debts = await _storage.getDebts();
    final index = debts.indexWhere((d) => d.id == debt.id);
    if (index != -1) {
      debts[index] = debt.copyWith(lastReminderSent: DateTime.now());
      await _storage.saveDebts(debts);
    }
  }

  /// Get summary of informal debt relationships
  Future<Map<String, dynamic>> getRelationshipSummary() async {
    final informalDebts = await getInformalDebts();
    final relationships = <String, List<DebtItem>>{};

    for (final debt in informalDebts) {
      final key = debt.counterpartyName ?? 'Unknown';
      relationships.putIfAbsent(key, () => []).add(debt);
    }

    final summary = <String, dynamic>{
      'totalPeople': relationships.length,
      'totalAmount': informalDebts.fold<double>(
        0.0,
        (sum, d) => sum + d.currentBalance,
      ),
      'overdueCount': informalDebts.where((d) => d.isOverdue).length,
      'relationships': relationships.map((key, value) => MapEntry(
        key,
        {
          'totalDebt': value.fold<double>(
            0.0,
            (sum, d) => sum + d.currentBalance,
          ),
          'debtCount': value.length,
          'overdueCount': value.where((d) => d.isOverdue).length,
        },
      )),
    };

    return summary;
  }
}
