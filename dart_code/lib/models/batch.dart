// Owner: Member 2 (Language Features) — null-safe model class.

import '../errors/exceptions.dart';
import '../extensions/date_ext.dart';
import '../mixins/timestamped.dart';

/// One delivery of a medicine: its own lot number, expiry date, quantity,
/// unit cost and (optionally) the supplier it came from.
class Batch with Timestamped {
  /// Named parameters make the call site self-describing:
  ///   Batch(lot: 'A12', expiry: DateTime.utc(2027, 3, 31), qty: 100, costPrice: 1.2)
  Batch({
    required this.lot,
    required DateTime expiry,
    required int qty,
    required this.costPrice,
    this.supplier, // optional: String? defaults to null
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : expiry = expiry.dateOnly,
        _quantity = qty {
    if (lot.trim().isEmpty) {
      throw ArgumentError.value(lot, 'lot', 'must not be empty');
    }
    if (qty < 0) throw InvalidQuantityException(qty, 'cannot be negative');
    if (costPrice < 0) {
      throw InvalidQuantityException(costPrice, 'cost price cannot be negative');
    }
    initTimestamps(created: createdAt, updated: updatedAt);
  }

  /// FACTORY CONSTRUCTOR: builds a Batch from decoded JSON. A factory may
  /// validate and transform its input before calling a real constructor.
  factory Batch.fromJson(Map<String, Object?> json) {
    final ts = Timestamped.timestampsFromJson(json);
    return Batch(
      lot: json['lot'] as String,
      expiry: DateTime.parse(json['expiry'] as String),
      qty: (json['quantity'] as num).toInt(),
      costPrice: (json['costPrice'] as num).toDouble(),
      supplier: json['supplier'] as String?, // may be absent -> null
      createdAt: ts.created,
      updatedAt: ts.updated,
    );
  }

  final String lot;
  final DateTime expiry;
  final double costPrice;
  final String? supplier;

  int _quantity;
  int get quantity => _quantity;

  bool get isEmpty => _quantity == 0;

  /// Value of the units in this batch at cost price.
  double get value => _quantity * costPrice;

  /// Hot path (called for every batch on every dispense). [expiry] is
  /// already a UTC calendar date, so when [today] is one too a single
  /// comparison is enough; otherwise it is normalised first. Profiling showed
  /// that always going through `daysUntil` (two new DateTime objects per
  /// call) made the whole benchmark about 4x slower.
  bool isExpiredOn(DateTime today) => expiry.isBefore(
      today.isUtc && today.millisecondsSinceEpoch % _msPerDay == 0 ? today : today.dateOnly);

  static const _msPerDay = 24 * 60 * 60 * 1000;

  /// Removes up to [requested] units and returns how many were taken.
  int take(int requested) {
    if (requested <= 0) throw InvalidQuantityException(requested);
    final taken = requested < _quantity ? requested : _quantity;
    _quantity -= taken;
    touch();
    return taken;
  }

  /// Adds units to an existing lot (e.g. a second delivery of the same lot).
  void add(int units) {
    if (units <= 0) throw InvalidQuantityException(units);
    _quantity += units;
    touch();
  }

  /// Sets the quantity to zero and returns the units removed (write-off).
  int clear() {
    final removed = _quantity;
    _quantity = 0;
    touch();
    return removed;
  }

  Map<String, Object?> toJson() => {
        'lot': lot,
        'expiry': expiry.isoDate,
        'quantity': _quantity,
        'costPrice': costPrice,
        if (supplier != null) 'supplier': supplier,
        ...timestampsToJson(),
      };

  @override
  String toString() =>
      'Batch($lot, exp ${expiry.isoDate}, qty $_quantity${supplier == null ? '' : ', $supplier'})';
}
