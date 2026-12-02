// Owner: Member 2 (Language Features)
//
// Dart feature: SEALED CLASSES + EXHAUSTIVE SWITCH.
// `sealed` means every subtype of StockStatus is declared in this file, so
// the compiler knows the complete list. Any `switch` on a StockStatus that
// forgets a case is a compile-time error, not a runtime surprise.

import '../extensions/batch_list_ext.dart';
import '../extensions/date_ext.dart';
import 'batch.dart';

sealed class StockStatus {
  const StockStatus();
}

/// Enough usable stock and nothing close to expiry.
final class InStock extends StockStatus {
  const InStock(this.quantity);
  final int quantity;
}

/// Usable stock at or below the medicine's reorder level.
final class LowStock extends StockStatus {
  const LowStock(this.remaining, {required this.reorderLevel});
  final int remaining;
  final int reorderLevel;
}

/// A batch on the shelf expires within the warning window.
final class ExpiringSoon extends StockStatus {
  const ExpiringSoon(this.daysLeft, {required this.lot, required this.quantity});
  final int daysLeft;
  final String lot;
  final int quantity;
}

/// A batch on the shelf has already expired and must not be sold.
final class Expired extends StockStatus {
  const Expired(this.since, {required this.lot, required this.quantity});
  final DateTime since;
  final String lot;
  final int quantity;
}

/// No usable units left.
final class OutOfStock extends StockStatus {
  const OutOfStock();
}

/// Behaviour attached to the sealed hierarchy. Each getter is an exhaustive
/// `switch` expression: delete one case and the file no longer compiles.
extension StockStatusInfo on StockStatus {
  /// 4 = most urgent. Used to sort alerts.
  int get severity => switch (this) {
        Expired() => 4,
        OutOfStock() => 3,
        LowStock() => 2,
        ExpiringSoon() => 1,
        InStock() => 0,
      };

  String get label => switch (this) {
        Expired() => 'EXPIRED',
        OutOfStock() => 'OUT OF STOCK',
        LowStock() => 'LOW STOCK',
        ExpiringSoon() => 'EXPIRING SOON',
        InStock() => 'IN STOCK',
      };

  /// Human-readable detail. Object patterns such as `LowStock(:final remaining)`
  /// destructure the fields directly in the case.
  String get detail => switch (this) {
        InStock(:final quantity) => '$quantity unit(s) available',
        LowStock(:final remaining, :final reorderLevel) =>
          'only $remaining left (reorder level $reorderLevel)',
        ExpiringSoon(daysLeft: 0, :final lot, :final quantity) =>
          'lot $lot ($quantity units) expires TODAY',
        ExpiringSoon(:final daysLeft, :final lot, :final quantity) =>
          'lot $lot ($quantity units) expires in $daysLeft day(s)',
        Expired(:final since, :final lot, :final quantity) =>
          'lot $lot ($quantity units) expired on ${since.isoDate} - do not sell',
        OutOfStock() => 'no usable stock',
      };
}

/// Every status that applies to a medicine with these [batches] on [today]:
/// one entry per expired or expiring lot, plus LowStock/OutOfStock.
/// Returns `[InStock]` when nothing needs attention.
///
/// Built with COLLECTION-FOR, COLLECTION-IF and SPREAD in a single list literal.
List<StockStatus> classifyAll(
  Iterable<Batch> batches, {
  required int reorderLevel,
  required DateTime today,
  int warningDays = 30,
}) {
  final usable = batches.usableQuantity(today);
  final alerts = <StockStatus>[
    for (final b in batches.expiredOn(today).toList()..sort(compareFefo))
      Expired(b.expiry, lot: b.lot, quantity: b.quantity),
    for (final b in batches.usableOn(today).toList()..sort(compareFefo))
      if (b.expiry.isExpiringSoon(withinDays: warningDays, from: today))
        ExpiringSoon(b.expiry.daysUntil(today), lot: b.lot, quantity: b.quantity),
    if (usable == 0)
      const OutOfStock()
    else if (usable <= reorderLevel)
      LowStock(usable, reorderLevel: reorderLevel),
  ];
  return [...alerts, if (alerts.isEmpty) InStock(usable)];
}

/// The single most important status, used by the search table and benchmark.
/// Same rules as the Java counterpart (`StockClassifier.classify`):
/// OutOfStock > Expired > LowStock > ExpiringSoon > InStock.
StockStatus classify(
  Iterable<Batch> batches, {
  required int reorderLevel,
  required DateTime today,
  int warningDays = 30,
}) {
  var usable = 0;
  Batch? firstExpired;
  Batch? firstUsable;
  for (final b in batches) {
    if (b.isEmpty) continue;
    if (b.isExpiredOn(today)) {
      if (firstExpired == null || compareFefo(b, firstExpired) < 0) {
        firstExpired = b;
      }
    } else {
      usable += b.quantity;
      if (firstUsable == null || compareFefo(b, firstUsable) < 0) {
        firstUsable = b;
      }
    }
  }
  // Pattern matching on a RECORD of the three facts we computed.
  return switch ((usable, firstExpired, firstUsable)) {
    (0, _, _) => const OutOfStock(),
    (_, final e?, _) => Expired(e.expiry, lot: e.lot, quantity: e.quantity),
    (final u, _, _) when u <= reorderLevel => LowStock(u, reorderLevel: reorderLevel),
    (_, _, final f?) when f.expiry.isExpiringSoon(withinDays: warningDays, from: today) =>
      ExpiringSoon(f.expiry.daysUntil(today), lot: f.lot, quantity: f.quantity),
    (final u, _, _) => InStock(u),
  };
}
