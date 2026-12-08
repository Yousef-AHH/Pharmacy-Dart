// The GUI: every action the page can take, driven over real HTTP against a
// GuiServer on a free port, with a fixed "today" (helpers.dart).
//
// The API returns decoded JSON, so the assertions index into dynamic maps.
// ignore_for_file: avoid_dynamic_calls

import 'dart:convert';
import 'dart:io';

import 'package:pharmacy_tracker/gui/gui_server.dart';
import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  late Directory dir;
  late InventoryService inventory;
  late GuiServer gui;
  late HttpServer server;
  final client = HttpClient();

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('pharmacy_gui_test_');
    inventory = InventoryService(
        storage: StorageService('${dir.path}/inventory.json'),
        clock: () => today);
    for (final m in sampleInventory().medicines) {
      inventory.add(m);
    }
    gui = GuiServer(inventory);
    server = await gui.start(port: 0);
  });

  tearDown(() async {
    await gui.close();
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  tearDownAll(() => client.close(force: true));

  /// Returns (HTTP status, decoded JSON body).
  Future<(int, dynamic)> call(String method, String path,
      [Object? body]) async {
    final req = await client.open(method, '127.0.0.1', server.port, path);
    if (body != null) {
      req.headers.contentType = ContentType.json;
      req.write(body is String ? body : jsonEncode(body));
    }
    final res = await req.close();
    final text = await utf8.decodeStream(res);
    final isJson = res.headers.contentType?.mimeType == 'application/json';
    return (res.statusCode, isJson ? jsonDecode(text) : text);
  }

  Future<(int, dynamic)> post(String action, [Object? body]) =>
      call('POST', '/api/$action', body ?? <String, Object?>{});

  Future<Map<String, dynamic>> state() async =>
      (await call('GET', '/api/state')).$2 as Map<String, dynamic>;

  Future<Map<String, dynamic>> med(String id) async =>
      ((await state())['medicines'] as List).firstWhere((m) => m['id'] == id)
          as Map<String, dynamic>;

  Map<String, Object?> batchBody(String id,
          {String lot = 'NEW-1',
          String expiry = '2027-03-25',
          Object qty = 20,
          Object cost = 3}) =>
      {
        'id': id,
        'lot': lot,
        'expiry': expiry,
        'quantity': qty,
        'costPrice': cost
      };

  group('page and routing', () {
    test('/ serves the HTML page', () async {
      final (status, body) = await call('GET', '/');
      expect(status, 200);
      expect(body, startsWith('<!DOCTYPE html>'));
    });

    test('unknown route is 404, unknown action and bad JSON are 400', () async {
      expect((await call('GET', '/nope')).$1, 404);
      expect((await post('explode')).$1, 400);
      expect((await call('POST', '/api/dispense', '{not json')).$1, 400);
      expect((await call('POST', '/api/dispense', '[1, 2]')).$1, 400);
    });
  });

  group('status shown in the inventory', () {
    test(
        'a fresh batch shows In stock even while an old expired lot is on the shelf',
        () async {
      // The reported bug: Doliprane has expired lot D-OLD (24) and good lot D-NEW (60).
      final m = await med('MED-002');
      expect(m['status']['label'], 'IN STOCK');
      expect(m['expiredUnits'], 24);
      expect(m['usable'], 60);
    });

    test('adding a batch to an out-of-stock medicine makes it In stock',
        () async {
      expect((await med('MED-004'))['status']['label'], 'OUT OF STOCK');
      final (status, _) = await post('batch', batchBody('MED-004', qty: 50));
      expect(status, 200);
      final m = await med('MED-004');
      expect(m['status']['label'], 'IN STOCK');
      expect(m['usable'], 50);
    });

    test(
        'a medicine with only expired stock is Out of stock with units to remove',
        () async {
      inventory
          .add(medicine('MED-010', 'Oldol', batches: [batch('X-1', -3, 12)]));
      final m = await med('MED-010');
      expect(m['status']['label'], 'OUT OF STOCK');
      expect(m['expiredUnits'], 12);
      expect(m['usable'], 0);
    });

    test('small fresh batch on top of an expired lot is Low stock, not Expired',
        () async {
      inventory.add(medicine('MED-011', 'Amoxil',
          reorderLevel: 20,
          ingredient: 'Amoxicillin',
          batches: [batch('AM-012', -5, 30)]));
      await post('batch', batchBody('MED-011', qty: 20));
      final m = await med('MED-011');
      expect(m['status']['label'], 'LOW STOCK');
      expect(m['expiredUnits'], 30);
    });

    test('a lot inside the warning window is Expiring soon', () async {
      inventory
          .add(medicine('MED-012', 'Soonol', batches: [batch('S-1', 5, 50)]));
      final m = await med('MED-012');
      expect(m['status']['label'], 'EXPIRING SOON');
      expect(m['status']['level'], 'warn');
    });

    test('the Alerts list still reports the expired lot', () async {
      final alerts = (await state())['alerts'] as List;
      expect(alerts.any((a) => a['id'] == 'MED-002' && a['label'] == 'EXPIRED'),
          isTrue);
    });

    test('write-off clears expired units and their alerts', () async {
      final (status, body) = await post('writeoff');
      expect(status, 200);
      expect(body['message'], contains('1 lot(s), 24 unit(s)'));
      expect((await med('MED-002'))['expiredUnits'], 0);
      final alerts = (await state())['alerts'] as List;
      expect(alerts.where((a) => a['label'] == 'EXPIRED'), isEmpty);
      // Second write-off has nothing to do.
      expect((await post('writeoff')).$2['message'],
          'No expired stock to write off.');
    });
  });

  group('dispense', () {
    test('takes from the lot that expires first', () async {
      final (status, body) =
          await post('dispense', {'id': 'MED-001', 'quantity': 40});
      expect(status, 200);
      expect(
          body['message'], contains('30 from lot P-SOON, 10 from lot P-LATE'));
      expect((await med('MED-001'))['usable'], 90);
    });

    test('never sells the expired lot', () async {
      final (_, body) =
          await post('dispense', {'id': 'MED-002', 'quantity': 10});
      expect(body['message'], contains('10 from lot D-NEW'));
      expect((await med('MED-002'))['expiredUnits'], 24);
    });

    test('going down to the reorder level turns the status Low stock',
        () async {
      await post('dispense',
          {'id': 'MED-003', 'quantity': 0 + 5}); // 15 -> 10, level 20
      expect((await med('MED-003'))['status']['label'], 'LOW STOCK');
    });

    test('selling everything turns the status Out of stock', () async {
      await post('dispense', {'id': 'MED-005', 'quantity': 80});
      expect((await med('MED-005'))['status']['label'], 'OUT OF STOCK');
    });

    test('more than in stock is refused and nothing is taken', () async {
      final (status, body) =
          await post('dispense', {'id': 'MED-003', 'quantity': 16});
      expect(status, 400);
      expect(body['error'], contains('only 15'));
      expect((await med('MED-003'))['usable'], 15);
    });

    test('only expired stock left is refused with a reason', () async {
      inventory
          .add(medicine('MED-010', 'Oldol', batches: [batch('X-1', -3, 12)]));
      final (status, body) =
          await post('dispense', {'id': 'MED-010', 'quantity': 1});
      expect(status, 400);
      expect(body['error'], contains('X-1'));
    });

    test('bad quantities and unknown medicines are refused', () async {
      for (final q in [0, -3, 'abc', '', 2.5, null]) {
        final (status, _) =
            await post('dispense', {'id': 'MED-001', 'quantity': q});
        expect(status, 400, reason: 'quantity $q');
      }
      expect(
          (await post('dispense', {'id': 'MED-999', 'quantity': 1})).$1, 400);
      expect((await post('dispense', {'quantity': 1})).$1, 400);
      expect((await med('MED-001'))['usable'], 130);
    });

    test('quantity sent as text by the form is accepted', () async {
      final (status, _) =
          await post('dispense', {'id': 'MED-001', 'quantity': ' 3 '});
      expect(status, 200);
      expect((await med('MED-001'))['usable'], 127);
    });
  });

  group('add batch', () {
    test('goes into FEFO position and is dispensed first if it expires first',
        () async {
      await post('batch',
          batchBody('MED-001', lot: 'P-FIRST', expiry: '2026-12-05', qty: 5));
      final lots = [
        for (final b in (await med('MED-001'))['batches'] as List) b['lot']
      ];
      expect(lots.first, 'P-FIRST');
      final (_, body) =
          await post('dispense', {'id': 'MED-001', 'quantity': 7});
      expect(
          body['message'], contains('5 from lot P-FIRST, 2 from lot P-SOON'));
    });

    test('form values arrive as text and are accepted', () async {
      final (status, _) =
          await post('batch', batchBody('MED-004', qty: '20', cost: '0.45'));
      expect(status, 200);
      final b = (await med('MED-004'))['batches'][0];
      expect(b['costPrice'], 0.45);
      expect(b['supplier'], isNull);
    });

    test('expiry today is accepted, yesterday is refused', () async {
      expect(
          (await post('batch',
                  batchBody('MED-004', lot: 'T', expiry: '2026-12-02')))
              .$1,
          200);
      final (status, body) = await post(
          'batch', batchBody('MED-004', lot: 'Y', expiry: '2026-12-01'));
      expect(status, 400);
      expect(body['error'], contains('already expired'));
    });

    test('invalid input is refused and stock is unchanged', () async {
      final bad = [
        batchBody('MED-004', lot: ''),
        batchBody('MED-004', lot: '   '),
        batchBody('MED-004', expiry: '2027-02-30'),
        batchBody('MED-004', expiry: '25/03/2027'),
        batchBody('MED-004', expiry: ''),
        batchBody('MED-004', qty: 0),
        batchBody('MED-004', qty: -5),
        batchBody('MED-004', qty: 'many'),
        batchBody('MED-004', cost: -1),
        batchBody('MED-004', cost: 'free'),
        batchBody('MED-999'),
      ];
      for (final body in bad) {
        expect((await post('batch', body)).$1, 400, reason: '$body');
      }
      expect((await med('MED-004'))['batches'], isEmpty);
    });

    test('the same lot number twice on one medicine is refused', () async {
      expect((await post('batch', batchBody('MED-004', lot: 'L1'))).$1, 200);
      final (status, body) =
          await post('batch', batchBody('MED-004', lot: 'L1'));
      expect(status, 400);
      expect(body['error'], contains('already exists'));
      expect((await med('MED-004'))['usable'], 20);
    });
  });

  group('add medicine', () {
    test('gets the next free id and starts out of stock', () async {
      final (status, body) = await post('medicine', {
        'brandName': 'Testol',
        'activeIngredient': 'Paracetamol',
        'strength': '500 mg',
        'form': 'tablet',
        'reorderLevel': '10',
      });
      expect(status, 200);
      final m = await med(body['id'] as String);
      expect(m['name'], 'Testol 500 mg tablet');
      expect(m['status']['label'], 'OUT OF STOCK');
    });

    test('missing name, unknown form or negative reorder level is refused',
        () async {
      final base = {
        'brandName': 'X',
        'activeIngredient': 'Y',
        'form': 'tablet',
        'reorderLevel': 5,
      };
      for (final change in [
        {'brandName': ''},
        {'activeIngredient': ' '},
        {'form': 'pill'},
        {'reorderLevel': -1},
        {'reorderLevel': 'ten'},
      ]) {
        expect((await post('medicine', {...base, ...change})).$1, 400,
            reason: '$change');
      }
      expect((await state())['medicines'], hasLength(5));
    });
  });

  group('substitutes', () {
    test('by ingredient, including the US name', () async {
      final (_, list as List) =
          await call('GET', '/api/substitutes?q=acetaminophen');
      expect([for (final x in list) x['id']],
          containsAll(['MED-001', 'MED-002', 'MED-003']));
      expect([for (final x in list) x['id']], isNot(contains('MED-005')));
    });

    test('by medicine id, excluding that medicine', () async {
      final (_, list as List) = await call('GET', '/api/substitutes?q=MED-004');
      final ids = [for (final x in list) x['id']];
      expect(ids, isNot(contains('MED-004')));
      expect(ids, contains('MED-001'));
    });

    test('empty or unknown query returns an empty list', () async {
      expect((await call('GET', '/api/substitutes?q=')).$2, isEmpty);
      expect((await call('GET', '/api/substitutes?q=unobtainium')).$2, isEmpty);
    });
  });

  group('saving', () {
    test('changes mark the inventory unsaved until Save writes the file',
        () async {
      expect((await state())['unsaved'], isFalse);
      await post('dispense', {'id': 'MED-001', 'quantity': 1});
      expect((await state())['unsaved'], isTrue);

      final (status, _) = await post('save');
      expect(status, 200);
      expect((await state())['unsaved'], isFalse);

      final reloaded = InventoryService(
          storage: StorageService('${dir.path}/inventory.json'),
          clock: () => today);
      await reloaded.load();
      expect(reloaded.require('MED-001').batches.usableQuantity(today), 129);
    });

    test('a refused action does not mark the inventory unsaved', () async {
      await post('dispense', {'id': 'MED-003', 'quantity': 999});
      await post('batch', batchBody('MED-004', expiry: 'bad'));
      expect((await state())['unsaved'], isFalse);
    });
  });

  group('CSV import', () {
    test('imports good rows and lists bad ones', () async {
      final (status, body) =
          await post('import', {'path': 'data/import_sample.csv'});
      expect(status, 200);
      expect(body['errors'], hasLength(2));
      expect((await state())['unsaved'], isTrue);
    });

    test('a missing file is reported, not a crash', () async {
      final (status, body) = await post('import', {'path': 'no/such/file.csv'});
      expect(status, 400);
      expect(body['error'], contains('no/such/file.csv'));
    });
  });
}
