// Owner: Member 3 — Java side of the Dart-vs-Java benchmark.
// Identical workload to bin/benchmark.dart; both must print the same checksum.
package pharmacy;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

public final class Benchmark {
    static final int MEDICINES = 1000;
    static final int BATCHES_PER_MEDICINE = 5;
    static final int OPERATIONS = 100_000;
    static final int RUNS = 7;

    /** Same linear congruential generator as the Dart version. */
    static final class Lcg {
        private long seed;
        Lcg(long seed) { this.seed = seed; }
        int next() {
            seed = (seed * 1103515245L + 12345L) & 0x7fffffffL;
            return (int) seed;
        }
    }

    record RunResult(long micros, String checksum) {}

    static RunResult runOnce() {
        Lcg rnd = new Lcg(42);
        LocalDate today = LocalDate.of(2026, 12, 1);

        List<Medicine> meds = new ArrayList<>(MEDICINES);
        for (int i = 0; i < MEDICINES; i++) {
            int reorder = 20 + rnd.next() % 30;
            Medicine m = new Medicine("M" + i, reorder);
            for (int j = 0; j < BATCHES_PER_MEDICINE; j++) {
                int expiryOffset = rnd.next() % 400 - 60;
                int qty = 20 + rnd.next() % 180;
                double cost = (100 + rnd.next() % 900) / 100.0;
                m.addBatch(Batch.builder()
                        .lot("L" + i + "-" + j)
                        .expiry(today.plusDays(expiryOffset))
                        .qty(qty)
                        .costPrice(cost)
                        .build());
            }
            meds.add(m);
        }

        long dispensed = 0, shortfall = 0, allocations = 0, restocks = 0;
        int[] statusCounts = new int[5];

        long start = System.nanoTime();
        for (int k = 0; k < OPERATIONS; k++) {
            Medicine m = meds.get(rnd.next() % MEDICINES);
            int q = 1 + rnd.next() % 25;
            FefoDispenser.DispenseResult r = FefoDispenser.dispense(m, q, today, true);
            dispensed += r.dispensed();
            shortfall += r.shortfall();
            allocations += r.allocations().size();
            if (r.shortfall() > 0) {
                int offset = 30 + rnd.next() % 500;
                m.addBatch(Batch.builder()
                        .lot("R" + k)
                        .expiry(today.plusDays(offset))
                        .qty(200)
                        .costPrice(1.0)
                        .build());
                restocks++;
            }
            StockStatus status = StockClassifier.classify(m.mutableBatches(), m.reorderLevel(),
                    today, 30);
            statusCounts[StockStatus.severity(status)]++;
        }
        long micros = (System.nanoTime() - start) / 1000;

        String checksum = "dispensed=" + dispensed + " shortfall=" + shortfall
                + " allocations=" + allocations + " restocks=" + restocks
                + " statuses=" + Arrays.toString(statusCounts);
        return new RunResult(micros, checksum);
    }

    public static void main(String[] args) {
        double[] times = new double[RUNS];
        String checksum = null;
        for (int i = 0; i < RUNS; i++) {
            RunResult r = runOnce();
            times[i] = r.micros() / 1000.0;
            if (checksum != null && !checksum.equals(r.checksum())) {
                throw new IllegalStateException("Non-deterministic run!");
            }
            checksum = r.checksum();
        }
        double[] sorted = times.clone();
        Arrays.sort(sorted);
        System.out.println("Java FEFO benchmark: " + OPERATIONS
                + " dispense + classify operations, " + MEDICINES + " medicines");
        System.out.println("checksum: " + checksum);
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < times.length; i++) {
            if (i > 0) sb.append(", ");
            sb.append(String.format("%.1f", times[i]));
        }
        System.out.println("run times (ms): " + sb);
        System.out.printf("first run: %.1f ms   best: %.1f ms   median: %.1f ms%n",
                times[0], sorted[0], sorted[sorted.length / 2]);
    }
}
