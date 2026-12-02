// Owner: Member 3 — Java counterpart of the parts of lib/models/medicine.dart
// that the FEFO benchmark needs.
package pharmacy;

import java.time.Instant;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public final class Medicine {
    private final String id;
    private final int reorderLevel;
    /** Kept in FEFO order at all times, exactly as in the Dart version. */
    private final List<Batch> batches = new ArrayList<>();
    private final Instant createdAt = Instant.now();
    private Instant updatedAt = createdAt;

    public Medicine(String id, int reorderLevel) {
        this.id = id;
        this.reorderLevel = reorderLevel;
    }

    public String id() { return id; }
    public int reorderLevel() { return reorderLevel; }
    public List<Batch> batches() { return Collections.unmodifiableList(batches); }
    List<Batch> mutableBatches() { return batches; }

    /** Returns null when absent: the compiler does not force callers to check. */
    public Batch batchByLot(String lot) {
        for (Batch b : batches) if (b.lot().equals(lot)) return b;
        return null;
    }

    /** Binary insertion at the FEFO position; duplicate lots are rejected. */
    public void addBatch(Batch batch) {
        if (batchByLot(batch.lot()) != null) {
            throw new IllegalArgumentException(id + "/" + batch.lot() + " already exists");
        }
        int lo = 0, hi = batches.size();
        while (lo < hi) {
            int mid = (lo + hi) >>> 1;
            if (FefoDispenser.FEFO_ORDER.compare(batches.get(mid), batch) <= 0) lo = mid + 1;
            else hi = mid;
        }
        batches.add(lo, batch);
        updatedAt = Instant.now();
    }
}
