// Core logic: First-Expiry-First-Out dispensing.
import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('FEFO dispensing', () {
    test('takes units from the batch that expires first', () {
      final inv = sampleInventory();
      final r = inv.dispense('MED-001', 10);
      expect(r.allocations, equals([(lot: 'P-SOON', quantity: 10)]));
      expect(inv.require('MED-001').batchByLot('P-SOON')!.quantity, equals(20));
      expect(inv.require('MED-001').batchByLot('P-LATE')!.quantity, equals(100));
    });

    test('moves on to the next batch when the first runs out', () {
      final inv = sampleInventory();
      final r = inv.dispense('MED-001', 45);
      expect(r.dispensed, equals(45));
      expect(r.shortfall, equals(0));
      expect(r.allocations, equals([(lot: 'P-SOON', quantity: 30), (lot: 'P-LATE', quantity: 15)]));
    });

    test('removes batches that were emptied', () {
      final inv = sampleInventory();
      inv.dispense('MED-001', 30);
      expect(inv.require('MED-001').batchByLot('P-SOON'), isNull);
    });

    test('never dispenses expired stock, even though it expires first', () {
      final inv = sampleInventory();
      final r = inv.dispense('MED-002', 10);
      expect(r.allocations, equals([(lot: 'D-NEW', quantity: 10)]));
      expect(inv.require('MED-002').batchByLot('D-OLD')!.quantity, equals(24));
    });

    test('rejects a sale when only expired stock is left', () {
      final m = medicine('X', 'Expired only', batches: [batch('E-1', -1, 50)]);
      expect(
        () => fefoDispense(m.mutableBatches, 5, today: today, medicineId: 'X'),
        throwsA(isA<ExpiredBatchException>().having((e) => e.lot, 'lot', 'E-1')),
      );
      expect(m.batchByLot('E-1')!.quantity, equals(50), reason: 'nothing may be taken');
    });

    test('a product expiring today can still be sold today', () {
      final m = medicine('X', 'Last day', batches: [batch('T-0', 0, 5)]);
      final r = fefoDispense(m.mutableBatches, 5, today: today);
      expect(r.dispensed, equals(5));
    });

    test('throws InsufficientStockException and takes nothing when short', () {
      final inv = sampleInventory();
      expect(
        () => inv.dispense('MED-003', 16),
        throwsA(isA<InsufficientStockException>()
            .having((e) => e.requested, 'requested', 16)
            .having((e) => e.available, 'available', 15)),
      );
      expect(inv.require('MED-003').totalQuantity, equals(15));
      expect(inv.transactions.where((t) => t.type == TransactionType.dispense), isEmpty);
    });

    test('partial dispense takes what exists and reports the shortfall', () {
      final inv = sampleInventory();
      final (:dispensed, :shortfall, allocations: _) =
          inv.dispense('MED-003', 20, allowPartial: true);
      expect(dispensed, equals(15));
      expect(shortfall, equals(5));
    });

    test('rejects zero and negative quantities', () {
      final inv = sampleInventory();
      expect(() => inv.dispense('MED-001', 0), throwsA(isA<InvalidQuantityException>()));
      expect(() => inv.dispense('MED-001', -3), throwsA(isA<InvalidQuantityException>()));
    });

    test('batches stay in FEFO order whatever order they are received in', () {
      final m = medicine('X', 'Order', batches: [
        batch('C', 90, 1),
        batch('A', 10, 1),
        batch('D', 120, 1),
        batch('B', 10, 1), // same date as A: tie broken by lot
      ]);
      expect([for (final b in m.batches) b.lot], equals(['A', 'B', 'C', 'D']));
    });

    test('logs a dispense transaction with the lots used', () {
      final inv = sampleInventory();
      inv.dispense('MED-001', 35);
      final t = inv.transactions.last;
      expect(t.type, equals(TransactionType.dispense));
      expect(t.quantity, equals(35));
      expect(t.allocations, hasLength(2));
    });
  });
}
