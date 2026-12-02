// Owner: Member 3 — Java counterpart of lib/models/stock_status.dart
package pharmacy;

import java.time.LocalDate;

/**
 * Java 21 can express the same sealed hierarchy with records, and its
 * pattern-matching switch is also checked for exhaustiveness.
 */
public sealed interface StockStatus {
    record InStock(int quantity) implements StockStatus {}
    record LowStock(int remaining, int reorderLevel) implements StockStatus {}
    record ExpiringSoon(long daysLeft, String lot, int quantity) implements StockStatus {}
    record Expired(LocalDate since, String lot, int quantity) implements StockStatus {}
    record OutOfStock() implements StockStatus {}

    /** Exhaustive switch: no default branch needed. */
    static int severity(StockStatus s) {
        return switch (s) {
            case Expired e -> 4;
            case OutOfStock o -> 3;
            case LowStock l -> 2;
            case ExpiringSoon e -> 1;
            case InStock i -> 0;
        };
    }

    static String detail(StockStatus s) {
        return switch (s) {
            case InStock(int q) -> q + " unit(s) available";
            case LowStock(int r, int level) -> "only " + r + " left (reorder level " + level + ")";
            case ExpiringSoon(long d, String lot, int q) when d == 0 ->
                    "lot " + lot + " (" + q + " units) expires TODAY";
            case ExpiringSoon(long d, String lot, int q) ->
                    "lot " + lot + " (" + q + " units) expires in " + d + " day(s)";
            case Expired(LocalDate since, String lot, int q) ->
                    "lot " + lot + " (" + q + " units) expired on " + since + " - do not sell";
            case OutOfStock o -> "no usable stock";
        };
    }
}
