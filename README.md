# Pharmacy Inventory & Expiry Tracker (Dart)

CMPS445 Concepts of Programming Languages, final project, Fall 2026-2027.

A command-line tool for small pharmacies. It stores medicines and their batches
(lot, expiry, quantity, cost, supplier) and dispenses them First-Expiry-First-Out.
It refuses to sell expired stock. It raises alerts for expired, expiring,
low and out-of-stock items, finds substitutes by active ingredient, suggests
reorders from sales history, and saves everything to a JSON file.

## Requirements

* Dart SDK 3.5 or newer (`dart --version`), from https://dart.dev/get-dart
* For the Java counterpart: JDK 21 or newer (`java -version`)

## Build and run

```bash
cd dart_code                       # from the repository root
dart pub get                      # downloads package:test and package:lints
dart run bin/main.dart            # opens data/inventory.json
```

Options:

| Option | Meaning |
|---|---|
| `--file <path>` | inventory file (default `data/inventory.json`; created on first save) |
| `--today YYYY-MM-DD` | pretend today is this date (for a repeatable demo) |
| `--warn-days <n>` | "expiring soon" window, default 30 days |
| `--no-color` | turn off coloured output (also honours `NO_COLOR`) |

The sample data was generated for 2 December 2026. To see the same alerts as in
the report, run `dart run bin/main.dart --today 2026-12-02`. To regenerate the
sample data for another date, run `dart run tool/seed.dart --today 2026-12-08`.

To build a native executable: `dart compile exe bin/main.dart -o build/pharmacy`.

### GUI

A simple graphical interface runs in your browser, served by a small local Dart server
(no Flutter or extra packages needed):

```bash
dart run bin/gui.dart                         # opens http://localhost:8080/
dart run bin/gui.dart --today 2026-12-02      # same demo date as the CLI
```

It accepts `--file`, `--today` and `--warn-days` like the CLI, plus `--port <n>` and
`--no-open`. Tabs cover the inventory (click a row to see its batches; Dispense and
Add batch buttons), alerts with write-off, reorder suggestions, substitute search,
and adding medicines or importing a CSV. Changes are saved only when you click Save.
Press Ctrl+C in the terminal to stop it.

### Menu

```
1. Add medicine        5. Show alerts
2. Add batch           6. Find substitutes
3. Dispense            7. Reports / reorder suggestions
4. Search              8. Save & exit
9. Import CSV (background isolate)    0. Exit without saving
```

* Wherever a medicine is asked for, type its id (`MED-001`) or part of its name.
* Leave a required field blank to cancel the current action.
* Red means expired or out of stock. Yellow means expiring soon or low stock.

### Suggested 2-minute demo

1. `5`: shows the alerts (3 expired lots, Adol out of stock, low and expiring items). Answer `n`.
2. `3`, `Panadol`, `40`: FEFO takes 30 from lot P-2311 (expires first) and 10 from P-2402.
3. `3`, `Adol`, `5`: out of stock, so the paracetamol substitutes are listed.
4. `6`, `acetaminophen`: the US name finds the same paracetamol brands.
5. `7`: shows the report and the reorder suggestions. Answer `y` to write off expired stock.
6. `9`, then Enter: imports `data/import_sample.csv` on an isolate. It shows 2 bad rows.
7. `8`: saves and exits.

## Tests

```bash
dart test                 # every file in test/
dart test test/fefo_test.dart
```

| Test file | Covers |
|---|---|
| `fefo_test.dart` | FEFO order, skipping expired stock, refusing expired-only stock, shortfalls |
| `null_safety_test.dart` | `Medicine?` lookups, optional fields, `late` |
| `stock_status_test.dart` | sealed `StockStatus`, every case, exhaustive switches |
| `records_test.dart` | dispense and summary records, destructuring, JSON map patterns |
| `extensions_test.dart` | DateTime, `Iterable<Batch>` and String extensions |
| `async_storage_test.dart` | async save/load, errors travelling through Futures, `finally` |
| `mixin_test.dart` | the `Timestamped` mixin |
| `collections_test.dart` | collection-if/for/spread in alerts and reports |
| `cascades_factory_test.dart` | cascades, named parameters, factory constructors |
| `substitutes_reorder_test.dart` | substitute search, search, reorder formula |
| `exceptions_test.dart` | custom sealed exceptions, async error propagation |
| `isolate_import_test.dart` | CSV parsing on a background isolate |
| `cli_test.dart` | the menu, driven by a scripted console |

## What Dart can do that Java cannot

`DART_VS_JAVA.md` sets the Dart code beside the Java code needed for the same job, for
12 features. Two programs demonstrate them, numbered the same way:

```bash
dart run bin/dart_vs_java.dart                          # the 12 Dart features working
(cd ../java_code && java -cp out pharmacy.JavaWorkarounds)  # the 12 Java workarounds (run ../java_code/run.sh first to build out/)
dart run compile_errors/null_safety_error.dart          # Dart refuses a null bug at compile time
dart run compile_errors/missing_required_parameter.dart # Dart refuses a forgotten parameter
```

The two `compile_errors` files fail to compile on purpose. Java compiles the same two
mistakes and only fails at run time.

## Java counterpart and benchmark

```bash
../java_code/run.sh  # compiles, then runs JavaChecks, JavaWorkarounds and the benchmark
dart run bin/benchmark.dart                   # Dart (JIT)
dart compile exe bin/benchmark.dart -o build/benchmark && build/benchmark   # Dart (AOT)
```

Both benchmarks run the same 100,000 dispense-and-classify operations, using the
same seeded random generator. They must print the same checksum.

## Project structure

```
bin/main.dart             CLI entry point                     (Member 3)
bin/benchmark.dart        Dart side of the benchmark          (Member 3)
bin/gui.dart              GUI entry point (local web server)  (Member 3)
bin/dart_vs_java.dart     12 features Java lacks, demonstrated (Members 2 and 3)
compile_errors/           2 files Dart refuses to compile, on purpose (Member 3)
DART_VS_JAVA.md           Dart and Java code side by side     (Member 3)
lib/models/               Medicine, Batch, StockStatus, Transaction  (Member 2)
lib/mixins/               Timestamped mixin                   (Member 2)
lib/extensions/           DateTime, Iterable<Batch>, String extensions (Member 2)
lib/errors/               sealed PharmacyException hierarchy (Member 2)
lib/services/             InventoryService, FEFO, storage, CSV import (Member 1)
lib/cli/                  menu, console abstraction, colours (Member 3)
lib/gui/                  GUI server (JSON API) and its HTML page (Member 3)
test/                     one test file per feature           (Member 3)
tool/                     sample-data and big-CSV generators  (Member 1)
data/inventory.json       sample data: 22 medicines, 812 transactions
data/import_sample.csv    small CSV for the import demo
../java_code/             Java counterpart, checks and benchmark (Member 3)
```
