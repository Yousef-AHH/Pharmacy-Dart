// Owner: Member 1 (Core Logic)
// Writes a large CSV (default 200,000 batch rows) to try the isolate import:
//   dart run tool/make_big_csv.dart [rows] [path]

import 'dart:io';
import 'dart:math';

import 'package:pharmacy_tracker/pharmacy_tracker.dart';

Future<void> main(List<String> args) async {
  final rows = args.isNotEmpty ? int.parse(args[0]) : 200000;
  final path = args.length > 1 ? args[1] : 'data/big_import.csv';
  const ingredients = ['Paracetamol', 'Ibuprofen', 'Amoxicillin', 'Metformin', 'Omeprazole'];
  final rnd = Random(7);
  final out = StringBuffer()..writeln(csvHeader);
  for (var i = 0; i < rows; i++) {
    final med = i ~/ 4; // four batches per medicine
    final expiry = DateTime.utc(2027, 1, 1).add(Duration(days: rnd.nextInt(900)));
    out.writeln([
      'BULK-$med',
      'Generic $med',
      ingredients[med % ingredients.length],
      '500 mg',
      'tablet',
      '20',
      'B$med-${i % 4}',
      expiry.isoDate,
      '${10 + rnd.nextInt(200)}',
      (0.05 + rnd.nextDouble()).toStringAsFixed(2),
      'Bulk Supplier',
    ].join(','));
  }
  await File(path).writeAsString(out.toString());
  stdout.writeln('Wrote $rows rows to $path');
}
