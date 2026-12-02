// Owner: Member 2 (Language Features) — error-handling deep-dive.
//
// Every domain error is a subclass of the SEALED class [PharmacyException].
// Because the hierarchy is sealed, a `switch` over a PharmacyException is
// checked for exhaustiveness by the compiler: when a new exception type is
// added, every handler that forgot it stops compiling (see
// `PharmacyCli.describeError`).

sealed class PharmacyException implements Exception {
  const PharmacyException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown when a dispense asks for more units than the usable
/// (non-expired) stock holds.
final class InsufficientStockException extends PharmacyException {
  InsufficientStockException({
    required this.medicineId,
    required this.requested,
    required this.available,
  }) : super('Requested $requested unit(s) of $medicineId '
            'but only $available usable unit(s) are in stock.');

  final String medicineId;
  final int requested;
  final int available;
}

/// Thrown when the only stock left is expired: the system refuses to sell it.
final class ExpiredBatchException extends PharmacyException {
  ExpiredBatchException({
    required this.medicineId,
    required this.lot,
    required this.expiry,
  }) : super('All remaining stock of $medicineId is expired '
            '(lot $lot expired on ${expiry.toIso8601String().split('T').first}).');

  final String medicineId;
  final String lot;
  final DateTime expiry;
}

/// Thrown for zero, negative or otherwise invalid quantities and prices.
final class InvalidQuantityException extends PharmacyException {
  InvalidQuantityException(this.quantity, [String reason = 'must be positive'])
      : super('Invalid quantity $quantity: $reason.');

  final num quantity;
}

/// Thrown by the *throwing* lookup `InventoryService.require(id)`.
/// The non-throwing lookup `findById` returns `Medicine?` instead.
final class MedicineNotFoundException extends PharmacyException {
  MedicineNotFoundException(this.id) : super('No medicine with id "$id".');

  final String id;
}

/// Thrown when adding a medicine id or batch lot that already exists.
final class DuplicateEntryException extends PharmacyException {
  DuplicateEntryException(this.key) : super('"$key" already exists in the inventory.');

  final String key;
}

/// Wraps low-level I/O and JSON errors raised while loading or saving.
final class StorageException extends PharmacyException {
  StorageException(this.path, String message, [this.cause]) : super('$message ($path)');

  final String path;
  final Object? cause;
}
