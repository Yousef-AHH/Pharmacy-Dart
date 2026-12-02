// Feature 2: sealed classes + exhaustive switch.
import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

StockStatus statusOf(List<Batch> batches, {int reorderLevel = 10}) =>
    classify(batches, reorderLevel: reorderLevel, today: today);

void main() {
  group('classify (primary status)', () {
    test('InStock when plenty of stock and nothing near expiry', () {
      expect(statusOf([batch('A', 200, 50)]), isA<InStock>().having((s) => s.quantity, 'qty', 50));
    });

    test('LowStock at or below the reorder level', () {
      expect(statusOf([batch('A', 200, 10)]),
          isA<LowStock>().having((s) => s.remaining, 'remaining', 10));
    });

    test('ExpiringSoon when a batch expires within 30 days', () {
      expect(statusOf([batch('A', 12, 50)]),
          isA<ExpiringSoon>().having((s) => s.daysLeft, 'daysLeft', 12));
    });

    test('Expired when expired stock is still on the shelf', () {
      expect(statusOf([batch('OLD', -3, 5), batch('NEW', 200, 50)]),
          isA<Expired>().having((s) => s.lot, 'lot', 'OLD'));
    });

    test('OutOfStock when no usable units remain (even if expired ones do)', () {
      expect(statusOf([]), isA<OutOfStock>());
      expect(statusOf([batch('OLD', -3, 5)]), isA<OutOfStock>());
    });
  });

  group('classifyAll (every alert)', () {
    test('reports each expired and expiring lot plus low stock', () {
      final all =
          classifyAll([batch('OLD', -3, 5), batch('SOON', 5, 4)], reorderLevel: 10, today: today);
      expect(all.map((s) => s.runtimeType).toList(), equals([Expired, ExpiringSoon, LowStock]));
    });

    test('returns a single InStock when nothing needs attention', () {
      final all = classifyAll([batch('A', 200, 50)], reorderLevel: 10, today: today);
      expect(all, hasLength(1));
      expect(all.single, isA<InStock>());
    });
  });

  group('exhaustive switch over the sealed hierarchy', () {
    final every = <StockStatus>[
      const InStock(5),
      const LowStock(2, reorderLevel: 10),
      const ExpiringSoon(3, lot: 'L', quantity: 1),
      Expired(today, lot: 'L', quantity: 1),
      const OutOfStock(),
    ];

    test('every subtype has a label, a severity and a detail', () {
      expect(every.map((s) => s.label).toSet(), hasLength(5));
      expect(every.map((s) => s.severity).toList(), equals([0, 2, 1, 4, 3]));
      for (final s in every) {
        expect(s.detail, isNotEmpty);
      }
    });

    test('a local switch with no default compiles because all cases are covered', () {
      // If a sixth subtype were added to StockStatus, this would not compile.
      String icon(StockStatus s) => switch (s) {
            InStock() => 'ok',
            LowStock() => 'low',
            ExpiringSoon() => 'soon',
            Expired() => 'bad',
            OutOfStock() => 'none',
          };
      expect(every.map(icon).toList(), equals(['ok', 'low', 'soon', 'bad', 'none']));
    });

    test('ExpiringSoon(daysLeft: 0) matches the constant pattern case', () {
      expect(const ExpiringSoon(0, lot: 'L', quantity: 3).detail, contains('TODAY'));
    });

    test('CLI colours are chosen by an exhaustive switch', () {
      Ansi.enabled = false;
      for (final s in every) {
        expect(PharmacyCli.colourFor(s, 'x'), equals('x'));
      }
    });
  });
}
