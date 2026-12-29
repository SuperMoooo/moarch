import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _shortName = 'a';
const _longName = 'customer_subscription_invoice_adjustments';

/// How a generated line breaks depends on how long the feature's name is, so
/// the shortest and a very long one must both come out formatted.
void main() {
  for (final stack in ['riverpod', 'bloc']) {
    test('$stack features are formatted whatever their name', () async {
      final tempDir = await Directory.systemTemp.createTemp('moarch_names');
      addTearDown(() => tempDir.delete(recursive: true));
      final root = tempDir.path;
      final libPath = p.join(root, 'lib');

      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(InitCommand(logger: Logger(level: Level.quiet)))
        ..addCommand(CreateCommand(logger: Logger(level: Level.quiet)));
      Future<void> runMoarch(List<String> arguments) async =>
          expect(await runner.run(arguments), 0, reason: arguments.join(' '));

      await runMoarch(['init', '--path', root, '--all', '--state', stack]);
      for (final name in [_shortName, _longName]) {
        await runMoarch([
          ...['create', 'feature', name, '--all', '--path', libPath],
        ]);
      }
      await runMoarch([
        ...['create', 'model', _longName, 'payment_reference'],
        ...['--path', libPath],
      ]);
      if (stack == 'bloc') {
        await runMoarch([
          ...['create', 'bloc', _longName, 'invoice_adjustment_history'],
          ...['--path', libPath],
        ]);
      }

      await runMoarch(['create', 'empty-factories', '--path', libPath]);

      expect(await _unformattedFiles(root), isEmpty);
    });
  }
}

Future<List<String>> _unformattedFiles(String root) async {
  final result = await Process.run(
    'dart',
    ['format', '--output=none', '--show=changed', 'lib'],
    workingDirectory: root,
    runInShell: Platform.isWindows,
  );
  expect(result.exitCode, 0, reason: '${result.stderr}');
  return [
    for (final line in (result.stdout as String).split('\n'))
      if (line.startsWith('Changed ')) line.trim(),
  ];
}
