// Owner: Member 1 (Core Logic) — JSON persistence.
// Error-handling deep-dive: try / on / catch / finally around async file I/O.

import 'dart:convert';
import 'dart:io';

import '../errors/exceptions.dart';
import '../models/medicine.dart';
import '../models/transaction.dart';

typedef InventorySnapshot = ({
  List<Medicine> medicines,
  List<Transaction> transactions,
});

class StorageService {
  StorageService(this.path);

  static const formatVersion = 1;

  final String path;

  /// Dart runs our code on ONE thread, but two async operations can still
  /// interleave at every `await`. This flag stops a save from starting while
  /// a load is half-way through (and vice versa).
  bool _busy = false;
  bool get isBusy => _busy;

  void _enter() {
    if (_busy) throw StateError('A load or save is already in progress.');
    _busy = true;
  }

  /// Reads the inventory file without blocking: while the OS reads the file
  /// the event loop is free to do other work. A missing file is not an
  /// error: it means "start with an empty inventory".
  ///
  /// Any failure comes back to the caller as a failed Future, which `await`
  /// turns into an ordinary exception that `try/catch` can handle.
  Future<InventorySnapshot> load() async {
    final file = File(path);
    if (!await file.exists()) {
      return (medicines: <Medicine>[], transactions: <Transaction>[]);
    }
    _enter();
    try {
      final text = await file.readAsString();
      final Object? decoded = jsonDecode(text);
      // Map pattern: checks the shape of the JSON and binds both lists.
      if (decoded
          case {
            'medicines': final List<Object?> meds,
            'transactions': final List<Object?> txs,
          }) {
        return (
          medicines: [for (final m in meds) Medicine.fromJson(m as Map<String, Object?>)],
          transactions: [for (final t in txs) Transaction.fromJson(t as Map<String, Object?>)],
        );
      }
      throw const FormatException('expected {"medicines": [...], "transactions": [...]}');
    } on FileSystemException catch (e) {
      throw StorageException(path, 'Could not read the inventory file: ${e.message}', e);
    } on FormatException catch (e) {
      throw StorageException(path, 'The inventory file is not valid: ${e.message}', e);
    } on TypeError catch (e) {
      // A field had the wrong type (e.g. "quantity": "ten").
      throw StorageException(path, 'The inventory file has a field of the wrong type', e);
    } on PharmacyException catch (e) {
      // Model validation failed (negative quantity, duplicate lot, ...).
      throw StorageException(path, 'The inventory file contains invalid data: ${e.message}', e);
    } finally {
      // Runs whether we returned normally or threw: always release the guard.
      _busy = false;
    }
  }

  /// Saves atomically: writes to `<path>.tmp` and then renames it over the
  /// real file, so a crash mid-write can never leave a half-written file.
  Future<void> save({
    required List<Medicine> medicines,
    required List<Transaction> transactions,
  }) async {
    _enter();
    final tmp = File('$path.tmp');
    try {
      await File(path).parent.create(recursive: true);
      final json = const JsonEncoder.withIndent('  ').convert({
        'version': formatVersion,
        'savedAt': DateTime.now().toIso8601String(),
        'medicines': [for (final m in medicines) m.toJson()],
        'transactions': [for (final t in transactions) t.toJson()],
      });
      await tmp.writeAsString(json, flush: true);
      await tmp.rename(path);
    } on FileSystemException catch (e) {
      throw StorageException(path, 'Could not save the inventory: ${e.message}', e);
    } finally {
      _busy = false;
      if (await tmp.exists()) await tmp.delete(); // clean up after a failure
    }
  }
}
