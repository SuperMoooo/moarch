import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_tests_command.dart';
import 'package:moarch/src/commands/create/create_theme_command.dart';
import 'package:moarch/src/commands/create/create_widget_command.dart';
import 'package:moarch/src/commands/doctor_command.dart';
import 'package:moarch/src/commands/update_command.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:moarch/src/utils/scaffold_catalog.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/unreadable_files.dart';

const _conflicted =
    '<<<<<<< HEAD\nversion: 1\n=======\nversion: 2\n>>>>>>> other\n';

void main() {
  late Directory tempDir;
  late String root;
  late RecordingLogger logger;

  File file(String relative) => fileIn(root, relative);
  File manifestFile() => file(ProjectManifest.fileName);

  Future<int?> run(Command<int> Function(Logger logger) command, String line) {
    logger = RecordingLogger();
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(command(logger));
    return runner.run(line.split(' '));
  }

  final commands = <String, Future<int?> Function()>{
    'doctor': () =>
        run((logger) => DoctorCommand(logger: logger), 'doctor --path $root'),
    'update': () => run(
      (logger) => UpdateCommand(logger: logger),
      'update --path $root --yes constants',
    ),
    'create theme': () => run(
      (logger) => CreateThemeCommand(logger: logger),
      'theme --path $root --dry-run',
    ),
    'create widget': () => run(
      (logger) => CreateWidgetCommand(logger: logger),
      'widget --path ${p.join(root, 'lib')} toast',
    ),
    'create tests': () => run(
      (logger) => CreateTestsCommand(logger: logger),
      'tests --path ${p.join(root, 'lib')}',
    ),
  };

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('moarch_manifest_encoding');
    root = tempDir.path;
    file('pubspec.yaml').writeAsStringSync(
      'name: demo\ndependencies:\n  flutter_riverpod: ^3.0.0\n',
    );
    Directory(p.join(root, 'lib', 'features')).createSync(recursive: true);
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

  for (final MapEntry(key: command, value: runCommand) in commands.entries) {
    for (final MapEntry(key: encoding, value: encode)
        in unreadableEncodings.entries) {
      test('$command says a $encoding .moarch.yaml is not UTF-8 text, and '
          'leaves it as it is', () async {
        final saved = encode(manifestFile().readAsStringSync());
        manifestFile().writeAsBytesSync(saved);

        await runCommand();

        expect(
          logger.warnings.join('\n'),
          allOf(
            contains('.moarch.yaml is not UTF-8 text'),
            contains('Save it as UTF-8 text'),
          ),
        );
        expect(
          logger.everything,
          allOf(
            isNot(contains('merge conflict')),
            isNot(contains('No .moarch.yaml')),
          ),
        );
        expect(manifestFile().readAsBytesSync(), saved);
      });
    }

    test('$command still suspects a merge conflict in a .moarch.yaml that is '
        'text but not valid YAML', () async {
      manifestFile().writeAsStringSync(_conflicted);

      await runCommand();

      expect(
        logger.warnings.join('\n'),
        allOf(contains('cannot be read'), contains('merge conflict')),
      );
      expect(logger.everything, isNot(contains('No .moarch.yaml')));
    });
  }

  for (final command in ['doctor', 'update', 'create theme']) {
    test('$command says why a .moarch.yaml in use by another program cannot '
        'be opened', () async {
      await withFileThatCannotBeOpened(manifestFile(), commands[command]!);

      expect(
        logger.warnings.join('\n'),
        contains('.moarch.yaml cannot be opened'),
      );
      expect(logger.everything, isNot(contains('merge conflict')));
    });
  }

  test('create theme still says when there is no .moarch.yaml', () async {
    manifestFile().deleteSync();

    await commands['create theme']!();

    expect(logger.warnings.join('\n'), contains('No .moarch.yaml'));
  });
}
