// Feature 3: records + pattern matching / destructuring.
import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('Records', () {
    test('dispense returns a named record that can be destructured', () {
      final (:dispensed, :shortfall, :allocations) = sampleInventory().dispense('MED-001', 30);
      expect(dispensed, equals(30));
      expect(shortfall, equals(0));
      expect(allocations.single, equals((lot: 'P-SOON', quantity: 30)));
    });

    test('records compare by value', () {
      expect((lot: 'A', quantity: 1), equals((lot: 'A', quantity: 1)));
      expect((lot: 'A', quantity: 1) == (lot: 'A', quantity: 2), isFalse);
    });

    test('summary returns (totalValue, expiredLoss)', () {
      final (:totalValue, :expiredLoss) = sampleInventory().summary();
      // usable: Panadol 130*0.06 + Doliprane 60*0.05 + Fevadol 15*0.04 + Brufen 80*0.09
      expect(totalValue, closeTo(7.8 + 3.0 + 0.6 + 7.2, 1e-9));
      // expired on shelf: Doliprane D-OLD 24 * 0.05
      expect(expiredLoss, closeTo(1.2, 1e-9));
    });

    test('write-off returns a record and moves the loss into history', () {
      final inv = sampleInventory();
      final (:batches, :units, :value) = inv.writeOffExpired();
      expect((batches, units), equals((1, 24)));
      expect(value, closeTo(1.2, 1e-9));
      expect(inv.summary().expiredLoss, closeTo(1.2, 1e-9), reason: 'loss is still reported');
      expect(inv.require('MED-002').batchByLot('D-OLD'), isNull);
    });

    test('if-case map pattern destructures JSON safely', () {
      final t = Transaction.fromJson({
        'medicineId': 'MED-1',
        'type': 'dispense',
        'quantity': 3,
        'allocations': [
          {'lot': 'A', 'quantity': 2},
          {'lot': 'B', 'quantity': 1},
          {'unexpected': true}, // does not match the pattern: skipped
        ],
        'timestamp': '2026-12-01T10:00:00Z',
      });
      expect(t.allocations, equals([(lot: 'A', quantity: 2), (lot: 'B', quantity: 1)]));
    });
  });
}
