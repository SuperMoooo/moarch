import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/templates/core/core_templates.dart';
import 'package:moarch/src/templates/core/zero_tap_templates.dart';
import 'package:moarch/src/templates/misc/zero_tap_docs_templates.dart';
import 'package:moarch/src/templates/stack_templates.dart';
import 'package:moarch/src/utils/file_utils.dart';
import 'package:moarch/src/utils/gradle_utils.dart';
import 'package:moarch/src/utils/kotlin_utils.dart';
import 'package:moarch/src/utils/project_inspector.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:moarch/src/utils/scaffold_catalog.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _gradle = '''
plugins {
    id("com.android.application")
}

android {
    namespace = "com.example.demo"
}

flutter {
    source = "../.."
}
''';

const _mainActivity = '''
package com.example.demo

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity()
''';

const _specs = [
  'restore-key-store',
  'restore-key-datasource',
  'session-restorer',
  'restore-key-channel',
];

const _repository = 'lib/features/auth/data/repositories/auth_repository.dart';
const _mainActivityPath =
    'android/app/src/main/kotlin/com/example/demo/MainActivity.kt';

void main() {
  final stacks = [
    for (final stack in StateManagement.values) StackTemplates(stack),
  ];

  group('templates', () {
    test('the repository uses the restorer only when asked for', () {
      for (final stack in stacks) {
        expect(stack.authRepository(), isNot(contains('SessionRestorer')));
        final repository = stack.authRepository(withZeroTapSignIn: true);
        for (final call in ['createKey()', 'ensureKey()', 'clearKey()']) {
          expect(repository, contains('_restorer.$call'));
        }
        expect(repository, contains('await _restorer.restore()'));
      }
    });

    test('only the two restore calls go out without a session', () {
      for (final stack in stacks) {
        final client = stack.dioClient(
          withAuthFeature: true,
          withZeroTapSignIn: true,
        );
        expect(client, contains('ApiConstants.authRestoreOptions'));
        expect(client, contains('ApiConstants.authRestore,'));
        expect(client, isNot(contains('ApiConstants.authRestoreKey')));
      }
    });

    test('an endpoint is inlined whole when its name starts another', () {
      final source = CoreTemplates.inlineMissingEndpoints(
        ZeroTapTemplates.remoteDatasource(),
        const {},
      );
      expect(source, contains("'/auth/restore-key/options'"));
      expect(source, contains("'/auth/restore/options'"));
      expect(source, isNot(contains('ApiConstants.auth')));
      expect(source, isNot(contains("'KeyOptions")));
    });

    test('the channel answers every method the Dart side calls', () {
      final kotlin = ZeroTapTemplates.restoreKeyChannel();
      final dart = ZeroTapTemplates.restoreKeyStore();
      final called = RegExp(
        r"(?:_ask|invokeMethod<\w+>)\(\s*'(\w+)'",
      ).allMatches(dart).map((match) => match[1]!).toSet();
      expect(called, hasLength(8));
      for (final method in called) {
        expect(kotlin, contains('"$method" ->'));
      }
      expect(dart, contains("MethodChannel('restore_key')"));
      expect(kotlin, contains('"restore_key"'));
    });

    test('the Kotlin method that calls itself declares its type', () {
      expect(
        ZeroTapTemplates.restoreKeyChannel(),
        contains('): Unit = result.guard {'),
      );
    });

    test('the guide names every endpoint the app calls', () {
      final guide = ZeroTapDocsTemplates.rest();
      final paths = RegExp(r"authRestore\w* =\s*'([^']+)'")
          .allMatches(
            CoreTemplates.apiConstants(
              withAuthFeature: true,
              withZeroTapSignIn: true,
            ),
          )
          .map((match) => match[1]!)
          .toList();
      expect(paths, hasLength(4));
      for (final path in paths) {
        expect(guide, contains('`POST $path`'));
      }
      expect(ZeroTapDocsTemplates.firebase(), contains('firebase_auth'));
    });
  });

  group('MainActivity', () {
    void registersOnce(String source) {
      final patched = KotlinUtils.ensureRestoreKeyChannel(source);
      expect('RestoreKeyChannel.register('.allMatches(patched), hasLength(1));
      expect('super.configureFlutterEngine('.allMatches(patched), hasLength(1));
      expect(patched, contains('import restorekey.RestoreKeyChannel'));
      expect(KotlinUtils.ensureRestoreKeyChannel(patched), patched);
    }

    test('gets the override when it has no body', () {
      registersOnce(_mainActivity);
    });

    test('gets the override beside what the class already has', () {
      registersOnce('''
package com.example.demo

import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity() {
    private val answer = 42
}
''');
    });

    test('gets the call in an override that exists', () {
      registersOnce('''
