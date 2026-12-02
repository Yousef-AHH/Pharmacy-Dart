// Owner: Member 3 — Java counterpart of lib/models/batch.dart
package pharmacy;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Objects;
import java.util.Optional;

/**
 * One delivery of a medicine. Java has no named parameters, so a Builder is
 * the usual way to keep construction readable (compare Dart's
 * {@code Batch(lot: 'A12', expiry: ..., qty: 100)}).
 */
public final class Batch {
    private final String lot;
    private final LocalDate expiry;
    private final double costPrice;
    private final String supplier; // may be null: nothing in the type says so
    private int quantity;
    // Timestamps: Java interfaces cannot hold state, so every class that needs
    // them repeats these fields (Dart: one Timestamped mixin).
    private final Instant createdAt = Instant.now();
    private Instant updatedAt = createdAt;

    private Batch(Builder b) {
        this.lot = Objects.requireNonNull(b.lot, "lot");
        this.expiry = Objects.requireNonNull(b.expiry, "expiry");
        if (lot.isBlank()) throw new IllegalArgumentException("lot must not be empty");
        if (b.quantity < 0) throw new PharmacyException.InvalidQuantity(b.quantity);
        if (b.costPrice < 0) throw new PharmacyException.InvalidQuantity(b.costPrice);
        this.quantity = b.quantity;
        this.costPrice = b.costPrice;
        this.supplier = b.supplier;
    }

    public static Builder builder() { return new Builder(); }

    public static final class Builder {
        private String lot;
        private LocalDate expiry;
        private int quantity;
        private double costPrice;
        private String supplier;

        public Builder lot(String lot) { this.lot = lot; return this; }
        public Builder expiry(LocalDate expiry) { this.expiry = expiry; return this; }
        public Builder qty(int quantity) { this.quantity = quantity; return this; }
        public Builder costPrice(double costPrice) { this.costPrice = costPrice; return this; }
        public Builder supplier(String supplier) { this.supplier = supplier; return this; }
        public Batch build() { return new Batch(this); }
    }

    public String lot() { return lot; }
    public LocalDate expiry() { return expiry; }
    public double costPrice() { return costPrice; }
    public Optional<String> supplier() { return Optional.ofNullable(supplier); }
    public int quantity() { return quantity; }
    public boolean isEmpty() { return quantity == 0; }
    public double value() { return quantity * costPrice; }
    public Instant createdAt() { return createdAt; }
    public Instant updatedAt() { return updatedAt; }

    public boolean isExpiredOn(LocalDate today) { return DateUtils.isExpiredOn(expiry, today); }

    /** Removes up to {@code requested} units and returns how many were taken. */
    public int take(int requested) {
        if (requested <= 0) throw new PharmacyException.InvalidQuantity(requested);
        int taken = Math.min(requested, quantity);
        quantity -= taken;
        updatedAt = Instant.now();
        return taken;
    }

    @Override
    public String toString() {
        return "Batch(" + lot + ", exp " + expiry + ", qty " + quantity + ")";
    }
}
