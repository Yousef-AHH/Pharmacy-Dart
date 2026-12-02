// Owner: Member 3 (Java comparison)
//
// THE JAVA SIDE OF bin/dart_vs_java.dart
// The same twelve items, numbered the same way, written the way Java 21 has
// to write them. Items 1 and 5 show mistakes that Dart rejects at COMPILE time
// but Java only discovers at RUN time.
//
//   javac -d out src/pharmacy/*.java && java -cp out pharmacy.JavaWorkarounds
package pharmacy;

import java.text.Normalizer;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CompletableFuture;

public final class JavaWorkarounds {
    static final LocalDate TODAY = LocalDate.of(2026, 12, 2);

    static void heading(int n, String javaWay, String dartFeature) {
        System.out.println();
        System.out.println("[" + n + "] " + javaWay);
        System.out.println("     (Dart: " + dartFeature + ")");
    }

    static void show(String line) { System.out.println("     " + line); }

    // Item 3: no extension methods, so string helpers live in a static method.
    static String normalized(String s) {
        String noAccents = Normalizer.normalize(s.toLowerCase(), Normalizer.Form.NFD)
                .replaceAll("\\p{M}", "");
        return noAccents.replaceAll("[^a-z0-9/+\\- ]", " ").replaceAll("\\s+", " ").trim();
    }

    // Item 11: no "late", so lazy initialisation is written by hand.
    private static String report; // null means "not computed yet"
    static String report() {
        if (report == null) {
            show("(computing the heavy report now)");
            report = "report ready";
        }
        return report;
    }

