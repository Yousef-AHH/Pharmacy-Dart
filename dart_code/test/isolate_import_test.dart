// Bonus: CSV import parsed on a background isolate.
import 'dart:io';

import 'package:pharmacy_tracker/pharmacy_tracker.dart';
import 'package:test/test.dart';

import 'helpers.dart';

const _csv = '''
$csvHeader
MED-1,Panadol,Paracetamol,500 mg,tablet,20,A,2027-05-01,10,0.06,Cedar
MED-1,Panadol,Paracetamol,500 mg,tablet,20,B,2027-01-01,5,0.06,
MED-2,Bad,Thing,1 mg,pill,5,X,2027-01-01,1,0.1,
MED-3,Bad date,Thing,1 mg,tablet,5,Y,01/01/2027,1,0.1,
''';

void main() {
  group('CSV import', () {
    test('groups rows by id and collects bad rows as errors', () {
      final (:medicines, :rows, :errors) = parseMedicinesCsv(_csv);
      expect(rows, equals(4));
      expect(medicines.map((m) => m.id), equals(['MED-1']));
      expect(medicines.single.batches.map((b) => b.lot), equals(['B', 'A']));
      expect(errors.map((e) => e.line), equals([4, 5]));
    });

    test('importCsvInBackground parses on another isolate', () async {
      final dir = await Directory.systemTemp.createTemp('csv_test_');
      try {
        final file = File('${dir.path}/in.csv');
        await file.writeAsString(_csv);
        final result = await importCsvInBackground(file.path);
        expect(result.medicines.single.totalQuantity, equals(15));
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('merge adds new medicines and new lots of existing ones', () {
      final inv = sampleInventory();
      final imported = [
        medicine('MED-001', 'Panadol', batches: [batch('P-NEW', 100, 10)]),
        medicine('MED-099', 'New one'),
      ];
      expect(inv.merge(imported), equals(1));
      expect(inv.require('MED-001').batchByLot('P-NEW'), isNotNull);
      expect(inv.findById('MED-099'), isNotNull);
    });
  });
}
