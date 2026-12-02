// Owner: Member 3 (Interface) — CLI entry point.
//
//   dart run bin/main.dart [--file data/inventory.json] [--today 2026-12-08]
//                          [--warn-days 30] [--no-color]

import 'dart:io';

import 'package:pharmacy_tracker/pharmacy_tracker.dart';

const _usage = '''
Usage: dart run bin/main.dart [options]
  --file <path>       inventory JSON file (default: data/inventory.json)
  --today <date>      pretend today is YYYY-MM-DD (handy for demos)
  --warn-days <n>     "expiring soon" window in days (default: 30)
  --no-color          plain output without ANSI colours
  --help              show this help''';

Future<void> main(List<String> args) async {
  final options = _parseArgs(args);
  if (options == null) {
    stderr.writeln(_usage);
    exitCode = 64; // EX_USAGE
    return;
  }
  final (:file, :today, :warnDays, :color, :help) = options;
  if (help) {
    stdout.writeln(_usage);
    return;
  }
  if (!color) Ansi.enabled = false;

  final inventory = InventoryService(
    storage: StorageService(file),
    clock: today == null ? null : () => today,
    warningDays: warnDays,
  );

  try {
    await inventory.load();
  } on StorageException catch (e) {
    stderr.writeln('Could not open the inventory: ${e.message}'.red);
    exitCode = 1;
    return;
  }

  try {
    await PharmacyCli(inventory, StdConsole()).run();
  } on StorageException catch (e) {
    stderr.writeln('Save failed: ${e.message}'.red);
    exitCode = 1;
  }
}

/// Returns null when the arguments are invalid.
({String file, DateTime? today, int warnDays, bool color, bool help})? _parseArgs(
    List<String> args) {
  var file = 'data/inventory.json';
  DateTime? today;
  var warnDays = 30;
  var color = true, help = false;
  for (var i = 0; i < args.length; i++) {
    String? next() => i + 1 < args.length ? args[++i] : null;
    switch (args[i]) {
      case '--file':
        final path = next();
        if (path == null) return null;
        file = path;
      case '--today':
        today = tryParseDate(next());
        if (today == null) return null;
      case '--warn-days':
        final n = int.tryParse(next() ?? '');
        if (n == null || n < 0) return null;
        warnDays = n;
      case '--no-color':
        color = false;
      case '--help' || '-h':
        help = true;
      default:
        return null;
    }
  }
  return (file: file, today: today, warnDays: warnDays, color: color, help: help);
}
