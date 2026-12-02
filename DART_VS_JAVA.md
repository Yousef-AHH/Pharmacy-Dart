# What Dart can do that Java cannot

This compares Dart 3 with Java 21 using code from this project. Each item shows the Dart
code, the Java code needed for the same job, and where the feature is used.

Run the two demonstration programs side by side. Their 12 items have the same numbers:

```bash
dart run bin/dart_vs_java.dart                         # Dart: the feature working
java -cp out pharmacy.JavaWorkarounds                  # Java: the workaround (after javac, see README)
dart run compile_errors/null_safety_error.dart         # Dart REFUSES to compile a null bug
dart run compile_errors/missing_required_parameter.dart  # Dart REFUSES a forgotten parameter
```

The two `compile_errors` files are wrong on purpose. Java compiles the same mistakes without a
warning and only fails while the program is running (items 1 and 5 in `JavaWorkarounds`).

---

## 1. Null safety checked by the compiler (the biggest difference)

```dart
// Dart
Medicine? found = inventory.findById('MED-999');   // "?" = may be null
found.brandName;                                     // COMPILE ERROR: may be null
found?.brandName ?? 'not found';                     // OK
```
```java
// Java
Batch missing = medicine.batchByLot("NOPE");         // may be null; the type does not say so
missing.quantity();                                  // compiles; NullPointerException at run time
```
**In the project:** `InventoryService.findById` returns `Medicine?`, `Batch.supplier` is a `String?`,
and `Medicine.notes` is a `String?`.
**Java today:** every reference can be null. `Optional` and `@Nullable` annotations are only
conventions, and nothing forces the caller to use them. A null-safe type system for Java
exists only as a draft proposal.

## 2. Null-aware operators `?.` `??` `??=`

```dart
batch.supplier?.toUpperCase() ?? 'none';
notes ??= 'no notes yet';
```
```java
batch.supplier().map(String::toUpperCase).orElse("none");
notes = notes != null ? notes : "no notes yet";
```
**In the project:** `Medicine.fromJson` (default values) and `InventoryService.update`.

## 3. Extension methods (add methods to types you don't own)

```dart
extension PharmacyDate on DateTime {
  int daysUntil([DateTime? from]) => ...;
}
batch.expiry.daysUntil(today);           // reads like a built-in method
'  Doliprane  500 '.normalized;
medicine.batches.totalQuantity;
```
```java
public final class DateUtils {            // a static helper class
    public static long daysUntil(LocalDate date, LocalDate from) { ... }
}
DateUtils.daysUntil(batch.expiry(), today);
```
**In the project:** `lib/extensions/` (DateTime, `Iterable<Batch>`, String) and `lib/cli/ansi.dart`
(`'EXPIRED'.red`).

## 4. Mixins that hold state

```dart
mixin Timestamped {
  late final DateTime createdAt;          // a real per-object field
  DateTime? _updatedAt;
  void touch() => _updatedAt = DateTime.now();
}
class Medicine with Timestamped { ... }
class Batch with Timestamped { ... }
class Transaction with Timestamped { ... }
```
```java
// A field in an interface is always "static final": one shared constant, not a per-object field.
// So Batch.java and Medicine.java each declare createdAt and updatedAt again.
private final Instant createdAt = Instant.now();
private Instant updatedAt = createdAt;
```
**In the project:** `lib/mixins/timestamped.dart`, used by all three model classes.

## 5. Named parameters, optional parameters and default values

```dart
Batch(lot: 'A12', expiry: DateTime.utc(2027, 3, 31), qty: 100, costPrice: 1.2);
// supplier is optional (left out = null); Medicine.reorderLevel defaults to 10.
// Leaving out a REQUIRED one (expiry) is a compile error.
```
```java
Batch.builder().lot("A12").expiry(LocalDate.of(2027, 3, 31)).qty(100).costPrice(1.2).build();
// The Builder costs about 20 lines in Batch.java.
// Forgetting .expiry(...) still compiles; it fails at run time.
```

## 6. Cascades `..` on any object

```dart
final shelf = List<String>.empty(growable: true)
  ..add('Panadol')
  ..add('Doliprane')
  ..sort();
inventory..add(panadol)..add(doliprane);       // add() returns void: still chainable
```
```java
List<String> shelf = new ArrayList<>();
shelf.add("Panadol");        // add() returns boolean, so calls cannot be chained
shelf.add("Doliprane");
Collections.sort(shelf);
```
Java can chain only when every method was written to `return this`, as a Builder does.
**In the project:** `InventoryService.update`, `PharmacyCli.run`, the test helpers and `tool/make_big_csv.dart`.

