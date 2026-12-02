// Feature 6: the Timestamped mixin shared by Medicine, Batch and Transaction.
import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('Timestamped mixin', () {
    test('all three model classes mix it in', () {
      final things = <Object>[
        medicine('X', 'A'),
        batch('L', 10, 1),
        Transaction(medicineId: 'X', type: TransactionType.restock, quantity: 1),
      ];
      for (final t in things) {
        expect(t, isA<Timestamped>());
      }
    });

    test('updatedAt falls back to createdAt until the object is touched', () {
      final created = DateTime.utc(2026, 1, 1);
      final b = Batch(lot: 'L', expiry: inDays(10), qty: 5, costPrice: 1, createdAt: created);
      expect(b.updatedAt, equals(created));
      b.take(1); // modifies state -> touch()
      expect(b.updatedAt.isAfter(created), isTrue);
      expect(b.createdAt, equals(created));
    });

    test('state held by the mixin survives a JSON round-trip', () {
      final created = DateTime.utc(2026, 3, 4, 5, 6);
      final m = Medicine(
          id: 'X',
          brandName: 'A',
          activeIngredient: 'b',
          strength: '',
          form: DosageForm.tablet,
          createdAt: created);
      final copy = Medicine.fromJson(m.toJson());
      expect(copy.createdAt, equals(created));
    });

    test('a transaction timestamp is the mixin createdAt', () {
      final t = Transaction(
          medicineId: 'X', type: TransactionType.dispense, quantity: 2, timestamp: today);
      expect(t.timestamp, equals(t.createdAt));
    });
  });
}
