// Feature 7: collection-if / collection-for / spread (alerts and reports).
import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('Alerts built with collection for/if', () {
    test('contains one entry per problem, most urgent first', () {
      final alerts = sampleInventory().alerts();
      final kinds = [for (final a in alerts) '${a.medicine.brandName}:${a.status.label}'];
      expect(
          kinds,
          equals([
            'Doliprane:EXPIRED',
            'Adol:OUT OF STOCK',
            'Fevadol:LOW STOCK',
            'Panadol:EXPIRING SOON',
          ]));
    });

    test('InStock medicines produce no alert', () {
      final alerts = sampleInventory().alerts();
      expect(alerts.any((a) => a.medicine.brandName == 'Brufen'), isFalse);
      expect(alerts.any((a) => a.status is InStock), isFalse);
    });
  });

  group('Report lines built with if / for / spread', () {
    test('include the summary and a reorder section', () {
      final lines = sampleInventory().reportLines();
      expect(lines.first, equals('Inventory report for 2026-12-02'));
      expect(lines, contains('  Medicines:              5'));
      expect(lines, contains('Reorder suggestions:'));
      expect(lines.any((l) => l.contains('Expired stock is still on the shelf')), isTrue);
    });

    test('the optional lines disappear when not needed', () {
      final inv = InventoryService(clock: () => today)
        ..add(medicine('X', 'Plenty', batches: [batch('A', 300, 500)]));
      final lines = inv.reportLines();
      expect(lines, contains('No reorders needed.'));
      expect(lines.any((l) => l.contains('Expired stock')), isFalse);
    });
  });
}
