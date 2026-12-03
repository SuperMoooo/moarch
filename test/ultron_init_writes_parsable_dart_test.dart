import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Every Dart file under [root] that does not parse, with the parser's first
/// complaint about it.
List<String> _unparsableDartFiles(String root) => [
  for (final file in Directory(
    root,
  ).listSync(recursive: true).whereType<File>())
    if (file.path.endsWith('.dart'))
      for (final error in parseString(
        content: file.readAsStringSync(),
        throwIfDiagnostics: false,
      ).errors.take(1))
        '${p.relative(file.path, from: root).replaceAll(r'\', '/')}: '
            '${error.message}',
];

void main() {
  // `generated_format_test.dart` runs `dart format` over a fresh project and
  // reads only the files it reports as changed. A file that does not parse is
  // never "changed": the formatter skips it with an error on stderr and exit
  // code 65, which that test does not read. So a template with an extra brace
  // (the `dialogs` widget, `lib/shared/widgets/overlays/app_dialogs.dart`)
  // ships in every project and nothing fails.
  for (final stack in ['riverpod', 'bloc']) {
    test('init writes only Dart files that parse ($stack)', () async {
      final tempDir = await Directory.systemTemp.createTemp('ultron_parse');
      addTearDown(() => tempDir.delete(recursive: true));
      final root = tempDir.path;

      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
      expect(
        await runner.run(['init', '--path', root, '--all', '--state', stack]),
        0,
      );

      expect(
        _unparsableDartFiles(root),
        isEmpty,
        reason: 'the generated project cannot compile while these do not parse',
      );
    });
  }
}