package com.example.demo

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        other(engine)
    }
}
''');
    });

    test('is left alone when it is written another way', () {
      const source = 'class MainActivity : BaseActivity() {\n}\n';
      expect(KotlinUtils.ensureRestoreKeyChannel(source), source);
    });
  });

  test('Gradle gets both dependencies, once', () {
    final patched = GradleUtils.ensureCredentials(_gradle);
    expect(GradleUtils.hasCredentials(_gradle), isFalse);
    expect(GradleUtils.hasCredentials(patched), isTrue);
    expect('implementation('.allMatches(patched), hasLength(2));
    expect(GradleUtils.ensureCredentials(patched), patched);
  });

  group('doctor', () {
    late Directory project;

    File file(String path) =>
        File(p.joinAll([project.path, ...p.posix.split(path)]));

    Future<void> write(String path, String content) async {
      await file(path).create(recursive: true);
      await file(path).writeAsString(content);
    }

    Future<List<Diagnostic>> zeroTapFindings() async => [
      for (final finding in await ProjectInspector.inspect(project.path))
        if (finding.message.contains(
          RegExp('Zero-tap|SessionRestorer|new Android phone'),
        ))
          finding,
    ];

    Future<void> scaffold(StateManagement stack) async {
      await write('android/app/build.gradle.kts', _gradle);
      await write(_mainActivityPath, _mainActivity);
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
      await runner.run([
        'init',
        '--path',
        project.path,
        '--all',
        '--state',
        stack.name,
      ]);
      FileUtils.beginSession();
    }

    /// Turns the project into one an older moarch wrote: no zero-tap sign-in,
    /// and no record of it.
    Future<void> asWrittenBefore(String version) async {
      final context = ScaffoldContext.detect(project.path);
      final paths = [
        for (final name in _specs)
          ScaffoldCatalog.byName(name)!.pathIn(context),
      ];
      for (final path in paths) {
        await file(path).delete();
      }
      await write('android/app/build.gradle.kts', _gradle);
      await write(_mainActivityPath, _mainActivity);
      final manifest = file(ProjectManifest.fileName);
      final lines = (await manifest.readAsString()).split('\n');
      await manifest.writeAsString(
        [
          for (final line in lines)
            if (line.startsWith('generated_with:'))
              "generated_with: '$version'"
            else if (!paths.any(line.contains))
              line,
        ].join('\n'),
      );
    }

    setUp(() async {
      project = await Directory.systemTemp.createTemp('moarch_zero_tap_');
      FileUtils.beginSession();
    });

    tearDown(() => project.delete(recursive: true));

    for (final stack in StateManagement.values) {
      test('init wires every part: ${stack.name}', () async {
        await scaffold(stack);

        final context = ScaffoldContext.detect(project.path);
        expect(context.hasZeroTapSignIn, isTrue);
        expect(
          KotlinUtils.registersRestoreKeyChannel(
            file(_mainActivityPath).readAsStringSync(),
          ),
          isTrue,
        );
        expect(
          file('lib/config/di/data_module.dart').readAsStringSync(),
          contains('SessionRestorer('),
        );
        expect(
          file('docs/AUTH.md').readAsStringSync(),
          contains('/auth/restore-key/options'),
        );
        expect(await zeroTapFindings(), isEmpty);
      });
    }

    test('offers it to an older project, and adds it with --fix', () async {
      await scaffold(StateManagement.riverpod);
      await asWrittenBefore('12.1.0');

      final offer = (await zeroTapFindings()).single;
      expect(offer.severity, DiagnosticSeverity.info);
      await offer.fix!();

      for (final name in _specs) {
        final context = ScaffoldContext.detect(project.path);
        final path = ScaffoldCatalog.byName(name)!.pathIn(context);
        expect(file(path).existsSync(), isTrue, reason: path);
      }
      expect(
        GradleUtils.hasCredentials(
          file('android/app/build.gradle.kts').readAsStringSync(),
        ),
        isTrue,
      );
      expect(await zeroTapFindings(), isEmpty);
    });

    test('never offers it to a project that was asked at init', () async {
      await scaffold(StateManagement.riverpod);
      await asWrittenBefore('12.2.0');
      expect(await zeroTapFindings(), isEmpty);
    });

    test('adds the Android parts that went missing', () async {
      await scaffold(StateManagement.bloc);
      await write('android/app/build.gradle.kts', _gradle);
      await write(_mainActivityPath, _mainActivity);
      await file(ZeroTapTemplates.channelPath).delete();

      final warning = (await zeroTapFindings()).single;
      expect(warning.severity, DiagnosticSeverity.warning);
      expect(warning.message, contains('RestoreKeyChannel.kt'));
      expect(warning.message, contains('build.gradle.kts'));
      expect(warning.message, contains('MainActivity'));
      await warning.fix!();
      expect(await zeroTapFindings(), isEmpty);
    });

    test('points at a repository that never uses it, and leaves it', () async {
      await scaffold(StateManagement.riverpod);
      const edited = 'class AuthRepository {}\n';
      await write(_repository, edited);

      final warning = (await zeroTapFindings()).single;
      expect(warning.isFixable, isFalse);
      expect(warning.hint, contains('docs/AUTH.md'));
      expect(file(_repository).readAsStringSync(), edited);
    });
  });
}
