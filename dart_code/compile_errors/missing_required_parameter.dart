// THIS FILE DOES NOT COMPILE, ON PURPOSE.
// Run:  dart run compile_errors/missing_required_parameter.dart
// Batch's expiry date is a REQUIRED named parameter. Forgetting it is caught
// by the compiler. In Java the Builder version compiles, and the missing
// expiry date is only discovered at run time (see JavaWorkarounds.java, item 5).

import 'package:pharmacy_tracker/pharmacy_tracker.dart';

void main() {
  final batch = Batch(lot: 'A12', qty: 100, costPrice: 1.2); // ERROR: 'expiry' is required
  print(batch);
}
