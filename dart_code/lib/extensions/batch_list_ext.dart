// Owner: Member 2 (Language Features)
//
// Dart feature: EXTENSION METHODS on a generic type (Iterable<Batch>).
// `medicine.batches.totalQuantity` reads like a built-in property.

import '../models/batch.dart';

extension BatchList on Iterable<Batch> {
  /// All units, expired or not.
  int get totalQuantity => fold(0, (sum, b) => sum + b.quantity);

  /// Value of every unit at cost price.
  double get totalValue => fold(0.0, (sum, b) => sum + b.value);

  /// Batches that may still be sold on [today] and are not empty.
  Iterable<Batch> usableOn(DateTime today) => where((b) => !b.isEmpty && !b.isExpiredOn(today));

  /// Non-empty batches whose expiry date has passed.
  Iterable<Batch> expiredOn(DateTime today) => where((b) => !b.isEmpty && b.isExpiredOn(today));

  /// Units that may legally be dispensed on [today].
  int usableQuantity(DateTime today) => usableOn(today).totalQuantity;

  /// First-expiry-first-out order; ties broken by lot so the order is stable.
  List<Batch> sortedByExpiry() => toList()..sort(compareFefo);

  /// The batch that expires first, or null when there is none.
  Batch? get earliestExpiring {
    Batch? best;
    for (final b in this) {
      if (best == null || compareFefo(b, best) < 0) best = b;
    }
    return best;
  }
}

/// Comparator used everywhere batches are ordered (and mirrored in Java).
int compareFefo(Batch a, Batch b) {
  final byDate = a.expiry.compareTo(b.expiry);
  return byDate != 0 ? byDate : a.lot.compareTo(b.lot);
}
