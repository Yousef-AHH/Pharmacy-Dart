// Owner: Member 2 (Language Features)

import '../mixins/timestamped.dart';

enum TransactionType { dispense, restock, writeOff }

/// A RECORD type alias: which lot a dispense took its units from.
typedef LotAllocation = ({String lot, int quantity});

/// A dispense, restock or write-off. The list of transactions is the usage
/// history that the reorder prediction reads.
class Transaction with Timestamped {
  Transaction({
    required this.medicineId,
    required this.type,
    required this.quantity,
    this.allocations = const [],
    this.value = 0,
    DateTime? timestamp,
  }) {
    initTimestamps(created: timestamp);
  }

  factory Transaction.fromJson(Map<String, Object?> json) => Transaction(
        medicineId: json['medicineId'] as String,
        type: TransactionType.values.byName(json['type'] as String),
        quantity: (json['quantity'] as num).toInt(),
        value: (json['value'] as num?)?.toDouble() ?? 0,
        allocations: [
          for (final a in (json['allocations'] as List<Object?>? ?? const []))
            if (a case {'lot': final String lot, 'quantity': final num q})
              (lot: lot, quantity: q.toInt()),
        ],
        timestamp: DateTime.parse(json['timestamp'] as String),
      );

  final String medicineId;
  final TransactionType type;
  final int quantity;

  /// Lots touched by this transaction (dispense: one entry per batch used).
  final List<LotAllocation> allocations;

  /// Money involved at cost price (used for write-off losses).
  final double value;

  /// The moment the transaction happened (provided by the mixin).
  DateTime get timestamp => createdAt;

  Map<String, Object?> toJson() => {
        'medicineId': medicineId,
        'type': type.name,
        'quantity': quantity,
        if (allocations.isNotEmpty)
          'allocations': [
            for (final (:lot, :quantity) in allocations) {'lot': lot, 'quantity': quantity},
          ],
        if (value != 0) 'value': value,
        'timestamp': timestamp.toIso8601String(),
      };
}