    public static void main(String[] args) throws Exception {
        Medicine m = new Medicine("MED-001", 20);
        m.addBatch(Batch.builder().lot("P-2311").expiry(TODAY.plusDays(12)).qty(30).costPrice(0.06).build());
        m.addBatch(Batch.builder().lot("P-2402").expiry(TODAY.plusDays(200)).qty(120).costPrice(0.06).build());
        Batch batch = m.batches().get(0);

        // ------------------------------------------------------------- 1 --
        heading(1, "Nullable references with NO compiler check",
                "Medicine? must be checked or it does not compile");
        Batch missing = m.batchByLot("NOPE");   // returns null; the type does not say so
        try {
            show("missing.quantity() = " + missing.quantity());
        } catch (NullPointerException e) {
            show("Compiled with no warning, then crashed at run time: NullPointerException");
        }

        // ------------------------------------------------------------- 2 --
        heading(2, "No ?. ?? ??= operators: Optional or ternaries",
                "supplier?.toUpperCase() ?? 'none'");
        String supplier = batch.supplier().map(String::toUpperCase).orElse("none");
        show("batch.supplier().map(String::toUpperCase).orElse(\"none\") -> " + supplier);
        String notes = null;
        notes = notes != null ? notes : "no notes yet";
        show("notes = notes != null ? notes : \"no notes yet\"           -> " + notes);

        // ------------------------------------------------------------- 3 --
        heading(3, "No extension methods: static helper classes",
                "expiry.daysUntil(today), name.normalized");
        show("DateUtils.daysUntil(batch.expiry(), TODAY) -> " + DateUtils.daysUntil(batch.expiry(), TODAY) + " days");
        show("JavaWorkarounds.normalized(\"  DOLIPRANE,  500 \") -> \"" + normalized("  DOLIPRANE,  500 ") + "\"");

        // ------------------------------------------------------------- 4 --
        heading(4, "Interfaces cannot hold fields: the timestamp fields are repeated",
                "one Timestamped mixin with fields, used by 3 classes");
        boolean inBatch = Batch.class.getDeclaredField("createdAt") != null;
        boolean inMedicine = Medicine.class.getDeclaredField("createdAt") != null;
        show("createdAt declared separately in Batch: " + inBatch + ", and again in Medicine: " + inMedicine);
        show("(a field in an interface is always static final: one shared constant, not per object)");

        // ------------------------------------------------------------- 5 --
        heading(5, "No named parameters: a Builder class instead",
                "Batch(lot: 'A12', expiry: ..., qty: 100, costPrice: 1.2)");
        Batch b = Batch.builder().lot("A12").expiry(LocalDate.of(2027, 3, 31)).qty(100).costPrice(1.2).build();
        show("Batch.builder().lot(\"A12\").expiry(...).qty(100).costPrice(1.2).build() -> " + b);
        try {
            Batch.builder().lot("A12").qty(100).costPrice(1.2).build(); // forgot expiry: still compiles
        } catch (NullPointerException e) {
            show("Forgot .expiry(...): compiled fine, failed at RUN time: " + e.getMessage());
        }

        // ------------------------------------------------------------- 6 --
        heading(6, "No cascades: repeat the variable on every line",
                "list..add('Panadol')..add('Doliprane')..sort()");
        List<String> shelf = new ArrayList<>();
        shelf.add("Panadol");      // new ArrayList<>().add("a").add("b") does not compile:
        shelf.add("Doliprane");    // add() returns boolean, not the list
        Collections.sort(shelf);
        show("three separate statements -> " + shelf);

        // ------------------------------------------------------------- 7 --
        heading(7, "No collection if/for: build the list with statements",
                "[ 'title', for (...) line, if (weekend) note, ...rest ]");
        boolean isWeekend = TODAY.getDayOfWeek().getValue() >= 6;
        List<String> lines = new ArrayList<>();
        lines.add("Report for " + TODAY);
        for (Batch x : m.batches()) lines.add("  " + x.lot() + ": " + x.quantity());
        if (isWeekend) lines.add("  (weekend opening hours)");
        lines.addAll(List.of("-- end --"));
        lines.forEach(JavaWorkarounds::show);

        // ------------------------------------------------------------- 8 --
        heading(8, "Records must be declared as types first; destructuring only in patterns",
                "final (:dispensed, :shortfall, :allocations) = dispense(...)");
        FefoDispenser.DispenseResult r = FefoDispenser.dispense(m, 40, TODAY, false);
        if (r instanceof FefoDispenser.DispenseResult(int dispensed, int shortfall, var allocations)) {
            show("dispensed=" + dispensed + " shortfall=" + shortfall + " allocations=" + allocations);
        }
        record Pair(int count, String unit) {}   // even a throw-away pair needs a declared record
        Pair pair = new Pair(3, "units");
        show("declared record Pair: " + pair.count() + " " + pair.unit());

        // ------------------------------------------------------------- 9 --
        heading(9, "No list or map patterns: size checks, get(0), instanceof and casts",
                "switch (list) { [] => ..., [final only] => ..., [first, ...rest] => ... }");
        List<String> brands = List.of("Panadol", "Doliprane");
        for (String query : List.of("zzz", "doli", "")) {
            List<String> matches = brands.stream().filter(s -> s.toLowerCase().contains(query)).toList();
            String result = matches.isEmpty() ? "no match"
                    : matches.size() == 1 ? "exactly one: " + matches.get(0)
                    : matches.get(0) + " and " + (matches.size() - 1) + " more";
            show("search(\"" + query + "\") -> " + result);
        }
        Object json = Map.of("lot", "A12", "quantity", 5);
        if (json instanceof Map<?, ?> map
                && map.get("lot") instanceof String lot
                && map.get("quantity") instanceof Integer qty) {
            show("instanceof chain checked the map: lot=" + lot + ", quantity=" + qty);
        }

        // ------------------------------------------------------------ 10 --
        heading(10, "No string interpolation (templates were withdrawn in JDK 23)",
                "'Dispensed ${lot.quantity} from lot ${lot.lot}'");
        FefoDispenser.LotAllocation first = r.allocations().get(0);
        show(String.format("String.format(\"Dispensed %%d from lot %%s\", ...) -> Dispensed %d from lot %s",
                first.quantity(), first.lot()));

        // ------------------------------------------------------------ 11 --
        heading(11, "No late: a null field and a hand-written lazy getter",
                "late final report = heavyReport();");
        show("lazy getter written, not computed yet");
        show("first use -> " + report());
        show("second use -> " + report() + " (computed only once)");

        // ------------------------------------------------------------ 12 --
        heading(12, "No async/await: CompletableFuture chains; threads share memory",
                "await Isolate.run(...) on a worker with its own memory");
        String csv = "MED-9,Fevadol,Paracetamol,500 mg,tablet,20,F-1,2027-05-01,60,0.04,";
        String brand = CompletableFuture
                .supplyAsync(() -> csv.split(",")[1])   // runs on a pool thread that can see ALL our objects
                .thenApply(String::toUpperCase)
                .join();
        show("CompletableFuture.supplyAsync(...).thenApply(...).join() -> " + brand);
        show("that pool thread can read and change every object in the program,");
        show("so any shared data it touches needs synchronized blocks or locks");

        System.out.println();
        System.out.println("All 12 ran. Compare with: dart run bin/dart_vs_java.dart");
    }
}
