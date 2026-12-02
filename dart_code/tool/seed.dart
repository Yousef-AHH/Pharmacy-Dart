// Owner: Member 1 (Core Logic)
// Generates data/inventory.json: 22 medicines found in Lebanese pharmacies,
// with batches chosen so that every alert type appears, plus 45 days of sales
// history so the reorder prediction has something to work with.
//
//   dart run tool/seed.dart [--today 2026-12-02] [--out data/inventory.json]

import 'dart:io';
import 'dart:math';

import 'package:pharmacy_tracker/pharmacy_tracker.dart';

/// (id, brand, ingredient, strength, form, reorder, daily sales, notes, batches)
/// Each batch: (lot, days until expiry, quantity, unit cost, supplier).
typedef SeedBatch = (String, int, int, double, String?);
typedef SeedMedicine = (
  String,
  String,
  String,
  String,
  DosageForm,
  int,
  double,
  String?,
  List<SeedBatch>
);

const _cedar = 'Cedar Pharma Distribution';
const _levant = 'Levant Drug Co.';
const _beirut = 'Beirut Medical Supply';

const List<SeedMedicine> catalogue = [
  (
    'MED-001',
    'Panadol',
    'Paracetamol',
    '500 mg',
    DosageForm.tablet,
    40,
    9,
    null,
    [
      ('P-2311', 12, 30, 0.06, _cedar),
      ('P-2402', 200, 120, 0.06, _cedar),
    ]
  ),
  (
    'MED-002',
    'Doliprane',
    'Paracetamol',
    '500 mg',
    DosageForm.tablet,
    30,
    5,
    null,
    [
      ('D-118', -20, 24, 0.05, _levant),
      ('D-207', 300, 90, 0.05, _levant),
    ]
  ),
  (
    'MED-003',
    'Fevadol',
    'Paracetamol',
    '500 mg',
    DosageForm.tablet,
    30,
    3,
    null,
    [
      ('F-055', 400, 60, 0.04, null),
    ]
  ),
  (
    'MED-004',
    'Panadol Baby',
    'Paracetamol',
    '120 mg/5 ml',
    DosageForm.syrup,
    10,
    1,
    'Keep refrigerated after opening',
    [
      ('PB-031', 25, 8, 2.10, _cedar),
    ]
  ),
  ('MED-005', 'Adol', 'Paracetamol', '500 mg', DosageForm.tablet, 25, 0, 'Supplier shortage', []),
  (
    'MED-006',
    'Augmentin',
    'Amoxicillin/Clavulanic acid',
    '1 g',
    DosageForm.tablet,
    15,
    2,
    null,
    [
      ('AU-901', 90, 40, 0.85, _beirut),
    ]
  ),
  (
    'MED-007',
    'Amoxil',
    'Amoxicillin',
    '500 mg',
    DosageForm.capsule,
    20,
    2,
    null,
    [
      ('AM-012', -5, 30, 0.20, _beirut),
      ('AM-019', 150, 14, 0.20, _beirut),
    ]
  ),
  (
    'MED-008',
    'Brufen',
    'Ibuprofen',
    '400 mg',
    DosageForm.tablet,
    30,
    4,
    null,
    [
      ('BR-077', 500, 150, 0.09, _levant),
    ]
  ),
  (
    'MED-009',
    'Advil',
    'Ibuprofen',
    '200 mg',
    DosageForm.tablet,
    20,
    2,
    null,
    [
      ('AD-003', 60, 45, 0.12, _cedar),
    ]
  ),
  (
    'MED-010',
    'Nurofen for Children',
    'Ibuprofen',
    '100 mg/5 ml',
    DosageForm.suspension,
    10,
    1,
    null,
    [
      ('NU-008', 28, 20, 3.40, _cedar),
    ]
  ),
  (
    'MED-011',
    'Voltaren',
    'Diclofenac',
    '50 mg',
    DosageForm.tablet,
    20,
    2,
    null,
    [
      ('VO-041', 365, 80, 0.15, _levant),
    ]
  ),
  (
    'MED-012',
    'Glucophage',
    'Metformin',
    '850 mg',
    DosageForm.tablet,
    50,
    4,
    'Chronic patients',
    [
      ('GL-005', 240, 40, 0.07, _beirut),
    ]
  ),
  (
    'MED-013',
    'Concor',
    'Bisoprolol',
    '5 mg',
    DosageForm.tablet,
    30,
    2,
    null,
    [
      ('CO-002', 180, 75, 0.18, _beirut),
    ]
  ),
  (
    'MED-014',
    'Lipitor',
    'Atorvastatin',
    '20 mg',
    DosageForm.tablet,
    25,
    2,
    null,
    [
      ('LI-009', -40, 18, 0.55, _levant),
      ('LI-010', 420, 60, 0.55, _levant),
    ]
  ),
  (
    'MED-015',
    'Crestor',
    'Rosuvastatin',
    '10 mg',
    DosageForm.tablet,
    20,
    1,
    null,
    [
      ('CR-004', 310, 35, 0.60, _levant),
    ]
  ),
  (
    'MED-016',
    'Nexium',
    'Esomeprazole',
    '40 mg',
    DosageForm.tablet,
    20,
    1.5,
    null,
    [
      ('NE-006', 220, 50, 0.45, _cedar),
    ]
  ),
  (
    'MED-017',
    'Losec',
    'Omeprazole',
    '20 mg',
    DosageForm.capsule,
    20,
    1,
    null,
    [
      ('LO-002', 7, 25, 0.30, _cedar),
    ]
  ),
  (
    'MED-018',
    'Zyrtec',
    'Cetirizine',
    '10 mg',
    DosageForm.tablet,
    15,
    1,
    null,
    [
      ('ZY-001', 330, 40, 0.14, _beirut),
    ]
  ),
  (
    'MED-019',
    'Claritine',
    'Loratadine',
    '10 mg',
    DosageForm.tablet,
    15,
    1,
    null,
    [
      ('CL-003', 270, 10, 0.16, _beirut),
    ]
  ),
  (
    'MED-020',
    'Ventolin',
    'Salbutamol',
    '100 mcg',
    DosageForm.inhaler,
    10,
    0.5,
    null,
    [
      ('VE-007', 150, 12, 3.90, _levant),
    ]
  ),
  (
    'MED-021',
    'Zithromax',
    'Azithromycin',
    '250 mg',
    DosageForm.capsule,
    10,
    0.5,
    null,
    [
      ('ZI-002', 45, 16, 1.10, _beirut),
    ]
  ),
  (
    'MED-022',
    'Flagyl',
    'Metronidazole',
    '500 mg',
    DosageForm.tablet,
    10,
    0.3,
    null,
    [
      ('FL-005', 500, 30, 0.08, null),
    ]
  ),
];

