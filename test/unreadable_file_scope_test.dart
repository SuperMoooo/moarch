import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_theme_command.dart';
import 'package:moarch/src/commands/create/create_widget_command.dart';
import 'package:moarch/src/commands/doctor_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/commands/package_name_command.dart';
import 'package:moarch/src/commands/update_command.dart';
import 'package:moarch/src/templates/misc/skills_templates.dart';
import 'package:moarch/src/utils/injector_utils.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/unreadable_files.dart';

const _gradle = 'android/app/build.gradle.kts';
const _androidManifest = 'android/app/src/main/AndroidManifest.xml';
const _infoPlist = 'ios/Runner/Info.plist';
const _xcodeProject = 'ios/Runner.xcodeproj/project.pbxproj';
const _apiConstants = 'lib/core/constants/api_constants.dart';
const _dataModule = 'lib/config/di/data_module.dart';
const _theme = 'lib/config/theme/app_theme.dart';
const _errorView = 'lib/shared/widgets/error_view.dart';
const _vscode = '.vscode/settings.json';

/// What each file's own check functions may stop saying when it cannot be
/// read, as fragments of the findings `doctor` prints. Every other finding
/// has to survive.
const Map<String, List<String>> _findingsAllowedToGo = {
  _vscode: ['flutterSdkPath'],
  _apiConstants: ['api_constants.dart has no'],
  _theme: [],
  _gradle: ['compiles against', 'com.example', 'Zero-tap sign-in'],
  _androidManifest: ['platform declarations', 'data_module.dart has no'],
  _infoPlist: ['platform declarations'],
  _xcodeProject: ['com.example'],
  _dataModule: ['data_module.dart has no'],
  'l10n.yaml': ['l10n.yaml has no header'],
  '.fvmrc': ['l10n.yaml has no header'],
};

