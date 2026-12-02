// Owner: Member 2 (Language Features) — null-safe model class.

import '../errors/exceptions.dart';
import '../extensions/batch_list_ext.dart';
import '../extensions/string_ext.dart';
import '../mixins/timestamped.dart';
import 'batch.dart';

/// Dosage forms. An ENHANCED ENUM: each value carries a display label.
enum DosageForm {
  tablet('tablet'),
  capsule('capsule'),
  syrup('syrup'),
  suspension('suspension'),
  injection('injection'),
  inhaler('inhaler'),
  cream('cream'),
  drops('drops');

  const DosageForm(this.label);
  final String label;

  /// Returns null for unknown text so callers must decide what to do.
  static DosageForm? tryParse(String text) {
    final key = text.normalized;
    for (final f in values) {
      if (f.name == key || f.label == key) return f;
    }
    return null;
  }
}

class Medicine with Timestamped {
  Medicine({
    required this.id,
    required this.brandName,
    required this.activeIngredient,
    required this.strength,
    required this.form,
    this.reorderLevel = 10,
    this.notes, // String? : optional
    Iterable<Batch> batches = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    if (id.trim().isEmpty) throw ArgumentError.value(id, 'id', 'must not be empty');
    if (reorderLevel < 0) {
      throw InvalidQuantityException(reorderLevel, 'reorder level cannot be negative');
    }
    batches.forEach(addBatch);
    initTimestamps(created: createdAt, updated: updatedAt);
  }

  /// FACTORY CONSTRUCTOR from decoded JSON. `as String?` + `??` supply
  /// defaults for fields that older files may not contain.
  factory Medicine.fromJson(Map<String, Object?> json) {
    final ts = Timestamped.timestampsFromJson(json);
    final formText = json['form'] as String? ?? 'tablet';
    return Medicine(
      id: json['id'] as String,
      brandName: json['brandName'] as String,
      activeIngredient: json['activeIngredient'] as String,
      strength: json['strength'] as String? ?? '',
      form: DosageForm.tryParse(formText) ??
          (throw FormatException('Unknown dosage form "$formText"')),
      reorderLevel: (json['reorderLevel'] as num?)?.toInt() ?? 10,
      notes: json['notes'] as String?,
      batches: [
        for (final b in (json['batches'] as List<Object?>? ?? const []))
          Batch.fromJson(b as Map<String, Object?>),
      ],
      createdAt: ts.created,
      updatedAt: ts.updated,
    );
  }

  final String id;
  String brandName;
  String activeIngredient;
  String strength;
  DosageForm form;
  int reorderLevel;
  String? notes;

  /// Kept sorted First-Expiry-First-Out at all times (see [addBatch]), so the
  /// dispensing algorithm never has to sort.
  final List<Batch> _batches = [];

  /// Read-only view; callers cannot bypass [addBatch].
  List<Batch> get batches => List.unmodifiable(_batches);

  /// Internal mutable list for the FEFO algorithm in the services layer.
  List<Batch> get mutableBatches => _batches;

  int get totalQuantity => _batches.totalQuantity;

  String get displayName => '$brandName ${strength.isEmpty ? '' : '$strength '}${form.label}';

  /// Ingredient key used for substitute search.
  String get ingredientKey => activeIngredient.canonicalIngredient;

  Batch? batchByLot(String lot) {
    for (final b in _batches) {
      if (b.lot == lot) return b;
    }
    return null;
  }

  /// Inserts [batch] at its FEFO position (binary search, O(log n) compares).
  /// A lot number that already exists is rejected.
  void addBatch(Batch batch) {
    if (batchByLot(batch.lot) != null) {
      throw DuplicateEntryException('$id/${batch.lot}');
    }
    var lo = 0, hi = _batches.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (compareFefo(_batches[mid], batch) <= 0) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    _batches.insert(lo, batch);
    touch();
  }

  /// Drops batches whose quantity reached zero.
  void removeEmptyBatches() => _batches.removeWhere((b) => b.isEmpty);

  Map<String, Object?> toJson() => {
        'id': id,
        'brandName': brandName,
        'activeIngredient': activeIngredient,
        'strength': strength,
        'form': form.name,
        'reorderLevel': reorderLevel,
        if (notes != null) 'notes': notes,
        'batches': [for (final b in _batches) b.toJson()],
        ...timestampsToJson(),
      };

  @override
  String toString() => 'Medicine($id, $displayName, ${_batches.length} batches)';
}
