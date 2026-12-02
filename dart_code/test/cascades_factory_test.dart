// Feature 8: cascades, named parameters and factory constructors.
import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('Cascades', () {
    test('several adds on one object without repeating its name', () {
      final inv = InventoryService(clock: () => today)
        ..add(medicine('A1', 'One'))
        ..add(medicine('A2', 'Two'))
        ..add(medicine('A3', 'Three'));
      expect(inv.length, equals(3));
    });

    test('update uses a cascade to set only the given fields', () {
      final inv = sampleInventory();
      inv.update('MED-001', reorderLevel: 55, notes: 'Top seller');
      final m = inv.require('MED-001');
      expect((m.reorderLevel, m.notes, m.brandName), equals((55, 'Top seller', 'Panadol')));
    });
  });

  group('Named parameters', () {
    test('Batch(lot:, expiry:, qty:) reads like a sentence and checks its input', () {
      final b = Batch(lot: 'A12', expiry: DateTime.utc(2027, 3, 31), qty: 100, costPrice: 1.5);
      expect(b.quantity, equals(100));
      expect(() => Batch(lot: 'A12', expiry: today, qty: -1, costPrice: 1),
          throwsA(isA<InvalidQuantityException>()));
      expect(() => Batch(lot: ' ', expiry: today, qty: 1, costPrice: 1),
          throwsA(isA<ArgumentError>()));
    });
  });

  group('Factory constructors', () {
    test('Medicine.fromJson rebuilds batches in FEFO order', () {
      final m = Medicine.fromJson({
        'id': 'MED-1',
        'brandName': 'Panadol',
        'activeIngredient': 'Paracetamol',
        'strength': '500 mg',
        'form': 'tablet',
        'reorderLevel': 40,
        'batches': [
          {'lot': 'LATE', 'expiry': '2027-06-01', 'quantity': 10, 'costPrice': 0.06},
          {
            'lot': 'SOON',
            'expiry': '2027-01-01',
            'quantity': 5,
            'costPrice': 0.06,
            'supplier': 'Cedar'
          },
        ],
      });
      expect(m.batches.map((b) => b.lot).toList(), equals(['SOON', 'LATE']));
      expect(m.batches.first.supplier, equals('Cedar'));
    });

    test('fromJson rejects an unknown dosage form', () {
      expect(
          () => Medicine.fromJson(
              {'id': 'X', 'brandName': 'a', 'activeIngredient': 'b', 'form': 'pill'}),
          throwsA(isA<FormatException>()));
    });

    test('toJson -> fromJson round-trip keeps every field', () {
      final m = sampleInventory().require('MED-002')..notes = 'n';
      final copy = Medicine.fromJson(m.toJson());
      expect(copy.toJson(), equals(m.toJson()));
    });
  });
}
