// Owner: Member 3 (Interface)
//
// The interactive command-line menu. All input/output goes through a
// [Console], so tests and the demo can drive it with a script.

import '../errors/exceptions.dart';
import '../extensions/batch_list_ext.dart';
import '../extensions/date_ext.dart';
import '../extensions/string_ext.dart';
import '../models/batch.dart';
import '../models/medicine.dart';
import '../models/stock_status.dart';
import '../services/csv_importer.dart';
import '../services/fefo.dart';
import '../services/inventory_service.dart';
import 'ansi.dart';
import 'console.dart';

/// Thrown internally when the user leaves a required prompt blank.
class _Cancelled implements Exception {}

/// Thrown internally when input ends (Ctrl-D or end of a script).
class _EndOfInput implements Exception {}

class PharmacyCli {
  PharmacyCli(this.inventory, this.console);

  final InventoryService inventory;
  final Console console;

  static const _menu = '''
  1. Add medicine        5. Show alerts
  2. Add batch           6. Find substitutes
  3. Dispense            7. Reports / reorder suggestions
  4. Search              8. Save & exit
  9. Import CSV (background isolate)    0. Exit without saving''';

  /// Main loop. Returns when the user saves & exits or input ends.
  Future<void> run() async {
    console
      ..writeln('Pharmacy Inventory & Expiry Tracker'.bold.cyan)
      ..writeln('Today: ${inventory.today.isoDate}   '
          'Medicines: ${inventory.length}   '
          'Expiry warning: ${inventory.warningDays} days');
    _alertBanner();

    while (true) {
      console
        ..writeln()
        ..writeln(_menu);
      try {
        final choice = _ask('Choose an option');
        switch (choice) {
          case '1':
            _addMedicine();
          case '2':
            _addBatch();
          case '3':
            _dispense();
          case '4':
            _search();
          case '5':
            _showAlerts();
          case '6':
            _findSubstitutes();
          case '7':
            _reports();
          case '8':
            await _save();
            console.writeln('Goodbye.');
            return;
          case '9':
            await _importCsv();
          case '0':
            if (_confirm('Discard unsaved changes and exit?')) return;
          default:
            console.writeln('Unknown option "$choice".'.yellow);
        }
      } on PharmacyException catch (e) {
        console.writeln('x ${describeError(e)}'.red);
      } on _Cancelled {
        console.writeln('Cancelled.'.dim);
      } on _EndOfInput {
        console.writeln('\nInput closed: exiting without saving.');
        return;
      }
    }
  }

  /// EXHAUSTIVE SWITCH over the sealed exception hierarchy. Adding a new
  /// PharmacyException subtype makes this method fail to compile until the
  /// new case is handled here.
  static String describeError(PharmacyException e) => switch (e) {
        InsufficientStockException(available: 0) => 'Out of stock: no usable units left.',
        InsufficientStockException(:final requested, :final available) =>
          'Not enough usable stock: asked for $requested, only $available available.',
        ExpiredBatchException(:final lot, :final expiry) =>
          'Refused: the remaining stock (lot $lot) expired on ${expiry.isoDate}.',
        InvalidQuantityException(:final quantity) =>
          'Invalid number: $quantity. Quantities must be positive.',
        MedicineNotFoundException(:final id) =>
          'No medicine with id "$id". Use option 4 to search.',
        DuplicateEntryException(:final key) => '"$key" already exists.',
        StorageException(:final message) => 'File error: $message',
      };

  /// Colour for a status, also an exhaustive switch.
  static String colourFor(StockStatus s, String text) => switch (s) {
        Expired() || OutOfStock() => text.red,
        ExpiringSoon() || LowStock() => text.yellow,
        InStock() => text.green,
      };

  // ------------------------------------------------------------- actions --

  void _addMedicine() {
    console.writeln('New medicine (leave a required field blank to cancel)'.bold);
    final id = _ask('Id', defaultValue: inventory.nextId()).toUpperCase();
    if (inventory.findById(id) != null) throw DuplicateEntryException(id);
    final medicine = Medicine(
      id: id,
      brandName: _ask('Brand name'),
      activeIngredient: _ask('Active ingredient'),
      strength: _ask('Strength (e.g. 500 mg)'),
      form: _askForm(),
      reorderLevel: _askInt('Reorder level', min: 0, defaultValue: 10),
      notes: _askOptional('Notes (optional)'),
    );
    inventory.add(medicine);
    console.writeln('Added ${medicine.id}: ${medicine.displayName}.'.green);
    if (_confirm('Add a batch now?')) _receiveBatch(medicine);
  }

  void _addBatch() {
    final medicine = _pickMedicine();
    if (medicine == null) return;
    _receiveBatch(medicine);
  }

