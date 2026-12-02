// THIS FILE DOES NOT COMPILE, ON PURPOSE.
// Run:  dart run compile_errors/null_safety_error.dart
// Dart refuses to run it and points at the line below: findById returns
// Medicine? (maybe null), so using it without a check is a compile-time error.
// The same mistake in Java compiles and crashes with a NullPointerException
// in front of the customer (see JavaWorkarounds.java, item 1).

import 'package:pharmacy_tracker/pharmacy_tracker.dart';

void main() {
  final inventory = InventoryService();
  final medicine = inventory.findById('MED-999');
  print(medicine.brandName); // ERROR: 'brandName' can't be accessed on a nullable type
}
