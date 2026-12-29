import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/doctor_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/templates/misc/skills_templates.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/unreadable_files.dart';

const _androidManifest = 'android/app/src/main/AndroidManifest.xml';
const _infoPlist = 'ios/Runner/Info.plist';

/// One file per kind of check `doctor` runs.
const _filesDoctorReads = [
  'pubspec.yaml',
  '.vscode/settings.json',
  'lib/config/di/data_module.dart',
  'lib/config/router/app_routes.dart',
  'lib/core/constants/api_constants.dart',
  'lib/config/theme/app_theme.dart',
  'android/app/build.gradle.kts',
  _androidManifest,
  _infoPlist,
];

void main() {
  late Directory scaffolded;
  late Directory tempDir;
  late String root;
  late RecordingLogger logger;

  File file(String relative) => fileIn(root, relative);

  Future<int?> doctor([List<String> arguments = const []]) {
    logger = RecordingLogger();
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(DoctorCommand(logger: logger));
    return runner.run(['doctor', '--path', root, ...arguments]);
  }

  List<String> errorsNaming(String relative) =>
      logger.errors.where((error) => error.contains(relative)).toList();

  setUpAll(() async {
    scaffolded = Directory.systemTemp.createTempSync('moarch_doctor_base');
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
    expect(
      await runner.run([
        ...['init', '--path', scaffolded.path, '--all', '--state', 'riverpod'],
      ]),
      0,
    );
    const platformFiles = {
      'android/app/build.gradle.kts':
          'android {\n    namespace = "com.acme.shop"\n'
          '    compileSdk = flutter.compileSdkVersion\n}\n',
      _androidManifest:
          '<manifest>\n    <application>\n    </application>\n</manifest>\n',
      _infoPlist: '<plist>\n<dict>\n</dict>\n</plist>\n',
    };
    platformFiles.forEach((relative, content) {
      File(p.join(scaffolded.path, relative))
        ..createSync(recursive: true)
        ..writeAsStringSync(content);
    });
    // A finding of a check that reads no file at all, and one `--fix` solves.
    final env = File(p.join(scaffolded.path, '.env'));
    if (env.existsSync()) env.deleteSync();
    File(
      p.join(scaffolded.path, '.env.example'),
    ).writeAsStringSync('BASE_URL=\n');
  });

  tearDownAll(() => scaffolded.deleteSync(recursive: true));

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('moarch_doctor_unreadable');
    root = tempDir.path;
    for (final source in scaffolded.listSync(recursive: true)) {
      if (source is! File) continue;
      final target = p.join(
        root,
        p.relative(source.path, from: scaffolded.path),
      );
      Directory(p.dirname(target)).createSync(recursive: true);
      source.copySync(target);
    }
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  for (final MapEntry(key: encoding, value: encode)
      in unreadableEncodings.entries) {
    for (final relative in _filesDoctorReads) {
      test('names a $relative that is $encoding once, and runs the checks '
          'that do not read it', () async {
        file(relative).saveUnreadable(encode);

        expect(await doctor(), 1);

        expect(errorsNaming(relative), hasLength(1));
        expect(logger.infos.join(' '), contains('Save it as UTF-8 text'));
        expect(logger.errors.join('\n'), contains('.env is missing'));
      });
    }

    test('never guesses what an unreadable $encoding pubspec.yaml '
        'says', () async {
      file('pubspec.yaml').saveUnreadable(encode);

      await doctor();

      expect(logger.everything, isNot(contains('missing from pubspec.yaml')));
    });

    test('names both $encoding files that one check reads', () async {
      file(_androidManifest).saveUnreadable(encode);
      file(_infoPlist).saveUnreadable(encode);

      expect(await doctor(), 1);

      expect(errorsNaming(_androidManifest), hasLength(1));
      expect(errorsNaming(_infoPlist), hasLength(1));
    });

    test('--fix applies the fixes that do not need the $encoding '
        'file', () async {
      file(_androidManifest).saveUnreadable(encode);
      final before = snapshotOf(root);

      expect(await doctor(['--fix']), 1);

      final after = snapshotOf(root);
      expect(file('.env').existsSync(), isTrue);
      expect(after[_androidManifest], before[_androidManifest]);
      expect(after[_infoPlist], before[_infoPlist]);
      expect(errorsNaming(_androidManifest), isNotEmpty);
    });

    test('--fix applies nothing when pubspec.yaml is $encoding', () async {
      file('pubspec.yaml').saveUnreadable(encode);
      final before = snapshotOf(root);

      expect(await doctor(['--fix']), 1);

      expect(snapshotOf(root), before);
    });

    test('--fix leaves out a fix that is alone in needing the $encoding '
        'file', () async {
      final skill = SkillsTemplates.forProject(withApiClient: false).last;
      file(skill.agentsPath).deleteSync();
      final manifest = ProjectManifest.load(root)!
        ..forget(root, file(skill.agentsPath).path);
      await manifest.save(root);
      file('.mcp.json').saveUnreadable(encode);
      final before = snapshotOf(root);

      expect(await doctor(['--fix']), 1);

      expect(file('.env').existsSync(), isTrue);
      expect(file(skill.agentsPath).existsSync(), isFalse);
      expect(snapshotOf(root)['.mcp.json'], before['.mcp.json']);
      expect(errorsNaming('.mcp.json'), hasLength(1));
    });
  }

  test('names both .fvmrc and l10n.yaml when neither can be read', () async {
    file('.fvmrc').saveUnreadable(utf16Le);
    file('l10n.yaml').saveUnreadable(utf16Le);

    expect(await doctor(), 1);

    expect(errorsNaming('.fvmrc'), hasLength(1));
    expect(errorsNaming('l10n.yaml'), hasLength(1));
  });

  test('--fix adds firebase_core when only lib/main.dart is '
      'unreadable', () async {
    final pubspec = _useFirestoreWithoutCore(file('pubspec.yaml'));
    file('lib/main.dart').saveUnreadable(utf16Le);

    expect(await doctor(['--fix']), 1);

    expect(pubspec.readAsStringSync(), contains('firebase_core:'));
    expect(errorsNaming('lib/main.dart'), isNotEmpty);
  });

  test('--fix copies .env.example byte for byte, whatever its '
      'encoding', () async {
    file('.env.example').saveUnreadable(unreadableEncodings['Latin-1']!);

    await doctor(['--fix']);

    expect(
      file('.env').readAsBytesSync(),
      file('.env.example').readAsBytesSync(),
    );
  });

  test('--fix applies the other fixes when .env.example cannot be '
      'opened', () async {
    file('.vscode/settings.json').writeAsStringSync('{}\n');
    final pubspec = _useFirestoreWithoutCore(file('pubspec.yaml'));

    await withFileThatCannotBeOpened(file('.env.example'), () async {
      expect(await doctor(['--fix']), 1);
    });

    expect(pubspec.readAsStringSync(), contains('firebase_core:'));
    expect(file('.env').existsSync(), isFalse);
    expect(errorsNaming('.env.example'), hasLength(1));
  });

  test("names a file that cannot be opened, with the system's "
      'reason', () async {
    await withFileThatCannotBeOpened(file(_infoPlist), () async {
      expect(await doctor(), 1);
    });

    expect(errorsNaming(_infoPlist).single, contains('cannot be opened: '));
    expect(logger.errors.join('\n'), contains('.env is missing'));
  });
}

/// Gives the project Firestore and not `firebase_core`, which `--fix` adds.
File _useFirestoreWithoutCore(File pubspec) => pubspec
  ..writeAsStringSync(
    pubspec.readAsStringSync().replaceFirst(
      '\ndependencies:\n',
      '\ndependencies:\n  cloud_firestore: ^6.0.0\n',
    ),
  );
