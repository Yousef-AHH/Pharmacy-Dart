// Owner: Member 1 (Core Logic)
//
// InventoryService is the heart of the program: it owns the medicines and the
// transaction history and implements add/update/search, FEFO dispensing,
// alerts, substitute search, reorder prediction and the summary reports.

import '../errors/exceptions.dart';
import '../extensions/batch_list_ext.dart';
import '../extensions/date_ext.dart';
import '../extensions/string_ext.dart';
import '../models/batch.dart';
import '../models/medicine.dart';
import '../models/stock_status.dart';
import '../models/transaction.dart';
import 'fefo.dart';
import 'storage_service.dart';

/// One alert line: which medicine, and which status triggered it.
typedef Alert = ({Medicine medicine, StockStatus status});

/// A possible substitute and how much of it can be sold right now.
typedef Substitute = ({Medicine medicine, int inStock, StockStatus status});

/// Output of the reorder prediction.
typedef ReorderSuggestion = ({
  Medicine medicine,
  int usable,
  double avgDailySales,
  double? daysOfCover, // null = no recent sales, stock lasts indefinitely
  int suggestedQty,
});

class InventoryService {
  InventoryService({
    this.storage,
    DateTime Function()? clock,
    this.warningDays = 30,
    this.salesWindowDays = 30,
    this.leadTimeDays = 7,
    this.coverDays = 30,
  }) : _clock = clock ?? DateTime.now;

  /// Optional: an in-memory inventory (as in most tests) has no storage.
  final StorageService? storage;
  final DateTime Function() _clock;

  /// "Expiring soon" means within this many days.
  final int warningDays;

  /// Days of history used to compute average daily sales.
  final int salesWindowDays;

  /// Days a supplier takes to deliver an order.
  final int leadTimeDays;

  /// Days of sales an order should cover once it arrives.
  final int coverDays;

  final Map<String, Medicine> _medicines = {};
  final List<Transaction> _transactions = [];

  /// Today's calendar date (UTC, time stripped).
  DateTime get today => _clock().dateOnly;

  Iterable<Medicine> get medicines => _medicines.values;
  List<Transaction> get transactions => List.unmodifiable(_transactions);
  int get length => _medicines.length;

  // ------------------------------------------------------------------ CRUD --

  static String _key(String id) => id.trim().toUpperCase();

  /// Adds a medicine. Returns nothing, so several calls are chained with a
  /// CASCADE instead:  await (inventory..add(panadol)..add(doliprane)).save();
  void add(Medicine medicine) {
    final key = _key(medicine.id);
    if (_medicines.containsKey(key)) throw DuplicateEntryException(medicine.id);
    _medicines[key] = medicine;
  }

  /// NULL-SAFE lookup: the return type `Medicine?` forces every caller to
  /// handle "not found" before using the result.
  Medicine? findById(String id) => _medicines[_key(id)];

  /// Throwing lookup for code paths where a missing id is an error.
  Medicine require(String id) => findById(id) ?? (throw MedicineNotFoundException(id));

  /// Updates only the fields that were passed (null = leave unchanged).
  Medicine update(
    String id, {
    String? brandName,
    String? activeIngredient,
    String? strength,
    DosageForm? form,
    int? reorderLevel,
    String? notes,
  }) {
    final m = require(id);
    if (reorderLevel != null && reorderLevel < 0) {
      throw InvalidQuantityException(reorderLevel, 'reorder level cannot be negative');
    }
    m
      ..brandName = brandName ?? m.brandName
      ..activeIngredient = activeIngredient ?? m.activeIngredient
      ..strength = strength ?? m.strength
      ..form = form ?? m.form
      ..reorderLevel = reorderLevel ?? m.reorderLevel
      ..notes = notes ?? m.notes
      ..touch();
    return m;
  }

  Medicine? remove(String id) => _medicines.remove(_key(id));

  /// Next free id of the form MED-001, MED-002, ...
  String nextId() {
    var n = _medicines.length + 1;
    while (_medicines.containsKey('MED-${n.toString().padLeft(3, '0')}')) {
      n++;
    }
    return 'MED-${n.toString().padLeft(3, '0')}';
  }

  /// Matches id, brand name or active ingredient (case/accent-insensitive).
  List<Medicine> search(String query) {
    final q = query.normalized;
    if (q.isEmpty) return medicines.toList();
    return [
      for (final m in medicines)
        if (m.id.normalized.contains(q) ||
            m.brandName.looselyContains(q) ||
            m.activeIngredient.looselyContains(q) ||
            m.ingredientKey.contains(q.canonicalIngredient))
          m,
    ]..sort((a, b) => a.brandName.compareTo(b.brandName));
  }

