// Feature 1: sound null safety (?, ??, ?., !, late).
import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('Null safety', () {
    test('findById returns null for an unknown id (Medicine?)', () {
      final inv = sampleInventory();
      final Medicine? found = inv.findById('NOPE');
      expect(found, isNull);
      // ?. and ?? let the caller handle "not found" without a crash.
      expect(found?.brandName ?? 'not found', equals('not found'));
    });

    test('findById is case-insensitive and returns a value when present', () {
      final found = sampleInventory().findById('med-001');
      expect(found, isNotNull);
      expect(found!.brandName, equals('Panadol'));
    });

    test('require turns "not found" into a typed exception', () {
      expect(() => sampleInventory().require('NOPE'),
          throwsA(isA<MedicineNotFoundException>().having((e) => e.id, 'id', 'NOPE')));
    });

    test('optional supplier and notes default to null and are omitted from JSON', () {
      final b = batch('L1', 30, 5);
      expect(b.supplier, isNull);
      expect(b.toJson().containsKey('supplier'), isFalse);
      final m = medicine('X', 'No notes');
      expect(m.notes, isNull);
      expect(m.toJson().containsKey('notes'), isFalse);
    });

    test('fromJson tolerates missing optional fields', () {
      final m = Medicine.fromJson({
        'id': 'MED-9',
        'brandName': 'Fevadol',
        'activeIngredient': 'Paracetamol',
      });
      expect(m.notes, isNull);
      expect(m.strength, equals(''));
      expect(m.reorderLevel, equals(10)); // ?? default
      expect(m.form, equals(DosageForm.tablet));
      expect(m.batches, isEmpty);
    });

    test('nullable results from extension getters are handled with ?.', () {
      final empty = medicine('X', 'Empty');
      expect(empty.batches.earliestExpiring?.lot, isNull);
      expect(tryParseDate('not a date'), isNull);
    });

    test('a late field is initialised by the mixin before use', () {
      expect(batch('L1', 30, 5).createdAt, isA<DateTime>());
    });
  });
}
