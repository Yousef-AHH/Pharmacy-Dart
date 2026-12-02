// Feature 5: async/await + Future (JSON persistence) and error propagation.
import 'dart:io';

import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  late Directory dir;
  late String path;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('pharmacy_test_');
    path = '${dir.path}/inventory.json';
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  group('StorageService', () {
    test('save then load restores medicines, batches and history', () async {
      final original = InventoryService(storage: StorageService(path), clock: () => today);
      for (final m in sampleInventory().medicines) {
        original.add(m);
      }
      original.dispense('MED-001', 12);
      await original.save();

      final reloaded = InventoryService(storage: StorageService(path), clock: () => today);
      await reloaded.load();
      expect(reloaded.length, equals(5));
      expect(reloaded.require('MED-001').totalQuantity, equals(118));
      expect(reloaded.require('MED-002').batchByLot('D-OLD')!.expiry, equals(inDays(-5)));
      expect(reloaded.transactions, hasLength(1));
      expect(
          reloaded.transactions.single.allocations.single, equals((lot: 'P-SOON', quantity: 12)));
      expect(File('$path.tmp').existsSync(), isFalse, reason: 'temp file cleaned up');
    });

    test('a missing file loads as an empty inventory', () async {
      final snap = await StorageService('${dir.path}/none.json').load();
      expect(snap.medicines, isEmpty);
      expect(snap.transactions, isEmpty);
    });

    test('invalid JSON arrives as a failed Future -> StorageException', () async {
      await File(path).writeAsString('{ not json');
      await expectLater(StorageService(path).load(), throwsA(isA<StorageException>()));
    });

    test('a field of the wrong type is reported, not a crash', () async {
      await File(path).writeAsString(
          '{"medicines":[{"id":"X","brandName":5,"activeIngredient":"a"}],"transactions":[]}');
      await expectLater(
        StorageService(path).load(),
        throwsA(
            isA<StorageException>().having((e) => e.message, 'message', contains('wrong type'))),
      );
    });

    test('try/catch around await catches the async error', () async {
      await File(path).writeAsString('[]');
      String outcome;
      try {
        await StorageService(path).load();
        outcome = 'loaded';
      } on StorageException {
        outcome = 'caught';
      }
      expect(outcome, equals('caught'));
    });

    test('the busy flag is released in finally even after an error', () async {
      final storage = StorageService(path);
      await File(path).writeAsString('oops');
      await expectLater(storage.load(), throwsA(isA<StorageException>()));
      expect(storage.isBusy, isFalse);
    });

    test('overlapping operations are refused while one is in flight', () async {
      final storage = StorageService(path);
      final first = storage.save(medicines: [], transactions: []);
      expect(() => storage.save(medicines: [], transactions: []), throwsA(isA<StateError>()));
      await first;
    });

    test('an inventory without storage cannot be saved', () {
      expect(() => sampleInventory().save(), throwsA(isA<StateError>()));
    });
  });
}
