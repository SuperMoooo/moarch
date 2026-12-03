import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/l10n_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A sentence too long for one line, split the way Dart code splits one:
/// two adjacent string literals, which the language joins into one string.
const _termsView = r'''
import 'package:material_ui/material_ui.dart';

class TermsView extends StatelessWidget {
  const TermsView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text(
      'By continuing you accept the terms of service '
      'and the privacy policy.',
    );
  }
}
''';

void main() {
  late Directory root;
  late CommandRunner<int> runner;

  File file(String relative) =>
      File(p.joinAll([root.path, ...relative.split('/')]));
  void write(String relative, String content) =>
      (file(relative)..createSync(recursive: true)).writeAsStringSync(content);

  const viewPath = 'lib/features/auth/presentation/views/terms_view.dart';

  setUp(() async {
    root = await Directory.systemTemp.createTemp('ultron_l10n_adjacent');
    write('pubspec.yaml', 'name: demo\n');
    write(
      'l10n.yaml',
      'arb-dir: lib/l10n\ntemplate-arb-file: app_en.arb\n'
          'output-localization-file: app_localizations.dart\n',
    );
    write('lib/l10n/app_en.arb', '{\n  "@@locale": "en"\n}\n');
    write(viewPath, _termsView);
    runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(L10nCommand(logger: Logger(level: Level.quiet)));
  });

  tearDown(() async => root.delete(recursive: true));

  test('l10n extract keeps a sentence split over adjacent string literals '
      'compiling', () async {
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
    'l10n extract never splits one sentence into two translation keys',
    () async {
      expect(await runner.run(['l10n', 'extract', '--path', root.path]), 0);

      final arb =
          jsonDecode(file('lib/l10n/app_en.arb').readAsStringSync())
              as Map<String, dynamic>;
      // Either the whole sentence is one key, or it is left for the
      // developer — never two halves a translator sees apart.
      expect(
        arb.values.where(
          (value) =>
              value == 'By continuing you accept the terms of service ' ||
              value == 'and the privacy policy.',
        ),
        isEmpty,
      );
    },
  );
}
