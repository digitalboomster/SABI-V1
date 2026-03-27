/// Rebalance Event Model
/// Represents a single rebalancing operation with before/after state
class RebalanceEvent {
  final String id;
  final DateTime timestamp;
  final String reason;
  final List<RebalanceChange> changes;
  final Map<String, double> beforeAllocations; // Asset class -> percentage
  final Map<String, double> afterAllocations; // Asset class -> percentage
  final double totalValue;
  final bool wasAutoRebalance;

  RebalanceEvent({
    required this.id,
    required this.timestamp,
    required this.reason,
    required this.changes,
    required this.beforeAllocations,
    required this.afterAllocations,
    required this.totalValue,
    this.wasAutoRebalance = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'reason': reason,
      'changes': changes.map((c) => c.toMap()).toList(),
      'beforeAllocations': beforeAllocations,
      'afterAllocations': afterAllocations,
      'totalValue': totalValue,
      'wasAutoRebalance': wasAutoRebalance,
    };
  }

  factory RebalanceEvent.fromMap(Map<String, dynamic> map) {
    return RebalanceEvent(
      id: map['id'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      reason: map['reason'] as String,
      changes: (map['changes'] as List)
          .map((c) => RebalanceChange.fromMap(c as Map<String, dynamic>))
          .toList(),
      beforeAllocations: Map<String, double>.from(
        (map['beforeAllocations'] as Map).map(
          (k, v) => MapEntry(k as String, (v as num).toDouble()),
        ),
      ),
      afterAllocations: Map<String, double>.from(
        (map['afterAllocations'] as Map).map(
          (k, v) => MapEntry(k as String, (v as num).toDouble()),
        ),
      ),
      totalValue: (map['totalValue'] as num).toDouble(),
      wasAutoRebalance: map['wasAutoRebalance'] as bool? ?? false,
    );
  }
}

/// Rebalance Change
/// Represents a single trade executed during rebalancing
class RebalanceChange {
  final String fromAsset; // Asset class or symbol being sold
  final String toAsset; // Asset class or symbol being bought
  final double units; // Shares or units traded
  final String? symbol; // Specific symbol if applicable
  final double value; // Monetary value of the trade

  RebalanceChange({
    required this.fromAsset,
    required this.toAsset,
    required this.units,
    this.symbol,
    required this.value,
  });

  Map<String, dynamic> toMap() {
    return {
      'fromAsset': fromAsset,
      'toAsset': toAsset,
      'units': units,
      'symbol': symbol,
      'value': value,
    };
  }

  factory RebalanceChange.fromMap(Map<String, dynamic> map) {
    return RebalanceChange(
      fromAsset: map['fromAsset'] as String,
      toAsset: map['toAsset'] as String,
      units: (map['units'] as num).toDouble(),
      symbol: map['symbol'] as String?,
      value: (map['value'] as num).toDouble(),
    );
  }
}