  void _receiveBatch(Medicine medicine) {
    console.writeln('New batch for ${medicine.displayName}'.bold);
    final lot = _ask('Lot number');
    final expiry = _askDate('Expiry date (YYYY-MM-DD)');
    if (expiry.isExpiredOn(inventory.today)) {
      console.writeln('That lot is already expired; it was not received.'.red);
      return;
    }
    final batch = inventory.addBatch(
      medicine.id,
      Batch(
        lot: lot,
        expiry: expiry,
        qty: _askInt('Quantity', min: 1),
        costPrice: _askDouble('Unit cost price (\$)'),
        supplier: _askOptional('Supplier (optional)'),
      ),
    );
    console.writeln('Received $batch.'.green);
  }

  void _dispense() {
    final medicine = _pickMedicine();
    if (medicine == null) return;
    final usable = medicine.batches.usableQuantity(inventory.today);
    console.writeln('${medicine.displayName}: $usable usable unit(s).');
    final qty = _askInt('Quantity to dispense', min: 1);
    try {
      _reportDispense(inventory.dispense(medicine.id, qty));
    } on InsufficientStockException catch (e) {
      console.writeln('x ${describeError(e)}'.red);
      _printSubstitutes(inventory.substitutesFor(medicine.id), medicine.activeIngredient);
      if (e.available > 0 && _confirm('Dispense the ${e.available} available unit(s)?')) {
        _reportDispense(inventory.dispense(medicine.id, qty, allowPartial: true));
      }
    } on ExpiredBatchException catch (e) {
      console.writeln('x ${describeError(e)}'.red);
      _printSubstitutes(inventory.substitutesFor(medicine.id), medicine.activeIngredient);
    }
  }

  void _reportDispense(DispenseResult r) {
    // RECORD DESTRUCTURING of the dispense result.
    final (:dispensed, :shortfall, :allocations) = r;
    final from = [for (final (:lot, :quantity) in allocations) '$quantity from lot $lot'];
    console.writeln('Dispensed $dispensed unit(s): ${from.join(', ')}.'.green);
    if (shortfall > 0) console.writeln('Short by $shortfall unit(s).'.yellow);
  }

  void _search() {
    final query = _askOptional('Search by id, brand or ingredient (blank = all)') ?? '';
    final results = inventory.search(query);
    if (results.isEmpty) {
      console.writeln('Nothing matches "$query".'.yellow);
      return;
    }
    _printStockTable(results);
  }

  void _showAlerts() {
    final alerts = inventory.alerts();
    if (alerts.isEmpty) {
      console.writeln('No alerts. Everything is in stock and in date.'.green);
      return;
    }
    console.writeln('${alerts.length} alert(s), most urgent first:'.bold);
    for (final (:medicine, :status) in alerts) {
      console.writeln(colourFor(
          status,
          '  ${status.label.padRight(14)} ${medicine.id.padRight(8)} '
          '${medicine.displayName.fit(34)} ${status.detail}'));
    }
    if (alerts.any((a) => a.status is Expired) && _confirm('Write off all expired batches now?')) {
      _writeOff();
    }
  }

  void _findSubstitutes() {
    final input = _ask('Active ingredient, brand name or id');
    // If the input names a medicine, search by that medicine's ingredient.
    final named = inventory.findById(input) ??
        inventory.medicines
            .where((m) => m.brandName.toLowerCase() == input.toLowerCase())
            .firstOrNull;
    if (named != null) {
      _printSubstitutes(inventory.substitutesFor(named.id), named.activeIngredient);
    } else {
      _printSubstitutes(inventory.findSubstitutes(input), input);
    }
  }

  void _printSubstitutes(List<Substitute> subs, String ingredient) {
    if (subs.isEmpty) {
      console.writeln('No other medicine contains "$ingredient".'.yellow);
      return;
    }
    console.writeln('Medicines containing $ingredient:'.bold);
    for (final (:medicine, :inStock, :status) in subs) {
      console.writeln(colourFor(
          status,
          '  ${medicine.id.padRight(8)} ${medicine.displayName.fit(34)} '
          '${inStock.toString().padLeft(5)} in stock   ${status.label}'));
    }
  }

  void _reports() {
    inventory.reportLines().forEach(console.writeln);
    final (totalValue: _, :expiredLoss) = inventory.summary();
    if (expiredLoss > 0 && inventory.alerts().any((a) => a.status is Expired)) {
      if (_confirm('Write off expired stock now (\$${expiredLoss.toStringAsFixed(2)})?')) {
        _writeOff();
      }
    }
  }

  void _writeOff() {
    final (:batches, :units, :value) = inventory.writeOffExpired();
    console.writeln('Wrote off $batches batch(es), $units unit(s), '
            '\$${value.toStringAsFixed(2)} at cost.'
        .yellow);
  }

  Future<void> _save() async {
    console.writeln('Saving...');
    await inventory.save();
    console.writeln('Saved ${inventory.length} medicines to ${inventory.storage?.path}.'.green);
  }

