// Owner: Member 3 (Interface)
// The CLI talks to a Console instead of stdin/stdout directly, so the same
// menu code can be driven by a script in tests and in the demo.

import 'dart:io';

abstract class Console {
  /// Returns null at end of input (Ctrl-D, or the script ran out).
  String? readLine();
  void write(String text);
  void writeln([String text = '']) => write('$text\n');
}

class StdConsole extends Console {
  @override
  String? readLine() => stdin.readLineSync();

  @override
  void write(String text) => stdout.write(text);
}

/// Feeds pre-recorded answers and records everything printed.
class ScriptedConsole extends Console {
  ScriptedConsole(Iterable<String> inputs, {this.echo = false}) : _inputs = List.of(inputs);

  final List<String> _inputs;
  final bool echo;
  final StringBuffer output = StringBuffer();

  @override
  String? readLine() {
    if (_inputs.isEmpty) return null;
    final line = _inputs.removeAt(0);
    if (echo) write('$line\n');
    return line;
  }

  @override
  void write(String text) {
    output.write(text);
    if (echo) stdout.write(text);
  }
}
