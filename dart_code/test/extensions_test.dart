// Feature 4: extension methods on DateTime, Iterable<Batch> and String.
import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('DateTime extensions', () {
    test('daysUntil counts whole calendar days', () {
      expect(inDays(10).daysUntil(today), equals(10));
      expect(inDays(-4).daysUntil(today), equals(-4));
      // Time of day is ignored.
      expect(
          DateTime.utc(2026, 12, 3, 23, 59).daysUntil(DateTime.utc(2026, 12, 2, 0, 1)), equals(1));
    });

    test('isExpiringSoon includes today and the last day of the window', () {
      expect(inDays(0).isExpiringSoon(from: today), isTrue);
      expect(inDays(30).isExpiringSoon(from: today), isTrue);
      expect(inDays(31).isExpiringSoon(from: today), isFalse);
      expect(inDays(-1).isExpiringSoon(from: today), isFalse);
      expect(inDays(60).isExpiringSoon(withinDays: 90, from: today), isTrue);
    });

    test('isExpiredOn: expiring today is not yet expired', () {
      expect(inDays(0).isExpiredOn(today), isFalse);
      expect(inDays(-1).isExpiredOn(today), isTrue);
    });

    test('isoDate and strict parsing round-trip', () {
      expect(today.isoDate, equals('2026-12-02'));
      expect(tryParseDate('2026-12-02'), equals(today));
      expect(tryParseDate('2027-02-30'), isNull);
      expect(tryParseDate('2027-13-01'), isNull);
    });
  });

  group('Iterable<Batch> extensions', () {
    final batches = [batch('OLD', -1, 5, cost: 2), batch('A', 20, 10, cost: 1), batch('B', 90, 7)];

    test('totalQuantity / usableQuantity / totalValue', () {
      expect(batches.totalQuantity, equals(22));
      expect(batches.usableQuantity(today), equals(17));
      expect(batches.usableOn(today).totalValue, closeTo(17, 1e-9));
      expect(batches.expiredOn(today).totalValue, closeTo(10, 1e-9));
    });

    test('sortedByExpiry and earliestExpiring', () {
      expect(
          batches.reversed.sortedByExpiry().map((b) => b.lot).toList(), equals(['OLD', 'A', 'B']));
      expect(batches.usableOn(today).earliestExpiring!.lot, equals('A'));
    });
  });

  group('String extensions', () {
    test('normalized lower-cases, strips accents and punctuation', () {
      expect('  Doliprane®  500 '.normalized, equals('doliprane 500'));
      expect('Paracétamol'.normalized, equals('paracetamol'));
    });

    test('canonicalIngredient maps regional synonyms', () {
      expect('Acetaminophen'.canonicalIngredient, equals('paracetamol'));
      expect('Albuterol'.canonicalIngredient, equals('salbutamol'));
      expect(
          'Amoxicillin/Clavulanic acid'.canonicalIngredient, equals('amoxicillin clavulanic acid'));
    });

    test('looselyContains and fit', () {
      expect('Panadol Baby'.looselyContains('BABY'), isTrue);
      expect('abc'.fit(5), equals('abc  '));
      expect('abcdefgh'.fit(5), equals('abcd~'));
    });
  });
}
