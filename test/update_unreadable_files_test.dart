import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:moarch/src/commands/update_command.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:moarch/src/utils/scaffold_catalog.dart';
import 'package:moarch/src/utils/widget_catalog.dart';
import 'package:test/test.dart';

import 'support/unreadable_files.dart';

const _validation = 'lib/core/security/validation_service.dart';
const _errorView = 'lib/shared/widgets/error_view.dart';
const _preview = 'lib/shared/views/design_system_view.dart';
const _theme = 'lib/config/theme/app_theme.dart';

void main() {
  late Directory tempDir;
  late String root;
  late RecordingLogger logger;

  File file(String relative) => fileIn(root, relative);

  void write(String relative, String content) => file(relative)
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  Future<int?> update(List<String> arguments) {
    logger = RecordingLogger();
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(UpdateCommand(logger: logger));
    return runner.run(['update', '--path', root, ...arguments]);
  }

  /// A project whose validation service, error view and preview are one
  /// version behind and untouched, so `update` wants to refresh all three.
  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('moarch_update_unreadable');
    root = tempDir.path;
    write(
      'pubspec.yaml',
      'name: demo\ndependencies:\n  flutter_riverpod: ^3.0.0\n',
    );
    final context = ScaffoldContext.detect(root);
    write(_theme, ScaffoldCatalog.byName('theme')!.template(context));

    final manifest = ProjectManifest.loadOrCreate(root);
    final stale = {
      _validation: ScaffoldCatalog.byName('validation')!.template(context),
      _errorView: WidgetCatalog.byName('error-view')!.template(),
      _preview: WidgetCatalog.byName('design-system')!.template(),
    };
    stale.forEach((relative, current) {
      final content = '// from an older moarch\n$current';
      write(relative, content);
      manifest.record(root, file(relative).path, content);
    });
    await manifest.save(root);
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  for (final MapEntry(key: encoding, value: encode)
      in unreadableEncodings.entries) {
    group('with a $encoding file,', () {
      for (final force in [false, true]) {
        test('refreshes the other files and leaves the unreadable one'
            '${force ? ' even with --force' : ''}', () async {
          file(_validation).saveUnreadable(encode);
          final before = snapshotOf(root);

          final code = await update([
            'validation',
            'error-view',
            '--yes',
            if (force) '--force',
          ]);

          expect(code, 1);
          final after = snapshotOf(root);
          expect(after[_validation], before[_validation]);
          expect(
            file(_errorView).readAsStringSync(),
            WidgetCatalog.byName('error-view')!.template(),
          );
          expect(
            logger.errors.join('\n'),
            allOf(contains(_validation), contains('Save it as UTF-8 text')),
          );
        });
      }

      test('exits 1 when nothing else needed a refresh', () async {
        file(_validation).saveUnreadable(encode);

        expect(await update(['validation', '--yes']), 1);
        expect(logger.errors.join('\n'), contains(_validation));
      });

      test('stops before writing when the options cannot be read', () async {
        file(_theme).saveUnreadable(encode);
        final before = snapshotOf(root);

        final code = await update(['design-system', 'error-view', '--yes']);

        expect(code, 1);
        expect(snapshotOf(root), before);
        expect(
          logger.errors.join('\n'),
          allOf(contains(_theme), contains('Save it as UTF-8 text')),
        );
      });

      test('stops when the unreadable file is both refreshed and read for '
          'the options', () async {
        file(_theme).saveUnreadable(encode);
        final before = snapshotOf(root);

        expect(await update(['theme', 'error-view', '--yes']), 1);
        expect(snapshotOf(root), before);
      });

      test('stops on an unreadable pubspec.yaml', () async {
        file('pubspec.yaml').saveUnreadable(encode);
        final before = snapshotOf(root);

        expect(await update(['error-view', '--yes']), 1);
        expect(snapshotOf(root), before);
        expect(logger.errors.join('\n'), contains('pubspec.yaml'));
      });

      test('ignores an unreadable file no requested template reads', () async {
        file(_theme).saveUnreadable(encode);

        expect(await update(['error-view', '--yes']), 0);
        expect(logger.everything, isNot(contains(_theme)));
        expect(
          file(_errorView).readAsStringSync(),
          WidgetCatalog.byName('error-view')!.template(),
        );
      });

      for (final dryRun in [false, true]) {
        final mode = dryRun ? 'a dry run' : 'a run';

        test('$mode names both unreadable generated files', () async {
          file(_validation).saveUnreadable(encode);
          file(_errorView).saveUnreadable(encode);

          final code = await update([
            'validation',
            'error-view',
            dryRun ? '--dry-run' : '--yes',
          ]);

          expect(code, 1);
          expect(
            logger.errors.join('\n'),
            allOf(contains(_validation), contains(_errorView)),
          );
        });

        test('$mode names both an unreadable option file and an unreadable '
            'generated file', () async {
          file(_theme).saveUnreadable(encode);
          file(_validation).saveUnreadable(encode);
          final before = snapshotOf(root);

          final code = await update([
            'validation',
            'design-system',
            dryRun ? '--dry-run' : '--yes',
          ]);

          expect(code, 1);
          expect(snapshotOf(root), before);
          expect(
            logger.errors.join('\n'),
            allOf(contains(_theme), contains(_validation)),
          );
        });
      }
    });
  }
}
