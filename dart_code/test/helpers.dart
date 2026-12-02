// Shared fixtures for the tests. Every test uses a FIXED "today" so results
// never depend on the date the tests are run.

import 'package:pharmacy_tracker/pharmacy_tracker.dart';

final today = DateTime.utc(2026, 12, 2);

DateTime inDays(int days) => today.add(Duration(days: days));

Batch batch(String lot, int expiresInDays, int qty, {double cost = 1.0, String? supplier}) =>
    Batch(lot: lot, expiry: inDays(expiresInDays), qty: qty, costPrice: cost, supplier: supplier);

Medicine medicine(
  String id,
  String brand, {
  String ingredient = 'Paracetamol',
  int reorderLevel = 10,
  List<Batch> batches = const [],
}) =>
    Medicine(
      id: id,
      brandName: brand,
      activeIngredient: ingredient,
      strength: '500 mg',
      form: DosageForm.tablet,
      reorderLevel: reorderLevel,
      batches: batches,
      createdAt: today.subtract(const Duration(days: 90)),
    );

/// A small inventory with the paracetamol family plus one ibuprofen.
InventoryService sampleInventory() => InventoryService(clock: () => today)
  ..add(medicine('MED-001', 'Panadol', reorderLevel: 20, batches: [
    batch('P-LATE', 200, 100, cost: 0.06),
    batch('P-SOON', 10, 30, cost: 0.06),
  ]))
  ..add(medicine('MED-002', 'Doliprane', reorderLevel: 20, batches: [
    batch('D-OLD', -5, 24, cost: 0.05),
    batch('D-NEW', 300, 60, cost: 0.05),
  ]))
  ..add(medicine('MED-003', 'Fevadol', reorderLevel: 20, batches: [
    batch('F-1', 400, 15, cost: 0.04),
  ]))
  ..add(medicine('MED-004', 'Adol'))
  ..add(medicine('MED-005', 'Brufen', ingredient: 'Ibuprofen', batches: [
    batch('B-1', 500, 80, cost: 0.09),
  ]));
