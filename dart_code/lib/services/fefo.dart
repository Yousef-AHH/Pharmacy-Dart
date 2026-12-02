// Owner: Member 1 (Core Logic)
//
// The First-Expiry-First-Out dispensing algorithm. Kept as a pure function
// over a list of batches so it can be unit-tested and benchmarked on its own
// and compared line-for-line with java/src/pharmacy/FefoDispenser.java.

import '../errors/exceptions.dart';
import '../extensions/batch_list_ext.dart';
import '../models/batch.dart';
import '../models/transaction.dart';

/// RECORD returned by a dispense. Callers destructure it:
///   final (:dispensed, :shortfall, :allocations) = fefoDispense(...);
typedef DispenseResult = ({
  int dispensed,
  int shortfall,
  List<LotAllocation> allocations,
});

/// Takes [quantity] units from [batches] (which must already be in FEFO
/// order, as Medicine keeps them) starting with the batch that expires first.
///
/// * Expired batches are skipped: expired stock is never dispensed.
/// * If usable stock is short and [allowPartial] is false, nothing is taken
///   and an exception explains why:
///     - only expired stock left  -> [ExpiredBatchException]
///     - otherwise                -> [InsufficientStockException]
/// * If [allowPartial] is true, everything usable is taken and the missing
///   amount is reported in `shortfall`.
/// * Emptied batches are removed from the list.
DispenseResult fefoDispense(
  List<Batch> batches,
  int quantity, {
  required DateTime today,
  String medicineId = '?',
  bool allowPartial = false,
}) {
  if (quantity <= 0) throw InvalidQuantityException(quantity);

  final available = batches.usableQuantity(today);
  if (available < quantity && !allowPartial) {
    final expired = batches.expiredOn(today).earliestExpiring;
    if (available == 0 && expired != null) {
      throw ExpiredBatchException(medicineId: medicineId, lot: expired.lot, expiry: expired.expiry);
    }
    throw InsufficientStockException(
        medicineId: medicineId, requested: quantity, available: available);
  }

  var remaining = quantity;
  final allocations = <LotAllocation>[];
  for (final batch in batches) {
    if (remaining == 0) break;
    if (batch.isEmpty || batch.isExpiredOn(today)) continue;
    final taken = batch.take(remaining);
    allocations.add((lot: batch.lot, quantity: taken));
    remaining -= taken;
  }
  batches.removeWhere((b) => b.isEmpty);

  return (
    dispensed: quantity - remaining,
    shortfall: remaining,
    allocations: allocations,
  );
}
