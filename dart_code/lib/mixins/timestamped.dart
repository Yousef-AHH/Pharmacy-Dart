// Owner: Member 2 (Language Features)
//
// Dart feature: MIXINS.
// A mixin is a reusable bundle of fields + methods that a class pulls in with
// `with`. Unlike a Java interface with default methods, a mixin can hold
// STATE (`createdAt`, `_updatedAt` below). Medicine, Batch and Transaction all
// mix this in, so the timestamp logic is written exactly once.

mixin Timestamped {
  /// Set once by [initTimestamps]. Declared `late` because it is assigned in
  /// the constructor body of the class that mixes this in, not here.
  /// Reading it before initialisation throws a LateInitializationError.
  late final DateTime createdAt;

  DateTime? _updatedAt;

  /// Last modification time; falls back to [createdAt] if never modified.
  DateTime get updatedAt => _updatedAt ?? createdAt;

  /// Must be called from the constructor of every class using this mixin.
  void initTimestamps({DateTime? created, DateTime? updated}) {
    createdAt = created ?? DateTime.now();
    _updatedAt = updated;
  }

  /// Marks the object as modified.
  void touch([DateTime? now]) => _updatedAt = now ?? DateTime.now();

  Map<String, Object?> timestampsToJson() => {
        'createdAt': createdAt.toIso8601String(),
        if (_updatedAt != null) 'updatedAt': _updatedAt!.toIso8601String(),
      };

  /// Reads the two timestamp fields written by [timestampsToJson].
  static ({DateTime? created, DateTime? updated}) timestampsFromJson(Map<String, Object?> json) => (
        created: switch (json['createdAt']) {
          final String s => DateTime.parse(s),
          _ => null,
        },
        updated: switch (json['updatedAt']) {
          final String s => DateTime.parse(s),
          _ => null,
        },
      );
}
