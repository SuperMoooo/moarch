import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A logger that keeps what was reported as an error.
class _RecordingLogger extends Logger {
  _RecordingLogger() : super(level: Level.quiet);

  final List<String> errors = [];

  @override
  void err(String? message, {LogStyle? style}) => errors.add('$message');
}

/// Every file under [root], by project-relative path, with its bytes.
Map<String, List<int>> _snapshot(String root) => {
  for (final file in Directory(
    root,
  ).listSync(recursive: true).whereType<File>())
    p.relative(file.path, from: root).replaceAll(r'\', '/'): file
        .readAsBytesSync(),
};

/// [text] as UTF-16 LE with a byte-order mark, the way a Windows editor
/// saves it.
List<int> _utf16(String text) => [
  0xFF,
  0xFE,
  for (final unit in text.codeUnits) ...[unit & 0xFF, unit >> 8],
];

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// U41, EDITH round 6: when `create feature` stops on a project file it
/// cannot decode before writing anything, the error a user reads names that
/// file, says nothing was written, and says what to do. Checked on both
/// stacks, since the bloc project's checks read the same files.
void main() {
  for (final stack in ['riverpod', 'bloc']) {
    group('on $stack,', () {
      late Directory tempDir;
      late String root;

      setUp(() async {
        tempDir = Directory.systemTemp.createTempSync(
          'moarch_feature_unreadable_message',
        );
        root = tempDir.path;
        final init = CommandRunner<int>('moarch', 'test')
          ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
        expect(
          await init.run(['init', '--path', root, '--all', '--state', stack]),
          0,
        );
      });

      tearDown(() => tempDir.deleteSync(recursive: true));

      // The three files the checks before the first write read.
      for (final relative in [
        'lib/config/router/app_routes.dart',
        'lib/core/constants/api_constants.dart',
        'pubspec.yaml',
      ]) {
        test('a $relative that is not UTF-8 is named in the error, which '
            'says nothing was written and to save it as UTF-8', () async {
          final file = File(p.joinAll([root, ...relative.split('/')]));
          file.writeAsBytesSync(_utf16(file.readAsStringSync()));
          final before = _snapshot(root);
          final logger = _RecordingLogger();
          final runner = CommandRunner<int>('moarch', 'test')
            ..addCommand(CreateFeatureCommand(logger: logger));

          final code = await runner.run([
            'feature',
            '--all',
            '--path',
            p.join(root, 'lib'),
            'orders',
          ]);

          expect(code, 1);
          final message = logger.errors.join('\n');
          expect(message, contains(p.basename(relative)));
          expect(message, contains('Nothing was written'));
          expect(message, contains('Save it as UTF-8'));
          expect(message, isNot(contains('Unexpected error')));
          final after = _snapshot(root);
          expect(after.keys, unorderedEquals(before.keys));
          expect([
            for (final path in before.keys)
              if (!_sameBytes(after[path]!, before[path]!)) path,
          ], isEmpty);
        });
      }

      // Kept files read only inside the writing phase, where a failure is
      // rolled back. app_database.dart is not written by `init --all`, so it
      // is planted here: any kept file must fail cleanly or be left alone.
      for (final relative in [
        'lib/config/router/app_router.dart',
        'lib/config/di/data_module.dart',
        'lib/config/di/injector.dart',
        if (stack == 'bloc') 'lib/config/di/presentation_module.dart',
        'lib/core/database/app_database.dart',
      ]) {
        test('a $relative that is not UTF-8 never escapes as a raw '
            'exception, and is left byte for byte as it was', () async {
          final file = File(p.joinAll([root, ...relative.split('/')]));
          final text = file.existsSync()
              ? file.readAsStringSync()
              : '// planted\nclass AppDatabase {}\n';
          file
            ..createSync(recursive: true)
            ..writeAsBytesSync(_utf16(text));
          final kept = file.readAsBytesSync();
          final before = _snapshot(root);
          final runner = CommandRunner<int>('moarch', 'test')
            ..addCommand(
              CreateFeatureCommand(logger: Logger(level: Level.quiet)),
            );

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

          expect(escaped, isNull);
          expect(_sameBytes(file.readAsBytesSync(), kept), isTrue);
          if (code != 0) {
            final after = _snapshot(root);
            expect(after.keys, unorderedEquals(before.keys));
            expect([
              for (final path in before.keys)
                if (!_sameBytes(after[path]!, before[path]!)) path,
            ], isEmpty);
          }
        });
      }
    });
  }
}
