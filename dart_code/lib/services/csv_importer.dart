// Owner: Member 1 (Core Logic) — optional bonus: ISOLATES.
//
// Parsing a CSV with tens of thousands of rows takes long enough to freeze an
// interactive program. Dart isolates are separate workers with their own
// memory (no shared state, so no locks); `Isolate.run` starts one, runs the
// function there and sends the result back through a Future.

import 'dart:io';
import 'dart:isolate';

import '../extensions/date_ext.dart';
import '../models/batch.dart';
import '../models/medicine.dart';

typedef CsvImportResult = ({
  List<Medicine> medicines,
  int rows,
  List<({int line, String error})> errors,
});

/// Expected header (one row per batch; rows with the same id are grouped):
/// id,brandName,activeIngredient,strength,form,reorderLevel,lot,expiry,quantity,costPrice,supplier
const csvHeader =
    'id,brandName,activeIngredient,strength,form,reorderLevel,lot,expiry,quantity,costPrice,supplier';

/// Reads [path] asynchronously and parses it on a background isolate.
Future<CsvImportResult> importCsvInBackground(String path) async {
  final text = await File(path).readAsString();
  return Isolate.run(() => parseMedicinesCsv(text));
}

/// Pure parsing function (runs on whichever isolate calls it).
/// Bad rows are collected as errors instead of aborting the whole import.
CsvImportResult parseMedicinesCsv(String text) {
  final byId = <String, Medicine>{};
  final errors = <({int line, String error})>[];
  final lines = text.split(RegExp(r'\r?\n'));
  var rows = 0;
  for (var i = 1; i < lines.length; i++) {
    final line = lines[i].trim();
    if (line.isEmpty) continue;
    rows++;
    final cells = line.split(',').map((c) => c.trim()).toList();
    try {
      if (cells.length < 10) throw const FormatException('expected at least 10 columns');
      final [id, brand, ingredient, strength, formText, reorder, lot, expiry, qty, cost, ...rest] =
          cells;
      // Build the batch first: a row that fails validation adds nothing.
      final batch = Batch(
        lot: lot,
        expiry: tryParseDate(expiry) ?? (throw FormatException('bad expiry date "$expiry"')),
        qty: int.tryParse(qty) ?? (throw FormatException('bad quantity "$qty"')),
        costPrice: double.tryParse(cost) ?? (throw FormatException('bad cost "$cost"')),
        supplier: rest.isEmpty || rest.first.isEmpty ? null : rest.first,
      );
      final form =
          DosageForm.tryParse(formText) ?? (throw FormatException('unknown form "$formText"'));
      final medicine = byId[id] ??= Medicine(
        id: id,
        brandName: brand,
        activeIngredient: ingredient,
        strength: strength,
        form: form,
        reorderLevel:
            int.tryParse(reorder) ?? (throw FormatException('bad reorder level "$reorder"')),
      );
      medicine.addBatch(batch);
    } on Exception catch (e) {
      errors.add((
        line: i + 1,
        error: switch (e) {
          FormatException(:final message) => message,
          _ => e.toString(),
        }
      ));
    } on ArgumentError catch (e) {
      errors.add((line: i + 1, error: e.message.toString()));
    }
  }
  return (medicines: byId.values.toList(), rows: rows, errors: errors);
}
