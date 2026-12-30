import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_firebase_apps_command.dart';
import 'package:moarch/src/commands/create/create_flavors_command.dart';
import 'package:moarch/src/commands/env_command.dart';
import 'package:moarch/src/templates/misc/dev_templates.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  final logger = Logger(level: Level.quiet);
  late Directory tempDir;
  late List<List<String>> ran;
  late int exitCodeOfTool;
  late bool toolWritesAppEnv;

  Future<int> runTool(
    String executable,
    List<String> arguments, {
    required String workingDirectory,
  }) async {
    ran.add([executable, ...arguments]);
    if (toolWritesAppEnv && arguments.contains('build_runner')) {
      File(
        p.join(workingDirectory, 'lib/config/env/app_env.g.dart'),
      ).writeAsStringSync('// new values\n');
    }
    return exitCodeOfTool;
  }

  File file(String path) =>
      File(p.join(tempDir.path, p.joinAll(path.split('/'))));
  void write(String path, String content) => file(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  Future<int?> moarch(List<String> arguments, {bool onMacOS = false}) {
    final create = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateFlavorsCommand(logger: logger))
      ..addCommand(EnvCommand(logger: logger, runner: runTool))
      ..addCommand(
        CreateFirebaseAppsCommand(
          logger: logger,
          runner: runTool,
          onMacOS: onMacOS,
        ),
      );
    return create.run([
      arguments.first,
      '--path',
      tempDir.path,
      ...arguments.skip(1),
    ]);
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('moarch_flavors');
    ran = [];
    exitCodeOfTool = 0;
    toolWritesAppEnv = true;
    write(
      'pubspec.yaml',
      'name: shop_app\ndependencies:\n  firebase_core: ^4.0.0\n'
          'dev_dependencies:\n',
    );
    write('.gitignore', 'build/\n');
    write('.env', 'BASE_URL=https://api.example.com\n');
  });

  tearDown(() async => tempDir.delete(recursive: true));

  group('create flavors', () {
    test('writes the flavors, their values and the enum', () async {
      expect(await moarch(['flavors', 'dev', 'prod']), 0);

      expect(file('flavorizr.yaml').existsSync(), isTrue);
      for (final flavor in ['dev', 'prod']) {
        expect(
          file('.env.$flavor').readAsStringSync(),
          contains('BASE_URL=https://api.example.com'),
        );
        expect(file('.gitignore').readAsStringSync(), contains('.env.$flavor'));
      }
      final appFlavor = file('lib/config/env/app_flavor.dart');
      expect(appFlavor.readAsStringSync(), contains('enum AppFlavor'));
    });

    test('a second run keeps the values someone filled in', () async {
      await moarch(['flavors', 'dev', 'prod']);
      write('.env.dev', 'BASE_URL=https://dev.example.com\n');

      expect(await moarch(['flavors']), 0);
      expect(
        file('.env.dev').readAsStringSync(),
        'BASE_URL=https://dev.example.com\n',
      );
    });

    test(
      'debugging a flavor in the editor switches its values first',
      () async {
        await moarch(['flavors', 'dev', 'prod']);

        expect(
          file('.vscode/tasks.json').readAsStringSync(),
          contains('"moarch: env dev"'),
        );
      },
    );

    test('an untouched launch.json gets the flavors and their tasks', () async {
      await _writeUntouchedLaunch(tempDir.path);
      await moarch(['flavors', 'dev', 'prod']);

      final launch = file('.vscode/launch.json').readAsStringSync();
      expect(launch, contains('"preLaunchTask": "moarch: env dev"'));
      expect(launch, contains('"preLaunchTask": "moarch: env prod"'));
      expect(launch, isNot(contains('"name": "debug"')));
    });

    test('names no task that a hand-written tasks.json lacks', () async {
      await _writeUntouchedLaunch(tempDir.path);
      write('.vscode/tasks.json', '{"version": "2.0.0", "tasks": []}\n');
      await moarch(['flavors', 'dev', 'prod']);

      expect(
        file('.vscode/tasks.json').readAsStringSync(),
        '{"version": "2.0.0", "tasks": []}\n',
      );
      final launch = file('.vscode/launch.json').readAsStringSync();
      expect(launch, contains('--flavor'));
      expect(launch, isNot(contains('preLaunchTask')));
    });

    test('refuses names that are not the ones flavorizr.yaml has', () async {
      await moarch(['flavors', 'dev', 'prod']);
      final before = file('flavorizr.yaml').readAsStringSync();

      expect(await moarch(['flavors', 'qa', 'prod']), 1);
      expect(file('flavorizr.yaml').readAsStringSync(), before);
      expect(file('.env.qa').existsSync(), isFalse);
    });
  });

  group('env', () {
    setUp(() async {
      await moarch(['flavors', 'dev', 'prod']);
      write('.env.dev', 'BASE_URL=https://dev.example.com\n');
      write('lib/config/env/app_env.g.dart', '// old values\n');
    });

    test('switches .env and regenerates AppEnv', () async {
      expect(await moarch(['env', 'dev']), 0);

      expect(
        file('.env').readAsStringSync(),
        'BASE_URL=https://dev.example.com\n',
      );
      expect(
        file('lib/config/env/app_env.g.dart').readAsStringSync(),
        '// new values\n',
      );
      expect(ran.single, contains('build_runner'));
    });

    test('never lets build_runner restore the values from its cache', () async {
      await moarch(['env', 'dev']);
      await moarch(['env', 'prod']);

      final options = [
        for (final arguments in ran)
          arguments.singleWhere(
            (argument) =>
                argument.startsWith('--define=envied_generator:envied='),
          ),
      ];
      expect(options.toSet(), hasLength(2));
    });

    test('does nothing the second time', () async {
      await moarch(['env', 'dev']);
      expect(await moarch(['env', 'dev']), 0);
      expect(ran, hasLength(1));

      expect(await moarch(['env', 'dev', '--force']), 0);
      expect(ran, hasLength(2));
    });

    test('regenerates when a value, the class or the output changed', () async {
      await moarch(['env', 'dev']);
      final changes = {
        '.env.dev': 'BASE_URL=https://dev2.example.com\n',
        'lib/config/env/app_env.dart': '// a new key\n',
        'lib/config/env/app_env.g.dart': '// old values from a cache\n',
      };
      for (final MapEntry(key: path, value: content) in changes.entries) {
        ran.clear();
        write(path, content);
        expect(await moarch(['env', 'dev']), 0, reason: path);
        expect(ran, hasLength(1), reason: path);
      }
      expect(file('.env').readAsStringSync(), contains('dev2.example.com'));
    });

    test('tries again after a failed generation', () async {
      toolWritesAppEnv = false;
      await moarch(['env', 'dev']);
      toolWritesAppEnv = true;

      expect(await moarch(['env', 'dev']), 0);
      expect(ran, hasLength(2));
    });

    test('does not throw away values no flavor has', () async {
      write('.env', 'BASE_URL=https://only-here.example.com\n');

      expect(await moarch(['env', 'dev']), 1);
      expect(file('.env').readAsStringSync(), contains('only-here'));
      expect(ran, isEmpty);

      expect(await moarch(['env', 'dev', '--force']), 0);
      expect(file('.env').readAsStringSync(), contains('dev.example.com'));
    });

    test('refuses a flavor that does not exist, and a missing file', () async {
      expect(await moarch(['env', 'qa']), 1);
      file('.env.dev').deleteSync();
      expect(await moarch(['env', 'dev']), 1);
      expect(ran, isEmpty);
    });

    test('does not call it done when nothing was generated', () async {
      toolWritesAppEnv = false;
      expect(await moarch(['env', 'dev']), 1);
    });

    test('hands on the exit code of build_runner', () async {
      exitCodeOfTool = 78;
      expect(await moarch(['env', 'dev']), 78);
    });

    test('lists the flavors without touching anything', () async {
      final before = file('.env').readAsStringSync();
      expect(await moarch(['env']), 0);
      expect(file('.env').readAsStringSync(), before);
      expect(ran, isEmpty);
    });
  });

  group('create firebase-apps', () {
    test('runs flutterfire once per flavor, each with its own paths', () async {
      await moarch(['flavors', 'dev', 'prod']);

      expect(await moarch(['firebase-apps', 'shop-1a2b3']), 0);
      expect(ran, hasLength(2));
      expect(ran.first.first, 'flutterfire');
      expect(
        ran.first,
        contains('--android-out=android/app/src/dev/google-services.json'),
      );
      expect(ran.last.join(' '), contains('src/prod/google-services.json'));
      for (final arguments in ran) {
        expect(arguments, contains('--project=shop-1a2b3'));
      }
    });

    test('refuses an id a shell could read as something else', () async {
      await moarch(['flavors', 'dev', 'prod']);

      for (final id in ['shop & calc', r'$(whoami)', 'a', 'Shop-1a2b3']) {
        expect(await moarch(['firebase-apps', id]), 1, reason: id);
      }
      expect(ran, isEmpty);
    });

    test('says so when there are no flavors', () async {
      expect(await moarch(['firebase-apps', 'shop-1a2b3']), 1);
      expect(ran, isEmpty);
    });

    test('on a Mac waits for the Xcode configurations', () async {
      await moarch(['flavors', 'dev', 'prod']);
      expect(await moarch(['firebase-apps', 'shop-1a2b3'], onMacOS: true), 1);
      expect(ran, isEmpty);
    });

    test('stops at the first failure with its exit code', () async {
      await moarch(['flavors', 'dev', 'prod']);
      exitCodeOfTool = 3;
      expect(await moarch(['firebase-apps', 'shop-1a2b3']), 3);
      expect(ran, hasLength(1));
    });
  });
}

Future<void> _writeUntouchedLaunch(String root) async {
  final launch = File(p.join(root, '.vscode', 'launch.json'))
    ..createSync(recursive: true)
    ..writeAsStringSync(DevTemplates.vscodeLaunch());
  final manifest = ProjectManifest.loadOrCreate(root)
    ..record(root, launch.path, DevTemplates.vscodeLaunch());
  await manifest.save(root);
}