Future<void> main(List<String> args) async {
  final todayArg = args.indexOf('--today');
  final outArg = args.indexOf('--out');
  final today =
      (todayArg >= 0 ? tryParseDate(args[todayArg + 1]) : null) ?? DateTime.now().dateOnly;
  final out = outArg >= 0 ? args[outArg + 1] : 'data/inventory.json';

  final rnd = Random(2026);
  final medicines = <Medicine>[];
  final transactions = <Transaction>[];

  for (final (id, brand, ingredient, strength, form, reorder, daily, notes, batches) in catalogue) {
    final created = today.subtract(const Duration(days: 120));
    final m = Medicine(
      id: id,
      brandName: brand,
      activeIngredient: ingredient,
      strength: strength,
      form: form,
      reorderLevel: reorder,
      notes: notes,
      createdAt: created,
    );
    for (final (lot, days, qty, cost, supplier) in batches) {
      final received = today.subtract(Duration(days: 20 + rnd.nextInt(60)));
      m.addBatch(Batch(
        lot: lot,
        expiry: today.add(Duration(days: days)),
        qty: qty,
        costPrice: cost,
        supplier: supplier,
        createdAt: received,
      ));
      transactions.add(Transaction(
        medicineId: id,
        type: TransactionType.restock,
        quantity: qty,
        allocations: [(lot: lot, quantity: qty)],
        value: qty * cost,
        timestamp: received,
      ));
    }
    // Sales history: one dispense record per sale over the last 45 days.
    // Adol sold ~4/day until it ran out 10 days ago.
    final rate = id == 'MED-005' ? 4.0 : daily;
    for (var d = 45; d >= 1; d--) {
      if (id == 'MED-005' && d < 10) break;
      var units = 0;
      for (var s = 0; s < 3; s++) {
        if (rnd.nextDouble() < rate / 3 - (rate / 3).floor()) units++;
        units += (rate / 3).floor();
      }
      if (units == 0) continue;
      transactions.add(Transaction(
        medicineId: id,
        type: TransactionType.dispense,
        quantity: units,
        timestamp: today.subtract(Duration(days: d)).add(Duration(hours: 9 + rnd.nextInt(10))),
      ));
    }
    medicines.add(m);
  }
  transactions.sort((a, b) => a.timestamp.compareTo(b.timestamp));

  await StorageService(out).save(medicines: medicines, transactions: transactions);
  stdout.writeln('Wrote ${medicines.length} medicines and ${transactions.length} '
      'transactions to $out (today = ${today.isoDate}).');
}
