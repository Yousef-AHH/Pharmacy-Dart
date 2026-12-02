// Owner: Member 3 (Interface)
// Coloured terminal output, written as extension getters on String:
//   print('EXPIRED'.red.bold);

import 'dart:io';

extension Ansi on String {
  /// Colours are on when the terminal supports them and the user has not set
  /// NO_COLOR (https://no-color.org). Tests and `--no-color` switch them off.
  static bool enabled = stdout.supportsAnsiEscapes && !Platform.environment.containsKey('NO_COLOR');

  String _wrap(String code) => enabled ? '\x1B[${code}m$this\x1B[0m' : this;

  String get red => _wrap('31');
  String get green => _wrap('32');
  String get yellow => _wrap('33');
  String get cyan => _wrap('36');
  String get bold => _wrap('1');
  String get dim => _wrap('2');
}