  Future<void> _importCsv() async {
    final path = _ask('CSV file path', defaultValue: 'data/import_sample.csv');
    console.writeln('Parsing on a background isolate...'.dim);
    final watch = Stopwatch()..start();
    final (:medicines, :rows, :errors) = await importCsvInBackground(path);
    final added = inventory.merge(medicines);
    console.writeln('Read $rows row(s) in ${watch.elapsedMilliseconds} ms: '
            '$added new medicine(s), ${medicines.length - added} updated.'
        .green);
    for (final (:line, :error) in errors.take(5)) {
      console.writeln('  line $line: $error'.yellow);
    }
    if (errors.length > 5) console.writeln('  ... and ${errors.length - 5} more errors'.yellow);
  }

  // ------------------------------------------------------------- helpers --

  void _alertBanner() {
    final alerts = inventory.alerts();
    int count<T extends StockStatus>() => alerts.where((a) => a.status is T).length;
    final expired = count<Expired>(), soon = count<ExpiringSoon>();
    final low = count<LowStock>(), out = count<OutOfStock>();
    if (alerts.isEmpty) return;
    console.writeln([
      if (expired > 0) '$expired expired'.red,
      if (out > 0) '$out out of stock'.red,
      if (soon > 0) '$soon expiring soon'.yellow,
      if (low > 0) '$low low'.yellow,
    ].join('  |  '));
  }

  void _printStockTable(List<Medicine> list) {
    console.writeln('${'ID'.padRight(8)} ${'Medicine'.padRight(34)} '
            '${'Ingredient'.padRight(28)} ${'Usable'.padLeft(6)}  ${'Next expiry'.padRight(11)}  Status'
        .bold);
    for (final m in list) {
      final status = inventory.statusOf(m);
      final next = m.batches.usableOn(inventory.today).earliestExpiring?.expiry.isoDate ?? '-';
      console.writeln('${m.id.padRight(8)} ${m.displayName.fit(34)} '
          '${m.activeIngredient.fit(28)} '
          '${m.batches.usableQuantity(inventory.today).toString().padLeft(6)}  '
          '${next.padRight(11)}  ${colourFor(status, status.label)}');
    }
  }

  /// Accepts an id, or a name that is searched; asks to choose if several match.
  /// Returns null (never throws) when nothing matches: the caller must check.
  Medicine? _pickMedicine() {
    final input = _ask('Medicine id or name');
    final exact = inventory.findById(input);
    if (exact != null) return exact;
    final matches = inventory.search(input);
    final sameName = matches.where((m) => m.brandName.normalized == input.normalized).toList();
    switch (sameName.length == 1 ? sameName : matches) {
      case []:
        console.writeln('No medicine matches "$input".'.yellow);
        return null;
      case [final only]:
        console.writeln('-> ${only.id} ${only.displayName}');
        return only;
      default:
        for (final (i, m) in matches.indexed) {
          console.writeln('  ${i + 1}. ${m.id} ${m.displayName}');
        }
        return matches[_askInt('Choose', min: 1, max: matches.length) - 1];
    }
  }

  String _read(String prompt) {
    console.write('$prompt: ');
    final line = console.readLine();
    if (line == null) throw _EndOfInput();
    return line.trim();
  }

  String _ask(String label, {String? defaultValue}) {
    final answer = _read(defaultValue == null ? label : '$label [$defaultValue]');
    if (answer.isNotEmpty) return answer;
    return defaultValue ?? (throw _Cancelled());
  }

  String? _askOptional(String label) {
    final answer = _read(label);
    return answer.isEmpty ? null : answer;
  }

  bool _confirm(String question) => _read('$question (y/N)').toLowerCase().startsWith('y');

  int _askInt(String label, {int? min, int? max, int? defaultValue}) {
    while (true) {
      final text = _ask(label, defaultValue: defaultValue?.toString());
      final value = int.tryParse(text);
      if (value != null && (min == null || value >= min) && (max == null || value <= max)) {
        return value;
      }
      console.writeln('Please enter a whole number'
              '${min != null ? ' >= $min' : ''}${max != null ? ' and <= $max' : ''}.'
          .yellow);
    }
  }

  double _askDouble(String label) {
    while (true) {
      final value = double.tryParse(_ask(label));
      if (value != null && value >= 0) return value;
      console.writeln('Please enter a non-negative number.'.yellow);
    }
  }

  DateTime _askDate(String label) {
    while (true) {
      final date = tryParseDate(_ask(label));
      if (date != null) return date;
      console.writeln('Please use the format YYYY-MM-DD.'.yellow);
    }
  }

  DosageForm _askForm() {
    final options = DosageForm.values.map((f) => '${f.index + 1}=${f.label}').join(' ');
    while (true) {
      final text = _ask('Form ($options)', defaultValue: '1');
      final byNumber = int.tryParse(text);
      final form = byNumber != null && byNumber >= 1 && byNumber <= DosageForm.values.length
          ? DosageForm.values[byNumber - 1]
          : DosageForm.tryParse(text);
      if (form != null) return form;
      console.writeln('Unknown form "$text".'.yellow);
    }
  }
}
