// Interface: the menu driven by a scripted console.
import 'dart:io';

import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

Future<String> runCli(List<String> inputs, {InventoryService? inventory}) async {
  Ansi.enabled = false;
  final console = ScriptedConsole(inputs);
  await PharmacyCli(inventory ?? sampleInventory(), console).run();
  return console.output.toString();
}

void main() {
  group('CLI', () {
    test('start-up banner counts alerts', () async {
      final out = await runCli([]);
      expect(out, contains('1 expired'));
      expect(out, contains('1 out of stock'));
      expect(out, contains('Input closed'));
    });

    test('5 shows colour-coded alerts', () async {
      final out = await runCli(['5', 'n']);
      expect(out, contains('EXPIRED        MED-002'));
      expect(out, contains('do not sell'));
    });

    test('3 dispenses FEFO and reports the lots', () async {
      final inv = sampleInventory();
      final out = await runCli(['3', 'MED-001', '35'], inventory: inv);
      expect(out, contains('Dispensed 35 unit(s): 30 from lot P-SOON, 5 from lot P-LATE.'));
    });

    test('dispensing too much offers substitutes and a partial sale', () async {
      final out = await runCli(['3', 'Fevadol', '50', 'y']);
      expect(out, contains('only 15 available'));
      expect(out, contains('Medicines containing Paracetamol'));
      expect(out, contains('Short by 35 unit(s).'));
    });

    test('an unknown id is handled (null result), not a crash', () async {
      final out = await runCli(['2', 'zzz']);
      expect(out, contains('No medicine matches "zzz"'));
    });

    test('1 adds a medicine and its first batch, rejecting bad input', () async {
      final inv = sampleInventory();
      await runCli([
        '1',
        '',
        'Solpadeine',
        'Paracetamol',
        '500 mg',
        '1',
        '15',
        '',
        'y',
        'S-1',
        '2027-02-30',
        '2027-09-30',
        'abc',
        '48',
        '0.12',
        '',
      ], inventory: inv);
      final m = inv.findById('MED-006');
      expect(m, isNotNull);
      expect(m!.batches.single.quantity, equals(48));
    });

    test('6 finds substitutes by brand name', () async {
      final out = await runCli(['6', 'Adol']);
      expect(out, contains('Panadol'));
      expect(out, contains('Doliprane'));
    });

    test('7 prints the report and reorder suggestions', () async {
      final out = await runCli(['7', 'n']);
      expect(out, contains('Inventory report for 2026-12-02'));
      expect(out, contains('Reorder suggestions:'));
    });

    test('8 saves and exits', () async {
      final dir = await Directory.systemTemp.createTemp('cli_test_');
      try {
        final inv =
            InventoryService(storage: StorageService('${dir.path}/inv.json'), clock: () => today)
              ..add(medicine('A', 'One'));
        final out = await runCli(['8'], inventory: inv);
        expect(out, contains('Saved 1 medicines'));
        expect(File('${dir.path}/inv.json').existsSync(), isTrue);
      } finally {
        await dir.delete(recursive: true);
      }
    });
  });
}
