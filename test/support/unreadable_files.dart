import 'dart:convert';
import 'dart:io';

import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

/// The three ways a project file ends up unreadable, by name: each turns the
/// file's text into the bytes an editor saved instead of UTF-8.
final Map<String, List<int> Function(String text)> unreadableEncodings = {
  'Latin-1': _latin1,
  'UTF-16 with a byte-order mark': (text) => [0xFF, 0xFE, ...utf16Le(text)],
  'UTF-16 without a byte-order mark': utf16Le,
};

/// [text] in Latin-1 with an accented letter added, so it holds a byte UTF-8
/// refuses. What Latin-1 has no letter for (a dash) becomes a hyphen.
List<int> _latin1(String text) => [
  for (final unit in '$text\né\n'.codeUnits)
    unit <= 0xFF ? unit : '-'.codeUnitAt(0),
];

/// [text] as UTF-16 little-endian, with no byte-order mark.
List<int> utf16Le(String text) => [
  for (final unit in text.codeUnits) ...[unit & 0xFF, unit >> 8],
];

/// [text] as UTF-16 big-endian, with no byte-order mark.
List<int> utf16Be(String text) => [
  for (final unit in text.codeUnits) ...[unit >> 8, unit & 0xFF],
];

/// The file at [relative], a forward-slash path under [root].
File fileIn(String root, String relative) =>
    File(p.joinAll([root, ...p.posix.split(relative)]));

/// Saves a file the way an editor set to another encoding would.
extension SaveUnreadable on File {
  /// Replaces this UTF-8 file with the same text encoded by [encode].
  void saveUnreadable(List<int> Function(String text) encode) =>
      writeAsBytesSync(encode(readAsStringSync()));
}

/// Every file under [root], by project-relative path, with its bytes encoded
/// so two snapshots compare with `equals`.
Map<String, String> snapshotOf(String root) => {
  for (final file in Directory(
    root,
  ).listSync(recursive: true).whereType<File>())
    p.relative(file.path, from: root).replaceAll(r'\', '/'): base64.encode(
      file.readAsBytesSync(),
    ),
};

/// A logger that keeps what it was given, by level.
class RecordingLogger extends Logger {
  /// Creates a silent logger with nothing recorded.
  RecordingLogger() : super(level: Level.quiet);

  /// What was reported as an error.
  final List<String> errors = [];

  /// What was reported as a warning.
  final List<String> warnings = [];

  /// What was printed as plain information.
  final List<String> infos = [];

  /// Everything printed, whatever its level.
  String get everything => [...errors, ...warnings, ...infos].join('\n');

  @override
  void err(String? message, {LogStyle? style}) => errors.add('$message');

  @override
  void warn(String? message, {LogStyle? style, String tag = 'WARN'}) =>
      warnings.add('$message');

  @override
  void info(String? message, {LogStyle? style}) => infos.add('$message');
}

/// Makes [file] impossible to open while [body] runs: locked on Windows, as an
/// editor would, and without read permission elsewhere.
Future<void> withFileThatCannotBeOpened(
  File file,
  Future<void> Function() body,
) async {
  if (Platform.isWindows) {
    final handle = file.openSync(mode: FileMode.append)
      ..lockSync(FileLock.blockingExclusive);
    try {
      await body();
    } finally {
      handle.closeSync();
    }
    return;
  }
  Process.runSync('chmod', ['000', file.path]);
  try {
    await body();
  } finally {
    Process.runSync('chmod', ['644', file.path]);
  }
}