void main() {
  late Directory scaffolded;
  late Directory tempDir;
  late String root;
  late RecordingLogger logger;

  File file(String relative) => fileIn(root, relative);

  Future<int?> run(
    Command<int> Function(Logger logger) command,
    List<String> arguments,
  ) {
    logger = RecordingLogger();
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(command(logger));
    return runner.run(arguments);
  }

  Future<int?> doctor([List<String> flags = const []]) => run(
    (logger) => DoctorCommand(logger: logger),
    ['doctor', '--path', root, ...flags],
  );

  Future<int?> update([List<String> flags = const []]) => run(
    (logger) => UpdateCommand(logger: logger),
    ['update', '--path', root, ...flags],
  );

  Future<int?> createTheme(List<String> flags) => run(
    (logger) => CreateThemeCommand(logger: logger),
    ['theme', '--path', root, ...flags],
  );

  /// The findings of the last `doctor` run, without their hints.
  Set<String> findings() => {
    for (final line in [...logger.errors, ...logger.warnings, ...logger.infos])
      if (RegExp(r'^\s+[✗!·]\s').hasMatch(line)) line.trim(),
  };

  setUpAll(() async {
    scaffolded = Directory.systemTemp.createTempSync('moarch_scope_base');
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
    expect(
      await runner.run([
        ...['init', '--path', scaffolded.path, '--all', '--state', 'riverpod'],
      ]),
      0,
    );
    await _giveEveryCheckAFinding(scaffolded.path);
  });

  tearDownAll(() => scaffolded.deleteSync(recursive: true));

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('moarch_scope');
    root = tempDir.path;
    _copyTree(scaffolded.path, root);
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  group('doctor, with one unreadable file,', () {
    for (final MapEntry(key: relative, value: allowedToGo)
        in _findingsAllowedToGo.entries) {
      for (final MapEntry(key: encoding, value: encode)
          in unreadableEncodings.entries) {
        test('keeps every finding of the checks that do not read $relative '
            '($encoding)', () async {
          await doctor();
          final readable = findings();
          file(relative).saveUnreadable(encode);

          expect(await doctor(), 1);

          final kept = readable.where(
            (finding) => !allowedToGo.any(finding.contains),
          );
          expect(findings(), containsAll(kept));
          expect(
            logger.errors.where(
              (error) => error.contains('$relative is not UTF-8 text'),
            ),
            hasLength(1),
          );
        });
      }
    }

    for (final MapEntry(key: encoding, value: encode)
        in unreadableEncodings.entries) {
      test('keeps the findings that need no pubspec.yaml when it is '
          '$encoding', () async {
        file('pubspec.yaml').saveUnreadable(encode);

        expect(await doctor(), 1);

        expect(
          findings().join('\n'),
          allOf(
            contains('.env is missing'),
            contains('app_env.g.dart'),
            contains('flutterSdkPath'),
            contains('api_constants.dart has no'),
            contains('com.example'),
          ),
        );
      });
    }

    for (final MapEntry(key: encoding, value: encode)
        in unreadableEncodings.entries) {
      test('names both .fvmrc and l10n.yaml when they are $encoding', () async {
        file('.fvmrc').saveUnreadable(encode);
        file('l10n.yaml').saveUnreadable(encode);

        expect(await doctor(), 1);

        for (final relative in ['.fvmrc', 'l10n.yaml']) {
          expect(
            logger.errors.where(
              (error) => error.contains('$relative is not UTF-8 text'),
            ),
            hasLength(1),
            reason: relative,
          );
        }
      });
    }

    test('reports a pubspec.yaml that cannot be opened once, and fixes '
        'nothing', () async {
      final before = snapshotOf(root);

      await withFileThatCannotBeOpened(file('pubspec.yaml'), () async {
        expect(await doctor(['--fix']), 1);
      });

      expect(
        logger.errors.where(
          (error) => error.contains('pubspec.yaml cannot be opened: '),
        ),
        hasLength(1),
      );
      expect(findings().join('\n'), contains('.env is missing'));
      expect(snapshotOf(root), before);
    });
  });

  group('create theme', () {
    const preview = 'lib/shared/views/design_system_view.dart';
    const coreModule = 'lib/config/di/core_module.dart';

    setUp(() async {
      expect(
        await run((logger) => CreateWidgetCommand(logger: logger), [
          ...['widget', '--path', p.join(root, 'lib'), 'design-system'],
        ]),
        0,
      );
    });

    /// Corrupts, one at a time, each file a clean run of [flags] rewrites, and
    /// returns those files.
    Future<List<String>> expectEveryRewrittenFileToStopIt(
      List<String> flags,
    ) async {
      final before = snapshotOf(root);
      expect(await createTheme(flags), 0);
      final after = snapshotOf(root);
      final rewritten = [
        for (final MapEntry(key: relative, value: bytes) in before.entries)
          if (relative.startsWith('lib/') && after[relative] != bytes) relative,
      ];
      _restore(root, before);

      for (final relative in rewritten) {
        for (final MapEntry(key: encoding, value: encode)
            in unreadableEncodings.entries) {
          final original = file(relative).readAsBytesSync();
          file(relative).saveUnreadable(encode);
          final corrupted = snapshotOf(root);

          expect(await createTheme(flags), 1, reason: '$relative ($encoding)');

          expect(snapshotOf(root), corrupted, reason: '$relative ($encoding)');
          expect(
            logger.errors.join('\n'),
            contains('$relative is not UTF-8 text. Save it as UTF-8 text.'),
          );
          file(relative).writeAsBytesSync(original);
        }
      }
      return rewritten;
    }

    test('--no-dark changes nothing when any file it would rewrite is '
        'unreadable', () async {
      final rewritten = await expectEveryRewrittenFileToStopIt([
        '--no-dark',
        '--yes',
      ]);

      expect(rewritten, containsAll([_theme, 'lib/main.dart', preview]));
    });

    test('--dark, adding the theme switch, changes nothing when any file it '
        'would rewrite is unreadable', () async {
      expect(await createTheme(['--no-dark', '--yes']), 0);
      file('lib/core/services/theme_mode_service.dart').deleteSync();
      file('lib/core/services/preferences_service.dart').deleteSync();
      expect(await update(['di-core', '--yes', '--force']), 0);

      final rewritten = await expectEveryRewrittenFileToStopIt([
        '--dark',
        '--yes',
      ]);

      expect(rewritten, containsAll([_theme, coreModule, preview]));
    });
  });

  group('update', () {
    const flavorizr = 'flavorizr.yaml';

    setUp(() {
      file(flavorizr).writeAsStringSync(
        'flavors:\n  dev:\n    app:\n      name: Dev\n'
        '  prod:\n    app:\n      name: Prod\n',
      );
      file(_errorView).writeAsStringSync('// stale\n');
    });

    for (final detection in [flavorizr, _apiConstants, _theme]) {
      for (final MapEntry(key: encoding, value: encode)
          in unreadableEncodings.entries) {
        test('of everything changes no file when $detection is '
            '$encoding', () async {
          file(detection).saveUnreadable(encode);
          final before = snapshotOf(root);

          expect(await update(['--yes', '--force']), 1);

          expect(snapshotOf(root), before);
          expect(
            logger.errors.join('\n'),
            contains('$detection is not UTF-8 text'),
          );
        });
      }
    }

    for (final flag in ['--yes', '--dry-run']) {
      for (final MapEntry(key: encoding, value: encode)
          in unreadableEncodings.entries) {
        test('$flag names two $encoding files its options come '
            'from', () async {
          file(flavorizr).saveUnreadable(encode);
          file(_theme).saveUnreadable(encode);

          expect(await update([flag]), 1);

          expect(
            logger.errors.join('\n'),
            allOf(contains(flavorizr), contains(_theme)),
          );
        });
      }
    }
  });

  group('package-name', () {
    const debugSource =
        'android/app/src/debug/kotlin/com/example/shop/Debug.kt';
    const firebaseFiles = [
      'ios/Runner/GoogleService-Info.plist',
      'lib/firebase_options.dart',
    ];

    Future<int?> rename() => run(
      (logger) => PackageNameCommand(logger: logger),
      ['package-name', 'com.acme.shop', '--path', root],
    );

    void write(String relative, String content) => file(relative)
      ..createSync(recursive: true)
      ..writeAsStringSync(content);

    for (final MapEntry(key: encoding, value: encode)
        in unreadableEncodings.entries) {
      test('stops on a $encoding file in the package folder of another '
          'source set', () async {
        write(debugSource, '// no id in here\n');
        file(debugSource).saveUnreadable(encode);
        final before = snapshotOf(root);

        expect(await rename(), 1);

        expect(snapshotOf(root), before);
        expect(logger.errors.join('\n'), contains(debugSource));
      });

      for (final config in firebaseFiles) {
        test('renames around a $encoding $config that names the old '
            'id', () async {
          write(config, 'bundle id: com.example.shop\n');
          file(config).saveUnreadable(encode);
          final before = snapshotOf(root);

          expect(await rename(), 0);

          expect(snapshotOf(root)[config], before[config]);
          expect(
            file(_gradle).readAsStringSync(),
            contains('namespace = "com.acme.shop"'),
          );
          expect(
            logger.warnings.where((warning) => warning.contains(config)),
            hasLength(1),
          );
        });
      }
    }
  });
}

