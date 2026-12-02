// Owner: Member 3 — Java counterpart of lib/errors/exceptions.dart
package pharmacy;

import java.time.LocalDate;

/**
 * Sealed exception hierarchy (Java 17+). Unchecked, like every Dart exception:
 * Java's checked exceptions do not fit lambdas and streams well.
 */
public abstract sealed class PharmacyException extends RuntimeException
        permits PharmacyException.InsufficientStock,
                PharmacyException.ExpiredBatch,
                PharmacyException.InvalidQuantity {

    protected PharmacyException(String message) { super(message); }

    public static final class InsufficientStock extends PharmacyException {
        public final int requested;
        public final int available;

        public InsufficientStock(String medicineId, int requested, int available) {
            super("Requested " + requested + " unit(s) of " + medicineId
                    + " but only " + available + " usable unit(s) are in stock.");
            this.requested = requested;
            this.available = available;
        }
    }

    public static final class ExpiredBatch extends PharmacyException {
        public final String lot;
        public final LocalDate expiry;

        public ExpiredBatch(String medicineId, String lot, LocalDate expiry) {
            super("All remaining stock of " + medicineId + " is expired (lot " + lot
                    + " expired on " + expiry + ").");
            this.lot = lot;
            this.expiry = expiry;
        }
    }

    public static final class InvalidQuantity extends PharmacyException {
        public final double quantity;

        public InvalidQuantity(double quantity) {
            super("Invalid quantity " + quantity + ": must be positive.");
            this.quantity = quantity;
        }
    }
}
