// Core logic: substitute search, search and reorder prediction.
import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('Substitutes by active ingredient', () {
    test('"paracetamol" finds every brand, best stocked first', () {
      final subs = sampleInventory().findSubstitutes('paracetamol');
      expect([for (final s in subs) s.medicine.brandName],
          equals(['Panadol', 'Doliprane', 'Fevadol', 'Adol']));
      expect([for (final s in subs) s.inStock], equals([130, 60, 15, 0]));
    });

    test('US name "acetaminophen" finds the same medicines', () {
      expect(sampleInventory().findSubstitutes('Acetaminophen'), hasLength(4));
    });

    test('substitutesFor excludes the medicine itself', () {
      final subs = sampleInventory().substitutesFor('MED-004');
      expect(subs.map((s) => s.medicine.id), isNot(contains('MED-004')));
      expect(subs, hasLength(3));
    });

    test('unknown ingredient gives an empty list', () {
      expect(sampleInventory().findSubstitutes('unobtainium'), isEmpty);
    });
  });

  group('Search', () {
    test('matches brand, ingredient and id, ignoring case', () {
      final inv = sampleInventory();
      expect(inv.search('IBU').map((m) => m.brandName), equals(['Brufen']));
      expect(inv.search('med-003').single.brandName, equals('Fevadol'));
      expect(inv.search(''), hasLength(5));
    });
  });

  group('Reorder prediction', () {
    InventoryService withSales(int unitsPerDay, int days, {int stock = 40}) {
      final inv = InventoryService(clock: () => today)
        ..add(medicine('M', 'Seller', reorderLevel: 10, batches: [batch('L', 300, stock)]));
      // Build a sales history of [days] restock+dispense pairs. Stock stays
      // at [stock]; the fixed clock stamps every sale with "today".
      for (var d = days; d >= 1; d--) {
        inv.addBatch('M', batch('R$d', 300, unitsPerDay));
        inv.dispense('M', unitsPerDay);
      }
      return inv;
    }

    test('average daily sales over the window', () {
      final inv = withSales(4, 30);
      // all 30 dispenses are timestamped "today" by the fixed clock, so the
      // average is 120 units / 30-day window.
      expect(inv.averageDailySales('M'), closeTo(4.0, 1e-9));
    });

    test('suggests an order when stock is at or below the reorder point', () {
      final inv = withSales(4, 30, stock: 20); // 20 left, sells 4/day
      // reorderPoint = max(reorderLevel 10, ceil(4 * 7 lead days)) = 28 >= 20
      final [s] = inv.reorderSuggestions();
      expect(s.medicine.id, equals('M'));
      expect(s.daysOfCover, closeTo(5, 1e-9));
      // target = max(ceil(4 * (7 + 30)), 10) + 10 = 158 ; order = 158 - 20
      expect(s.suggestedQty, equals(138));
    });

    test('no suggestion when stock covers the lead time comfortably', () {
      final inv = withSales(1, 30, stock: 200);
      expect(inv.reorderSuggestions(), isEmpty);
    });

    test('out-of-stock medicine with no sales history is still flagged', () {
      final [s] =
          (InventoryService(clock: () => today)..add(medicine('Z', 'Empty'))).reorderSuggestions();
      expect(s.daysOfCover, isNull);
      expect(s.suggestedQty, equals(20)); // max(0,10)+10 - 0
    });
  });
}
