// Error-handling deep-dive: custom exceptions in a sealed hierarchy.
import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('Custom exceptions', () {
    test('every domain error is a PharmacyException (and an Exception)', () {
      final errors = <PharmacyException>[
        InsufficientStockException(medicineId: 'M', requested: 5, available: 2),
        ExpiredBatchException(medicineId: 'M', lot: 'L', expiry: today),
        InvalidQuantityException(-1),
        MedicineNotFoundException('M'),
        DuplicateEntryException('M'),
        StorageException('f.json', 'boom'),
      ];
      for (final e in errors) {
        expect(e, isA<Exception>());
        // describeError is an exhaustive switch: one message per subtype.
        expect(PharmacyCli.describeError(e), isNotEmpty);
      }
      expect(errors.map(PharmacyCli.describeError).toSet(), hasLength(6));
    });

    test('InsufficientStockException with nothing left reads as "out of stock"', () {
      final msg = PharmacyCli.describeError(
          InsufficientStockException(medicineId: 'M', requested: 5, available: 0));
      expect(msg, startsWith('Out of stock'));
    });

    test('duplicate medicine ids and lot numbers are rejected', () {
      final inv = sampleInventory();
      expect(() => inv.add(medicine('MED-001', 'Copy')), throwsA(isA<DuplicateEntryException>()));
      expect(() => inv.addBatch('MED-001', batch('P-SOON', 50, 1)),
          throwsA(isA<DuplicateEntryException>()));
    });

    test('negative reorder levels and costs are invalid', () {
      expect(() => sampleInventory().update('MED-001', reorderLevel: -1),
          throwsA(isA<InvalidQuantityException>()));
      expect(() => Batch(lot: 'L', expiry: today, qty: 1, costPrice: -0.5),
          throwsA(isA<InvalidQuantityException>()));
    });

    test('an exception thrown inside an async function travels through its Future', () async {
      Future<int> asyncDispense() async {
        await Future<void>.delayed(Duration.zero); // a real suspension point
        sampleInventory().dispense('MED-004', 1); // Adol: out of stock
        return 1;
      }

      await expectLater(asyncDispense(), throwsA(isA<InsufficientStockException>()));
    });

    test('a failed operation leaves the inventory unchanged', () {
      final inv = sampleInventory();
      final before = inv.require('MED-002').totalQuantity;
      try {
        inv.dispense('MED-002', 1000);
      } on InsufficientStockException catch (e) {
        expect(e.available, equals(60));
      }
      expect(inv.require('MED-002').totalQuantity, equals(before));
    });
  });
}
