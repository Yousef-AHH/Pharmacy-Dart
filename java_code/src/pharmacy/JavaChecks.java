// Owner: Member 3 — dependency-free checks for the Java counterpart
// (the same scenarios as test/fefo_test.dart and test/stock_status_test.dart).
// Run with:  java -ea -cp out pharmacy.JavaChecks
package pharmacy;

import java.time.LocalDate;
import java.util.List;

public final class JavaChecks {
    static final LocalDate TODAY = LocalDate.of(2026, 12, 2);
    static int passed = 0;

    static Batch batch(String lot, int days, int qty) {
        return Batch.builder().lot(lot).expiry(TODAY.plusDays(days)).qty(qty).costPrice(1).build();
    }

    static void check(String name, boolean ok) {
        if (!ok) throw new AssertionError("FAILED: " + name);
        passed++;
        System.out.println("  ok   " + name);
    }

    static boolean throwsType(Runnable r, Class<? extends Throwable> type) {
        try {
            r.run();
            return false;
        } catch (Throwable t) {
            return type.isInstance(t);
        }
    }

    public static void main(String[] args) {
        Medicine m = new Medicine("MED-001", 20);
        m.addBatch(batch("P-LATE", 200, 100));
        m.addBatch(batch("P-SOON", 10, 30));
        var r = FefoDispenser.dispense(m, 45, TODAY, false);
        check("FEFO spans batches in expiry order", r.allocations().equals(List.of(
                new FefoDispenser.LotAllocation("P-SOON", 30),
                new FefoDispenser.LotAllocation("P-LATE", 15))));
        check("emptied batch removed", m.batchByLot("P-SOON") == null);

        Medicine d = new Medicine("MED-002", 20);
        d.addBatch(batch("D-OLD", -5, 24));
        d.addBatch(batch("D-NEW", 300, 60));
        var r2 = FefoDispenser.dispense(d, 10, TODAY, false);
        check("expired stock skipped", r2.allocations().get(0).lot().equals("D-NEW"));

        Medicine e = new Medicine("X", 10);
        e.addBatch(batch("E-1", -1, 50));
        check("expired-only stock refused",
                throwsType(() -> FefoDispenser.dispense(e, 5, TODAY, false),
                        PharmacyException.ExpiredBatch.class));

        Medicine f = new Medicine("MED-003", 20);
        f.addBatch(batch("F-1", 400, 15));
        check("insufficient stock refused",
                throwsType(() -> FefoDispenser.dispense(f, 16, TODAY, false),
                        PharmacyException.InsufficientStock.class));
        check("nothing taken after refusal", f.batchByLot("F-1").quantity() == 15);
        var p = FefoDispenser.dispense(f, 20, TODAY, true);
        check("partial dispense reports shortfall", p.dispensed() == 15 && p.shortfall() == 5);
        check("invalid quantity refused",
                throwsType(() -> FefoDispenser.dispense(d, 0, TODAY, false),
                        PharmacyException.InvalidQuantity.class));

        check("InStock", StockClassifier.classify(List.of(batch("A", 200, 50)), 10, TODAY, 30)
                instanceof StockStatus.InStock(int q) && q == 50);
        check("LowStock", StockClassifier.classify(List.of(batch("A", 200, 10)), 10, TODAY, 30)
                instanceof StockStatus.LowStock);
        check("ExpiringSoon", StockClassifier.classify(List.of(batch("A", 12, 50)), 10, TODAY, 30)
                instanceof StockStatus.ExpiringSoon s && s.daysLeft() == 12);
        check("Expired", StockClassifier.classify(List.of(batch("O", -3, 5), batch("N", 200, 50)),
                10, TODAY, 30) instanceof StockStatus.Expired);
        check("OutOfStock", StockClassifier.classify(List.of(batch("O", -3, 5)), 10, TODAY, 30)
                instanceof StockStatus.OutOfStock);

        System.out.println("RESULT passed=" + passed + " failed=0");
    }
}
