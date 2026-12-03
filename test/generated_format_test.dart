import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A generated project's CI runs `dart format --set-exit-if-changed`, so the
/// first push of a fresh project must not fail it. The templates are plain
/// strings, so nothing else keeps them in the shape the formatter writes:
/// scaffold, then format every Dart file and see what moves.
void main() {
  for (final stack in ['riverpod', 'bloc']) {
    test('a fresh $stack project is already formatted', () async {
      final tempDir = await Directory.systemTemp.createTemp('moarch_format');
      addTearDown(() => tempDir.delete(recursive: true));
      final root = tempDir.path;

      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(InitCommand(logger: Logger(level: Level.quiet)))
        ..addCommand(CreateCommand(logger: Logger(level: Level.quiet)));
      expect(
        await runner.run(['init', '--path', root, '--all', '--state', stack]),
        0,
      );
      expect(
        await runner.run([
          'create',
          'feature',
          'orders',
          '--all',
          '--path',
          p.join(root, 'lib'),
        ]),
        0,
      );

      // The real `dart format`, as the generated project's CI runs it: the
      // package's own formatter lags the SDK's, so it cannot stand in.
      final result = await Process.run(
        'dart',
        ['format', '--output=none', '--show=changed', 'lib'],
        workingDirectory: root,
        runInShell: Platform.isWindows,
      );
      final unformatted = [
        for (final line in (result.stdout as String).split('\n'))
          if (line.startsWith('Changed '))
            line.substring('Changed '.length).trim(),
      ];

      expect(
        unformatted..sort(),
        isEmpty,
        reason: 'run `dart format` on the template behind each of these',
      );
      // A file that does not parse is never "Changed": the formatter skips it,
      // reports it on stderr and exits 65, so the list above stays empty.
      expect(
        result.exitCode,
        0,
        reason: 'dart format could not read every file:\n${result.stderr}',
      );
    });
  }
}
