import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Every file under [root], by project-relative path, with its bytes.
Map<String, List<int>> _snapshot(String root) => {
  for (final file in Directory(
    root,
  ).listSync(recursive: true).whereType<File>())
    p.relative(file.path, from: root).replaceAll(r'\', '/'): file
        .readAsBytesSync(),
};

/// [text] as UTF-16 LE with a byte-order mark, the way a Windows editor
/// saves it: a valid file that no UTF-8 decoder reads.
List<int> _utf16(String text) => [
  0xFF,
  0xFE,
  for (final unit in text.codeUnits) ...[unit & 0xFF, unit >> 8],
];

/// Ultron's U41: a project file `create feature` reads or keeps that is not
/// UTF-8 must be reported like any other failure (`doctor` reports the same
/// file cleanly), not escape the command as a raw exception that the CLI
/// prints as "Unexpected error". Nothing may be written either way.
void main() {
  late Directory tempDir;
  late String root;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('moarch_feature_not_utf8');
    root = tempDir.path;
    final init = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
    expect(
      await init.run(['init', '--path', root, '--all', '--state', 'riverpod']),
      0,
    );
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  // Each is on the list of files `create feature` keeps for its rollback.
  for (final relative in [
    'lib/config/di/data_module.dart',
    'lib/config/router/app_routes.dart',
    'lib/core/constants/api_constants.dart',
    'pubspec.yaml',
  ]) {
    test('a $relative that is not UTF-8 is reported as a failed run, and '
        'nothing is written', () async {
      final file = File(p.joinAll([root, ...relative.split('/')]));
      file.writeAsBytesSync(_utf16(file.readAsStringSync()));
      final before = _snapshot(root);
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(CreateFeatureCommand(logger: Logger(level: Level.quiet)));

      Object? escaped;
      int? code;
      try {
        code = await runner.run([
          'feature',
          '--all',
          '--path',
          p.join(root, 'lib'),
          'orders',
        ]);
      } on Object catch (error) {
        escaped = error;
      }

      expect(
        escaped,
        isNull,
        reason:
            'the command threw instead of reporting the failure, so the CLI '
            'prints "Unexpected error: $escaped"',
      );
      expect(code, isNot(0));
      final after = _snapshot(root);
      expect(after.keys, unorderedEquals(before.keys));
      expect([
        for (final path in before.keys)
          if (!_sameBytes(after[path]!, before[path]!)) path,
      ], isEmpty);
    });
  }
}

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
