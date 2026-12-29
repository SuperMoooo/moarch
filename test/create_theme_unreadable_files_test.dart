import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:moarch/src/commands/create/create_theme_command.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:moarch/src/utils/scaffold_catalog.dart';
import 'package:test/test.dart';

import 'support/unreadable_files.dart';

const _theme = 'lib/config/theme/app_theme.dart';
const _design = 'lib/core/constants/app_design.dart';

void main() {
  late Directory tempDir;
  late String root;
  late RecordingLogger logger;

  File file(String relative) => fileIn(root, relative);

  Future<int?> createTheme(List<String> arguments) {
    logger = RecordingLogger();
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateThemeCommand(logger: logger));
    return runner.run(['theme', '--path', root, ...arguments]);
  }

  /// A project with one brand theme, as moarch wrote it, so `create theme`
  /// wants to rewrite the theme and the design constants.
  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('moarch_theme_unreadable');
    root = tempDir.path;
    file('pubspec.yaml').writeAsStringSync(
      'name: demo\ndependencies:\n  flutter_riverpod: ^3.0.0\n',
    );
    final manifest = ProjectManifest.loadOrCreate(root);
    for (final name in ['constants', 'theme', 'status-colors', 'shadows']) {
      final spec = ScaffoldCatalog.byName(name)!;
      final content = spec.template(ScaffoldContext.detect(root));
      file(spec.path)
        ..createSync(recursive: true)
        ..writeAsStringSync(content);
      manifest.record(root, file(spec.path).path, content);
    }
    await manifest.save(root);
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  for (final MapEntry(key: encoding, value: encode)
      in unreadableEncodings.entries) {
    for (final unreadable in ['pubspec.yaml', _theme, _design]) {
      test('changes nothing when $unreadable is $encoding', () async {
        file(unreadable).saveUnreadable(encode);
        final before = snapshotOf(root);

        expect(await createTheme(['--yes']), 1);

        expect(snapshotOf(root), before);
        expect(
          logger.errors.join('\n'),
          allOf(contains(unreadable), contains('Save it as UTF-8 text')),
        );
      });
    }

    for (final flag in ['--yes', '--dry-run']) {
      test('names both $encoding files with $flag', () async {
        file(_theme).saveUnreadable(encode);
        file(_design).saveUnreadable(encode);

        expect(await createTheme([flag]), 1);

        expect(
          logger.errors.join('\n'),
          allOf(contains(_theme), contains(_design)),
        );
      });
    }
  }
}