/// Writes platform files and breaks one thing per check, so `doctor` has a
/// finding from most of its check functions.
Future<void> _giveEveryCheckAFinding(String root) async {
  const platformFiles = {
    _gradle:
        'android {\n    namespace = "com.example.shop"\n'
        '    compileSdk = flutter.compileSdkVersion\n}\n',
    'android/app/src/main/kotlin/com/example/shop/MainActivity.kt':
        'package com.example.shop\n\nclass MainActivity\n',
    _androidManifest:
        '<manifest>\n    <application>\n    </application>\n</manifest>\n',
    _infoPlist: '<plist>\n<dict>\n</dict>\n</plist>\n',
    _xcodeProject: 'PRODUCT_BUNDLE_IDENTIFIER = com.example.shop;\n',
    '.env.example': 'BASE_URL=\n',
    '.fvmrc': '{\n  "flutter": "3.50.0"\n}\n',
  };
  platformFiles.forEach(
    (relative, content) => fileIn(root, relative)
      ..createSync(recursive: true)
      ..writeAsStringSync(content),
  );
  final env = fileIn(root, '.env');
  if (env.existsSync()) env.deleteSync();

  _removeFrom(root, _apiConstants, '// moarch:endpoints');
  _removeFrom(root, _dataModule, InjectorUtils.anchor);
  final l10n = fileIn(root, 'l10n.yaml');
  l10n.writeAsStringSync(
    l10n
        .readAsLinesSync()
        .where((line) => !line.startsWith('header'))
        .join('\n'),
  );

  final skill = SkillsTemplates.forProject(withApiClient: false).last;
  final skillFile = fileIn(root, skill.agentsPath)..deleteSync();
  final manifest = ProjectManifest.load(root)!..forget(root, skillFile.path);
  await manifest.save(root);
}

void _removeFrom(String root, String relative, String fragment) {
  final file = fileIn(root, relative);
  final source = file.readAsStringSync();
  expect(source, contains(fragment), reason: relative);
  file.writeAsStringSync(source.replaceAll(fragment, ''));
}

void _copyTree(String from, String to) {
  for (final source in Directory(from).listSync(recursive: true)) {
    if (source is! File) continue;
    final target = p.join(to, p.relative(source.path, from: from));
    Directory(p.dirname(target)).createSync(recursive: true);
    source.copySync(target);
  }
}

/// Puts the project back as [snapshot] found it.
void _restore(String root, Map<String, String> snapshot) {
  for (final relative in snapshotOf(root).keys) {
    if (!snapshot.containsKey(relative)) fileIn(root, relative).deleteSync();
  }
  snapshot.forEach(
    (relative, bytes) =>
        fileIn(root, relative).writeAsBytesSync(base64.decode(bytes)),
  );
}
