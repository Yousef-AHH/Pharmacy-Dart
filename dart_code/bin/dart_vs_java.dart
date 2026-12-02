// Owner: Member 3 (Java comparison) with Member 2 (language features)
//
// WHAT DART CAN DO THAT JAVA CANNOT
// Runs twelve short demonstrations on the real project classes. Each one
// names the Java workaround; java/src/pharmacy/JavaWorkarounds.java runs the
// same twelve items in Java, with the same numbers, so they can be compared
// side by side. See also DART_VS_JAVA.md.
//
//   dart run bin/dart_vs_java.dart

import 'dart:io';
import 'dart:isolate';

import 'package:pharmacy_tracker/pharmacy_tracker.dart';

final today = DateTime.utc(2026, 12, 2);

void heading(int n, String dartFeature, String javaWorkaround) {
  stdout
    ..writeln()
    ..writeln('[$n] $dartFeature'.bold.cyan)
    ..writeln('     Java instead: $javaWorkaround'.dim);
}

void show(String line) => stdout.writeln('     $line');

String heavyReport() {
  show('(computing the heavy report now)');
  return 'report ready';
}

Future<void> main() async {
  // A small inventory, built with a CASCADE (item 6 explains why Java can't).
  final inventory = InventoryService(clock: () => today)
    ..add(Medicine(
      id: 'MED-001',
      brandName: 'Panadol',
      activeIngredient: 'Paracetamol',
      strength: '500 mg',
      form: DosageForm.tablet,
      batches: [
        Batch(lot: 'P-2311', expiry: today.add(const Duration(days: 12)), qty: 30, costPrice: 0.06),
        Batch(
            lot: 'P-2402', expiry: today.add(const Duration(days: 200)), qty: 120, costPrice: 0.06),
      ],
    ))
    ..add(Medicine(
      id: 'MED-002',
      brandName: 'Doliprane',
      activeIngredient: 'Paracetamol',
      strength: '500 mg',
      form: DosageForm.tablet,
    ));

  // ------------------------------------------------------------------ 1 --
  heading(1, 'Null safety checked by the COMPILER',
      'any reference may be null; mistakes surface as NullPointerException at run time');
  final Medicine? found = inventory.findById('MED-999');
  // found.brandName;   <- does not compile: "found" may be null.
  //                       (try it: dart run compile_errors/null_safety_error.dart)
  if (found == null) show('findById returned null and the compiler forced us to check it');
  final Medicine sure = inventory.require('MED-001'); // non-nullable type: can never be null
  show('require() returns Medicine (no "?"): ${sure.brandName} can be used directly');

  // ------------------------------------------------------------------ 2 --
  heading(2, 'Null-aware operators  ?.  ??  ??=',
      'ternaries or Optional.ofNullable(x).map(...).orElse(...)');
  final Batch batch = sure.batches.first;
  show('supplier?.toUpperCase() ?? "none"  ->  ${batch.supplier?.toUpperCase() ?? 'none'}');
  String? note = sure.notes;
  note ??= 'no notes yet';
  show('notes ??= "no notes yet"           ->  $note');

  // ------------------------------------------------------------------ 3 --
  heading(3, 'Extension methods on built-in types',
      'static helper classes: DateUtils.daysUntil(expiry, today)');
  show('batch.expiry.daysUntil(today)      ->  ${batch.expiry.daysUntil(today)} days');
  show('"  Doliprane®  500 ".normalized     ->  "${'  Doliprane®  500 '.normalized}"');
  show('"Acetaminophen".canonicalIngredient ->  ${'Acetaminophen'.canonicalIngredient}');
  show('sure.batches.totalQuantity         ->  ${sure.batches.totalQuantity} units');

  // ------------------------------------------------------------------ 4 --
  heading(4, 'Mixins that carry STATE (fields), shared by unrelated classes',
      'interfaces cannot hold fields, so createdAt/updatedAt are re-declared in every class');
  final tx = Transaction(medicineId: 'MED-001', type: TransactionType.restock, quantity: 30);
  final things = <Object>[sure, batch, tx];
  show(
      'Medicine, Batch and Transaction are all Timestamped: ${things.every((t) => t is Timestamped)}');
  final before = batch.updatedAt;
  batch.touch(DateTime.utc(2026, 12, 3));
  show(
      'batch.touch() changed the mixin\'s own field: ${before.toIso8601String()} -> ${batch.updatedAt.toIso8601String()}');

  // ------------------------------------------------------------------ 5 --
  heading(5, 'Named parameters, optional parameters and default values',
      'a Builder class (20 lines in our Batch.java) or several constructor overloads');
  final b = Batch(lot: 'A12', expiry: DateTime.utc(2027, 3, 31), qty: 100, costPrice: 1.2);
  show('Batch(lot: "A12", expiry: ..., qty: 100, costPrice: 1.2) -> $b');
  show(
      'supplier was left out (optional, null); Medicine.reorderLevel defaulted to ${sure.reorderLevel}');
  show(
      'forgetting a REQUIRED one does not compile: dart run compile_errors/missing_required_parameter.dart');

  // ------------------------------------------------------------------ 6 --
  heading(6, 'Cascades (..) on ANY object, even methods that return void',
      'only possible when every method is written to "return this"; List.add returns boolean');
  final shelf = List<String>.empty(growable: true)
    ..add('Panadol') // add() returns void in Dart, bool in Java: neither returns the list
    ..add('Doliprane')
    ..sort(); // sort() returns void
  show('list..add("Panadol")..add("Doliprane")..sort()  ->  $shelf');

  // ------------------------------------------------------------------ 7 --
  heading(7, 'Collection if / for / spread inside a list literal',
      'an ArrayList filled by statements, or Stream.concat(...).filter(...).toList()');
  final isWeekend = today.weekday >= DateTime.saturday;
  final lines = [
    'Report for ${today.isoDate}',
    for (final m in inventory.medicines) '  ${m.brandName}: ${m.totalQuantity}',
    if (isWeekend) '  (weekend opening hours)',
    ...['-- end --'],
  ];
  lines.forEach(show);

  // ------------------------------------------------------------------ 8 --
  heading(8, 'Records (tuples) without declaring a type + destructuring a variable',
      'a record must first be declared as a named type; destructuring only inside instanceof/switch');
  final (:dispensed, :shortfall, :allocations) = inventory.dispense('MED-001', 40);
  show('final (:dispensed, :shortfall, :allocations) = dispense(...)');
  show('dispensed=$dispensed shortfall=$shortfall allocations=$allocations');
  final (int, String) pair = (3, 'units'); // an ad-hoc tuple, no class anywhere
  show('ad-hoc tuple (int, String): ${pair.$1} ${pair.$2}');

  // ------------------------------------------------------------------ 9 --
  heading(9, 'List and map patterns (match the SHAPE of data)',
      'no list or map patterns: size() checks, get(0), instanceof and casts');
  for (final query in ['zzz', 'Doli', 'para']) {
    final result = switch (inventory.search(query)) {
      [] => 'no match',
      [final only] => 'exactly one: ${only.brandName}',
      [final first, ...final rest] => '${first.brandName} and ${rest.length} more',
    };
    show('search("$query") -> $result');
  }
  final Object json = {'lot': 'A12', 'quantity': 5};
  if (json case {'lot': final String lot, 'quantity': final int qty}) {
    show('JSON map pattern checked the shape and bound lot=$lot, quantity=$qty');
  }

  // ----------------------------------------------------------------- 10 --
  heading(10, 'String interpolation',
      'concatenation or String.format (Java\'s string templates were withdrawn in JDK 23)');
  final lot = allocations.first;
  show(
      '"Dispensed \${lot.quantity} from lot \${lot.lot}" -> Dispensed ${lot.quantity} from lot ${lot.lot}');

  // ----------------------------------------------------------------- 11 --
  heading(11, 'late: lazy initialisation built into the language',
      'a nullable field plus a hand-written "if (x == null) x = compute()" getter');
  late final String report = heavyReport(); // nothing computed yet
  show('late variable declared, not computed yet');
  show('first use -> $report');
  show('second use -> $report (computed only once)');

  // ----------------------------------------------------------------- 12 --
  heading(12, 'async / await and isolates (workers that share NO memory)',
      'no async/await keywords: CompletableFuture chains; threads share memory and need locks');
  final csv = '$csvHeader\nMED-9,Fevadol,Paracetamol,500 mg,tablet,20,F-1,2027-05-01,60,0.04,';
  final imported = await Isolate.run(() => parseMedicinesCsv(csv));
  show('await Isolate.run(...) parsed ${imported.rows} row(s) on another isolate: '
      '${imported.medicines.single.brandName}');

  stdout
    ..writeln()
    ..writeln('All 12 ran. Now run the Java side: java -cp out pharmacy.JavaWorkarounds'.green);
}
