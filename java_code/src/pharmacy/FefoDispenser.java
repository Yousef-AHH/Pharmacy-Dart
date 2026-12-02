// Owner: Member 3 — Java counterpart of lib/services/fefo.dart
package pharmacy;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

public final class FefoDispenser {
    private FefoDispenser() {}

    public record LotAllocation(String lot, int quantity) {}

    public record DispenseResult(int dispensed, int shortfall, List<LotAllocation> allocations) {}

    /** Same ordering as Dart's compareFefo: expiry date, then lot. */
    public static final Comparator<Batch> FEFO_ORDER =
            Comparator.comparing(Batch::expiry).thenComparing(Batch::lot);

    /**
     * Takes {@code quantity} units from {@code batches} (already in FEFO order),
     * skipping expired batches. Same rules and exceptions as the Dart version.
     */
    public static DispenseResult dispense(List<Batch> batches, int quantity, LocalDate today,
                                          String medicineId, boolean allowPartial) {
        if (quantity <= 0) throw new PharmacyException.InvalidQuantity(quantity);

        int available = 0;
        Batch firstExpired = null;
        for (Batch b : batches) {
            if (b.isEmpty()) continue;
            if (b.isExpiredOn(today)) {
                if (firstExpired == null || FEFO_ORDER.compare(b, firstExpired) < 0) firstExpired = b;
            } else {
                available += b.quantity();
            }
        }
        if (available < quantity && !allowPartial) {
            if (available == 0 && firstExpired != null) {
                throw new PharmacyException.ExpiredBatch(medicineId, firstExpired.lot(),
                        firstExpired.expiry());
            }
            throw new PharmacyException.InsufficientStock(medicineId, quantity, available);
        }

        int remaining = quantity;
        List<LotAllocation> allocations = new ArrayList<>();
        for (Batch batch : batches) {
            if (remaining == 0) break;
            if (batch.isEmpty() || batch.isExpiredOn(today)) continue;
            int taken = batch.take(remaining);
            allocations.add(new LotAllocation(batch.lot(), taken));
            remaining -= taken;
        }
        batches.removeIf(Batch::isEmpty);

        return new DispenseResult(quantity - remaining, remaining, allocations);
    }

    public static DispenseResult dispense(Medicine m, int quantity, LocalDate today,
                                          boolean allowPartial) {
        return dispense(m.mutableBatches(), quantity, today, m.id(), allowPartial);
    }
}