  // ------------------------------------------------------- stock movement --

  /// Receives a new batch and logs a restock transaction.
  Batch addBatch(String medicineId, Batch batch) {
    final m = require(medicineId);
    if (batch.quantity <= 0) {
      throw InvalidQuantityException(batch.quantity, 'a delivery must contain at least 1 unit');
    }
    m.addBatch(batch);
    _transactions.add(Transaction(
      medicineId: m.id,
      type: TransactionType.restock,
      quantity: batch.quantity,
      allocations: [(lot: batch.lot, quantity: batch.quantity)],
      value: batch.value,
      timestamp: _clock(),
    ));
    return batch;
  }

  /// Dispenses FEFO and logs the sale. See [fefoDispense] for the rules.
  DispenseResult dispense(String medicineId, int quantity, {bool allowPartial = false}) {
    final m = require(medicineId);
    final result = fefoDispense(m.mutableBatches, quantity,
        today: today, medicineId: m.id, allowPartial: allowPartial);
    if (result.dispensed > 0) {
      m.touch();
      _transactions.add(Transaction(
        medicineId: m.id,
        type: TransactionType.dispense,
        quantity: result.dispensed,
        allocations: result.allocations,
        timestamp: _clock(),
      ));
    }
    return result;
  }

  /// Removes every expired batch from the shelf and logs the loss.
  ({int batches, int units, double value}) writeOffExpired() {
    var batches = 0, units = 0;
    var value = 0.0;
    for (final m in medicines) {
      for (final b in m.batches.expiredOn(today).toList()) {
        final lost = b.value;
        final removed = b.clear();
        _transactions.add(Transaction(
          medicineId: m.id,
          type: TransactionType.writeOff,
          quantity: removed,
          allocations: [(lot: b.lot, quantity: removed)],
          value: lost,
          timestamp: _clock(),
        ));
        batches++;
        units += removed;
        value += lost;
      }
      m.removeEmptyBatches();
    }
    return (batches: batches, units: units, value: value);
  }

  // --------------------------------------------------------------- alerts --

  List<StockStatus> statusesOf(Medicine m) =>
      classifyAll(m.batches, reorderLevel: m.reorderLevel, today: today, warningDays: warningDays);

  StockStatus statusOf(Medicine m) =>
      classify(m.batches, reorderLevel: m.reorderLevel, today: today, warningDays: warningDays);

  /// Every alert across the inventory, most urgent first.
  /// COLLECTION-FOR nested with COLLECTION-IF in one expression.
  List<Alert> alerts() => [
        for (final m in medicines)
          for (final s in statusesOf(m))
            if (s is! InStock) (medicine: m, status: s),
      ]..sort((a, b) {
          final bySeverity = b.status.severity.compareTo(a.status.severity);
          return bySeverity != 0
              ? bySeverity
              : a.medicine.brandName.compareTo(b.medicine.brandName);
        });

  // ---------------------------------------------------------- substitutes --

  /// Every medicine containing [ingredient], best-stocked first.
  /// "paracetamol" finds Panadol, Doliprane, Fevadol, ...
  List<Substitute> findSubstitutes(String ingredient, {String? excludeId}) {
    final key = ingredient.canonicalIngredient;
    if (key.isEmpty) return const [];
    final excluded = excludeId == null ? null : _key(excludeId);
    return [
      for (final m in medicines)
        if (_key(m.id) != excluded && (m.ingredientKey == key || m.ingredientKey.contains(key)))
          (medicine: m, inStock: m.batches.usableQuantity(today), status: statusOf(m)),
    ]..sort((a, b) => b.inStock.compareTo(a.inStock));
  }

  /// Substitutes for a specific medicine (same active ingredient).
  List<Substitute> substitutesFor(String medicineId) {
    final m = require(medicineId);
    return findSubstitutes(m.activeIngredient, excludeId: m.id);
  }

  // ------------------------------------------------------------- reorders --

  /// Average units sold per day over the last [salesWindowDays] days
  /// (or since the medicine was added, if that is more recent).
  double averageDailySales(String medicineId) {
    final m = require(medicineId);
    final windowStart = today.subtract(Duration(days: salesWindowDays));
    final since = m.createdAt.dateOnly.isAfter(windowStart) ? m.createdAt.dateOnly : windowStart;
    final days = today.difference(since).inDays.clamp(1, salesWindowDays);
    final sold = _transactions
        .where((t) =>
            t.type == TransactionType.dispense &&
            _key(t.medicineId) == _key(m.id) &&
            !t.timestamp.dateOnly.isBefore(since))
        .fold(0, (sum, t) => sum + t.quantity);
    return sold / days;
  }

