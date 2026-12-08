// Owner: Member 3 (Interface) — GUI entry point.
//
//   dart run bin/gui.dart [--file data/inventory.json] [--today 2026-12-08]
//                         [--warn-days 30] [--port 8080]
//
// Starts a local web server and opens the GUI in the default browser.
// Press Ctrl+C to stop. Changes are written to disk only when you click Save.

import 'dart:io';

import 'package:pharmacy_tracker/gui/gui_server.dart';
import 'package:pharmacy_tracker/pharmacy_tracker.dart';

const _usage = '''
Usage: dart run bin/gui.dart [options]
  --file <path>       inventory JSON file (default: data/inventory.json)
  --today <date>      pretend today is YYYY-MM-DD (handy for demos)
  --warn-days <n>     "expiring soon" window in days (default: 30)
  --port <n>          port to listen on (default: 8080)
  --no-open           do not open the browser automatically
  --help              show this help''';

Future<void> main(List<String> args) async {
  var file = 'data/inventory.json';
  DateTime? today;
  var warnDays = 30, port = 8080;
  var open = true;
  try {
    for (var i = 0; i < args.length; i++) {
      String? next() => i + 1 < args.length ? args[++i] : null;
      switch (args[i]) {
        case '--file':
          file = next() ?? (throw _UsageError());
        case '--today':
          today = tryParseDate(next()) ?? (throw _UsageError());
        case '--warn-days':
          warnDays = int.tryParse(next() ?? '') ?? (throw _UsageError());
        case '--port':
          port = int.tryParse(next() ?? '') ?? (throw _UsageError());
        case '--no-open':
          open = false;
        case '--help' || '-h':
          stdout.writeln(_usage);
          return;
        default:
          throw _UsageError();
      }
    }
  } on _UsageError {
    stderr.writeln(_usage);
    exitCode = 64; // EX_USAGE
    return;
  }

  final inventory = InventoryService(
    storage: StorageService(file),
    clock: today == null ? null : () => today!,
    warningDays: warnDays,
  );
  try {
    await inventory.load();
  } on StorageException catch (e) {
    stderr.writeln('Could not open the inventory: ${e.message}');
    exitCode = 1;
    return;
  }

  final HttpServer server;
  try {
    server = await GuiServer(inventory).start(port: port);
  } on SocketException catch (e) {
    stderr.writeln(
        'Could not listen on port $port (${e.osError?.message ?? e.message}). '
        'Try --port 8081.');
    exitCode = 1;
    return;
  }

  final url = 'http://localhost:${server.port}/';
  stdout.writeln('Pharmacy Tracker GUI running at $url  (Ctrl+C to stop)');
  if (open) _openBrowser(url);
}

class _UsageError implements Exception {}

void _openBrowser(String url) {
  final (cmd, args) = switch (Platform.operatingSystem) {
    'macos' => ('open', [url]),
    'windows' => ('cmd', ['/c', 'start', '', url]),
    _ => ('xdg-open', [url]),
  };
  Process.run(cmd, args).ignore();
}
