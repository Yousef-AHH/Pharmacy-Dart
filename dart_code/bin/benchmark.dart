// Owner: Member 3 (Testing) — Dart side of the Dart-vs-Java benchmark.
//
// Runs 100,000 FEFO dispense operations, each followed by a stock-status
// classification, on 1,000 medicines. The workload comes from a seeded
// pseudo-random generator that is identical in java/src/pharmacy/Benchmark.java,
// so both programs do exactly the same work and must print the same checksum.
//
//   dart run bin/benchmark.dart                 (JIT)
//   dart compile exe bin/benchmark.dart -o build/benchmark && build/benchmark   (AOT)

import 'dart:io';

import 'package:pharmacy_tracker/pharmacy_tracker.dart';

const medicineCount = 1000;
const batchesPerMedicine = 5;
const operations = 100000;
const runs = 7;

/// Same linear congruential generator as the Java version.
class Lcg {
  Lcg(this._seed);
  int _seed;
  int next() => _seed = (_seed * 1103515245 + 12345) & 0x7fffffff;
}

typedef RunResult = ({int micros, String checksum});

RunResult runOnce() {
  final rnd = Lcg(42);
  final today = DateTime.utc(2026, 12, 1);

  final meds = <Medicine>[];
  for (var i = 0; i < medicineCount; i++) {
    final reorder = 20 + rnd.next() % 30;
    final m = Medicine(
      id: 'M$i',
      brandName: 'Brand $i',
      activeIngredient: 'ingredient ${i % 50}',
      strength: '500 mg',
      form: DosageForm.tablet,
      reorderLevel: reorder,
    );
    for (var j = 0; j < batchesPerMedicine; j++) {
      final expiryOffset = rnd.next() % 400 - 60;
      final qty = 20 + rnd.next() % 180;
      final cost = (100 + rnd.next() % 900) / 100;
      m.addBatch(Batch(
          lot: 'L$i-$j',
          expiry: today.add(Duration(days: expiryOffset)),
          qty: qty,
          costPrice: cost));
    }
    meds.add(m);
  }

  var dispensed = 0, shortfall = 0, allocations = 0, restocks = 0;
  final statusCounts = List.filled(5, 0);

  final watch = Stopwatch()..start();
  for (var k = 0; k < operations; k++) {
    final m = meds[rnd.next() % medicineCount];
    final q = 1 + rnd.next() % 25;
    final r = fefoDispense(m.mutableBatches, q, today: today, allowPartial: true);
    dispensed += r.dispensed;
    shortfall += r.shortfall;
    allocations += r.allocations.length;
    if (r.shortfall > 0) {
      final offset = 30 + rnd.next() % 500;
      m.addBatch(
          Batch(lot: 'R$k', expiry: today.add(Duration(days: offset)), qty: 200, costPrice: 1.0));
      restocks++;
    }
    final status = classify(m.mutableBatches, reorderLevel: m.reorderLevel, today: today);
    statusCounts[status.severity]++;
  }
  watch.stop();

  return (
    micros: watch.elapsedMicroseconds,
    checksum: 'dispensed=$dispensed shortfall=$shortfall allocations=$allocations '
        'restocks=$restocks statuses=$statusCounts',
  );
}

void main() {
  final times = <double>[];
  String? checksum;
  for (var i = 0; i < runs; i++) {
    final (:micros, checksum: sum) = runOnce();
    times.add(micros / 1000);
    if (checksum != null && checksum != sum) throw StateError('Non-deterministic run!');
    checksum = sum;
  }
  final sorted = [...times]..sort();
  stdout.writeln('Dart FEFO benchmark: $operations dispense + classify operations, '
      '$medicineCount medicines');
  stdout.writeln('checksum: $checksum');
  stdout.writeln('run times (ms): ${times.map((t) => t.toStringAsFixed(1)).join(', ')}');
  stdout.writeln('first run: ${times.first.toStringAsFixed(1)} ms   '
      'best: ${sorted.first.toStringAsFixed(1)} ms   '
      'median: ${sorted[sorted.length ~/ 2].toStringAsFixed(1)} ms');
}
