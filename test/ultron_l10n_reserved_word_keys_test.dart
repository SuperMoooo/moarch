import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/l10n_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A sign-up screen with the most common button labels there are. Each one
/// turns into a key that is a Dart reserved word once lower-cased.
const _signUpView = r'''
import 'package:material_ui/material_ui.dart';

class SignUpView extends StatelessWidget {
  const SignUpView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('New'),
        Text('Default'),
        Text('Continue'),
      ],
    );
  }
}
''';

/// Dart's reserved words: never a valid getter name, so never a valid
/// translation key for the generated `AppLocalizations` class.
const _reservedWords = {
  'assert', 'break', 'case', 'catch', 'class', 'const', 'continue', //
  'default', 'do', 'else', 'enum', 'extends', 'false', 'final', 'finally',
  'for', 'if', 'in', 'is', 'new', 'null', 'rethrow', 'return', 'super',
  'switch', 'this', 'throw', 'true', 'try', 'var', 'void', 'while', 'with',
};

void main() {
  late Directory root;
  late CommandRunner<int> runner;

  File file(String relative) =>
      File(p.joinAll([root.path, ...relative.split('/')]));
  void write(String relative, String content) =>
      (file(relative)..createSync(recursive: true)).writeAsStringSync(content);

  const viewPath = 'lib/features/auth/presentation/views/sign_up_view.dart';

  setUp(() async {
    root = await Directory.systemTemp.createTemp('ultron_l10n');
    write('pubspec.yaml', 'name: demo\n');
    write(
      'l10n.yaml',
      'arb-dir: lib/l10n\ntemplate-arb-file: app_en.arb\n'
          'output-localization-file: app_localizations.dart\n',
    );
    write('lib/l10n/app_en.arb', '{\n  "@@locale": "en"\n}\n');
    write(viewPath, _signUpView);
    runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(L10nCommand(logger: Logger(level: Level.quiet)));
  });

  tearDown(() async => root.delete(recursive: true));

  test('l10n extract leaves a screen with "Continue", "New" and "Default" '
      'labels compiling', () async {
    expect(await runner.run(['l10n', 'extract', '--path', root.path]), 0);

    final rewritten = file(viewPath).readAsStringSync();
    final errors = parseString(
      content: rewritten,
      throwIfDiagnostics: false,
    ).errors;
    expect(
      errors.map((e) => e.message).toList(),
      isEmpty,
      reason: 'the rewritten screen must still parse:\n$rewritten',
    );
  });

  test(
    'l10n extract never writes a Dart reserved word as a translation key',
    () async {
      expect(await runner.run(['l10n', 'extract', '--path', root.path]), 0);

      final arb =
          jsonDecode(file('lib/l10n/app_en.arb').readAsStringSync())
              as Map<String, dynamic>;
      expect(
        arb.keys.where(_reservedWords.contains).toList(),
        isEmpty,
        reason: 'flutter gen-l10n turns every key into a getter',
      );
    },
  );
}
