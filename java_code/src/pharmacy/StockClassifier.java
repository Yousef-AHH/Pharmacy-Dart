// Owner: Member 3 — Java counterpart of classify() in lib/models/stock_status.dart
package pharmacy;

import java.time.LocalDate;
import java.util.List;

public final class StockClassifier {
    private StockClassifier() {}

    /** Primary status: OutOfStock > Expired > LowStock > ExpiringSoon > InStock. */
    public static StockStatus classify(List<Batch> batches, int reorderLevel, LocalDate today,
                                       int warningDays) {
        int usable = 0;
        Batch firstExpired = null;
        Batch firstUsable = null;
        for (Batch b : batches) {
            if (b.isEmpty()) continue;
            if (b.isExpiredOn(today)) {
                if (firstExpired == null || FefoDispenser.FEFO_ORDER.compare(b, firstExpired) < 0) {
                    firstExpired = b;
                }
            } else {
                usable += b.quantity();
                if (firstUsable == null || FefoDispenser.FEFO_ORDER.compare(b, firstUsable) < 0) {
                    firstUsable = b;
                }
            }
        }
        // Java cannot switch on a tuple of three values, so this is an if-chain.
        if (usable == 0) return new StockStatus.OutOfStock();
        if (firstExpired != null) {
            return new StockStatus.Expired(firstExpired.expiry(), firstExpired.lot(),
                    firstExpired.quantity());
        }
        if (usable <= reorderLevel) return new StockStatus.LowStock(usable, reorderLevel);
        if (firstUsable != null
                && DateUtils.isExpiringSoon(firstUsable.expiry(), today, warningDays)) {
            return new StockStatus.ExpiringSoon(DateUtils.daysUntil(firstUsable.expiry(), today),
                    firstUsable.lot(), firstUsable.quantity());
        }
        return new StockStatus.InStock(usable);
    }

    public static StockStatus classify(Medicine m, LocalDate today) {
        return classify(m.batches(), m.reorderLevel(), today, 30);
    }
}