## 7. Collection `if` / `for` / spread inside a list literal

```dart
final lines = [
  'Report for ${today.isoDate}',
  for (final b in medicine.batches) '  ${b.lot}: ${b.quantity}',
  if (isWeekend) '  (weekend opening hours)',
  ...footer,
];
```
```java
List<String> lines = new ArrayList<>();
lines.add("Report for " + today);
for (Batch b : medicine.batches()) lines.add("  " + b.lot() + ": " + b.quantity());
if (isWeekend) lines.add("  (weekend opening hours)");
lines.addAll(footer);
```
**In the project:** `InventoryService.alerts` and `reportLines`, `classifyAll`, every `toJson()`.

## 8. Records without declaring a type, and destructuring into variables

```dart
({int dispensed, int shortfall, List<LotAllocation> allocations}) dispense(...)   // no class needed
final (:dispensed, :shortfall, :allocations) = inventory.dispense('MED-001', 40);
final (int, String) pair = (3, 'units');
```
```java
public record DispenseResult(int dispensed, int shortfall, List<LotAllocation> allocations) {}
DispenseResult r = FefoDispenser.dispense(m, 40, today, false);
if (r instanceof DispenseResult(int dispensed, int shortfall, var allocations)) { ... }
record Pair(int count, String unit) {}   // even a throw-away pair needs a declared type
```
Java 21 has records, but every record must be declared as a named type first, and it can
only be destructured inside `instanceof` or `switch`, not in a plain variable declaration.

## 9. List and map patterns (match the shape of data)

```dart
switch (inventory.search(query)) {
  [] => 'no match',
  [final only] => 'exactly one: ${only.brandName}',
  [final first, ...final rest] => '${first.brandName} and ${rest.length} more',
}
if (json case {'lot': final String lot, 'quantity': final int qty}) { ... }
```
```java
matches.isEmpty() ? "no match"
    : matches.size() == 1 ? "exactly one: " + matches.get(0)
    : matches.get(0) + " and " + (matches.size() - 1) + " more";
if (json instanceof Map<?, ?> map && map.get("lot") instanceof String lot
        && map.get("quantity") instanceof Integer qty) { ... }
```
**In the project:** `PharmacyCli._pickMedicine` (list pattern), `StorageService.load` and
`Transaction.fromJson` (map patterns, which validate the JSON file's shape).

## 10. String interpolation

```dart
'Dispensed ${lot.quantity} from lot ${lot.lot}'
```
```java
String.format("Dispensed %d from lot %s", lot.quantity(), lot.lot());
```
Java previewed "string templates" in JDK 21 and 22, then withdrew them in JDK 23. Released
Java versions have no string interpolation.

## 11. `late` (lazy or deferred initialisation)

```dart
late final String report = heavyReport();   // computed on first use, exactly once
```
```java
private String report;                      // null means "not computed yet"
String report() { if (report == null) report = heavyReport(); return report; }
```
**In the project:** `Timestamped.createdAt` is set by each class's constructor.

## 12. `async` / `await` and isolates

```dart
final result = await Isolate.run(() => parseMedicinesCsv(text));   // reads top to bottom
```
```java
CompletableFuture.supplyAsync(() -> parse(text)).thenApply(...).join();
```
Java has no `async` and `await` keywords. Dart isolates share **no** memory, so they cannot
interfere with each other's data and need no locks. Java threads share all objects and need
`synchronized` blocks or locks around shared data.
**In the project:** `StorageService` (async file I/O) and `csv_importer.dart` (`Isolate.run`).

---

## Where modern Java has caught up (be ready for this question)

| Feature | Dart 3 | Java 21 |
|---|---|---|
| Records | yes, anonymous or named | yes, named types only |
| Sealed classes and interfaces | yes | yes (since Java 17) |
| Exhaustive pattern-matching `switch` | yes | yes. Our Java `StockStatus.severity` has no default branch either |
| Rich enums with fields | yes | yes (Java has had them since Java 5) |

Java 21 records are shorter than our Dart sealed classes: 6 lines against 27 for the five stock states.

## What Java has that Dart does not

* **Method overloading:** Dart cannot have two methods with the same name. It uses named or
  optional parameters instead.
* **Checked exceptions:** Java can force callers to handle an exception. In Dart every exception
  is unchecked.
* **Shared-memory threads:** Java threads can work on the same objects at the same time, which
  is useful for some fast parallel algorithms. Dart isolates have to copy data between them.
* **A larger, older ecosystem:** the JVM libraries and tools.