  /// Reorder formula (also written up in the report):
  ///   reorderPoint  = max(reorderLevel, ceil(avg * leadTimeDays))
  ///   reorder when    usable <= reorderPoint
  ///   targetStock   = max(ceil(avg * (leadTimeDays + coverDays)), reorderLevel) + reorderLevel
  ///   suggestedQty  = targetStock - usable
  List<ReorderSuggestion> reorderSuggestions() {
    final suggestions = <ReorderSuggestion>[];
    for (final m in medicines) {
      final usable = m.batches.usableQuantity(today);
      final avg = averageDailySales(m.id);
      final reorderPoint = _max(m.reorderLevel, (avg * leadTimeDays).ceil());
      if (usable > reorderPoint) continue;
      final target =
          _max((avg * (leadTimeDays + coverDays)).ceil(), m.reorderLevel) + m.reorderLevel;
      suggestions.add((
        medicine: m,
        usable: usable,
        avgDailySales: avg,
        daysOfCover: avg > 0 ? usable / avg : null,
        suggestedQty: _max(0, target - usable),
      ));
    }
    // Soonest to run out first; medicines with no sales history last.
    suggestions.sort(
        (a, b) => (a.daysOfCover ?? double.infinity).compareTo(b.daysOfCover ?? double.infinity));
    return suggestions;
  }

  static int _max(int a, int b) => a > b ? a : b;

  // -------------------------------------------------------------- reports --

  /// RECORD with two named fields, destructured at the call site:
  ///   final (:totalValue, :expiredLoss) = inventory.summary();
  ({double totalValue, double expiredLoss}) summary() {
    var value = 0.0, expiredOnShelf = 0.0;
    for (final m in medicines) {
      value += m.batches.usableOn(today).totalValue;
      expiredOnShelf += m.batches.expiredOn(today).totalValue;
    }
    final writtenOff = _transactions
        .where((t) => t.type == TransactionType.writeOff)
        .fold(0.0, (sum, t) => sum + t.value);
    return (totalValue: value, expiredLoss: expiredOnShelf + writtenOff);
  }

  /// Plain-text report built with COLLECTION IF / FOR and SPREAD.
  List<String> reportLines() {
    final (:totalValue, :expiredLoss) = summary();
    final alertList = alerts();
    final reorders = reorderSuggestions();
    final units = medicines.fold(0, (sum, m) => sum + m.batches.usableQuantity(today));
    return [
      'Inventory report for ${today.isoDate}',
      '  Medicines:              $length',
      '  Usable units:           $units',
      '  Stock value (cost):     \$${totalValue.toStringAsFixed(2)}',
      '  Lost to expiry:         \$${expiredLoss.toStringAsFixed(2)}',
      '  Open alerts:            ${alertList.length}',
      if (alertList.any((a) => a.status is Expired))
        '  ! Expired stock is still on the shelf: run a write-off.',
      '',
      if (reorders.isEmpty)
        'No reorders needed.'
      else ...[
        'Reorder suggestions:',
        for (final r in reorders)
          '  ${r.medicine.id.padRight(8)} ${r.medicine.displayName.fit(34)}'
              ' have ${r.usable.toString().padLeft(4)}'
              '  sells ${r.avgDailySales.toStringAsFixed(1).padLeft(5)}/day'
              '  ${r.daysOfCover == null ? 'no recent sales ' : '~${r.daysOfCover!.toStringAsFixed(0)} day(s) left'.padRight(16)}'
              '  order ${r.suggestedQty}',
      ],
    ];
  }

  // ---------------------------------------------------------- persistence --

  StorageService get _storage =>
      storage ?? (throw StateError('This inventory has no storage attached.'));

  /// Replaces the in-memory state with the contents of the JSON file.
  Future<void> load() async {
    final (:medicines, :transactions) = await _storage.load();
    _medicines
      ..clear()
      ..addEntries(medicines.map((m) => MapEntry(_key(m.id), m)));
    _transactions
      ..clear()
      ..addAll(transactions);
  }

  Future<void> save() => _storage.save(medicines: medicines.toList(), transactions: _transactions);

  /// Merges imported medicines (e.g. from a CSV). Existing ids get the new
  /// batches; unknown ids are added. Returns how many were new.
  int merge(Iterable<Medicine> imported) {
    var added = 0;
    for (final m in imported) {
      final existing = findById(m.id);
      if (existing == null) {
        add(m);
        added++;
      } else {
        for (final b in m.batches) {
          if (existing.batchByLot(b.lot) == null) existing.addBatch(b);
        }
      }
    }
    return added;
  }
}
