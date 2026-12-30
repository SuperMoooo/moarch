import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/utils/project_inspector.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _workflow = '.github/workflows/build_aab.yml';
const _appInfo = 'lib/core/constants/app_info.dart';

/// What `doctor` offers a project that was scaffolded before the Android
/// workflow, `AppInfo` and the analytics consent existed.
void main() {
  late Directory project;

  File file(String path) =>
      File(p.joinAll([project.path, ...p.posix.split(path)]));

  Future<void> write(String path, String content) async {
    await file(path).create(recursive: true);
    await file(path).writeAsString(content);
  }

  Future<void> asWrittenBy(String version, {required List<String> without}) {
    final manifest = ProjectManifest.load(project.path)!;
    for (final path in without) {
      if (file(path).existsSync()) file(path).deleteSync();
    }
    return ProjectManifest(
      version: version,
      generatedAt: DateTime.now(),
      generatedWith: version,
      stack: manifest.stack,
      files: {...manifest.files}
        ..removeWhere((path, _) => without.contains(path)),
    ).save(project.path);
  }

  Future<List<Diagnostic>> findings(String word) async => [
    for (final finding in await ProjectInspector.inspect(project.path))
      if (finding.message.contains(word)) finding,
  ];

  setUp(() async {
    project = await Directory.systemTemp.createTemp('moarch_release_files');
    await write('pubspec.yaml', 'name: demo\ndependencies:\n');
    await write('android/app/build.gradle.kts', 'android {\n}\n');
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
    expect(await runner.run(['init', '--path', project.path, '--all']), 0);
  });

  tearDown(() => project.delete(recursive: true));

  test('a new project has them and is offered nothing', () async {
    expect(file(_workflow).existsSync(), isTrue);
    expect(file(_appInfo).existsSync(), isTrue);
    expect(await findings('app bundle'), isEmpty);
    expect(await findings('AppInfo'), isEmpty);
  });

  test('an older project is offered them, and --fix writes them', () async {
    await asWrittenBy('12.2.0', without: const [_workflow, _appInfo]);

    for (final (word, path) in [
      ('app bundle', _workflow),
      ('AppInfo', _appInfo),
    ]) {
      final offer = (await findings(word)).single;
      expect(offer.severity, DiagnosticSeverity.info);
      expect(await offer.fix!(), contains('moarch update'));
      expect(file(path).existsSync(), isTrue);
      expect(await findings(word), isEmpty);
    }
  });

  test('what was deleted on purpose is not offered again', () async {
    await asWrittenBy('12.2.0', without: const []);
    file(_workflow).deleteSync();
    expect(await findings('app bundle'), isEmpty);
  });

  test('analytics without consent: the files and their packages', () async {
    await asWrittenBy('12.2.0', without: const []);
    await write(
      'lib/core/services/analytics_service.dart',
      'class AnalyticsService {}\n',
    );

    final offer = (await findings('without asking')).single;
    await offer.fix!();
    expect(
      file('lib/core/services/analytics_consent.dart').existsSync(),
      isTrue,
    );
    expect(
      file('lib/shared/widgets/analytics_consent_gate.dart').existsSync(),
      isTrue,
    );
    expect(file('pubspec.yaml').readAsStringSync(), contains('url_launcher:'));
    expect(await findings('without asking'), isEmpty);
  });

  test('a flavorizr.yaml without the Xcode targets is fixed', () async {
    await Directory(p.join(project.path, 'ios')).create();
    await write(
      'flavorizr.yaml',
      'flavors:\n  dev:\n    app:\n      name: "Dev"\n\ninstructions:\n'
          '  - android:buildGradle\n  - ios:xcconfig\n  - ios:plist\n',
    );
    final warning = (await findings('flavorizr.yaml leaves out')).single;
    expect(warning.severity, DiagnosticSeverity.warning);
    await warning.fix!();
    expect(await findings('flavorizr.yaml leaves out'), isEmpty);
  });

  test('each flavor may have its own Firebase files', () async {
    await write(
      'pubspec.yaml',
      'name: demo\ndependencies:\n  cloud_firestore: ^6.0.0\n',
    );
    await write(
      'flavorizr.yaml',
      'flavors:\n  dev:\n    app:\n  prod:\n    app:\n',
    );
    await write('android/app/src/dev/google-services.json', '{}');
    final warning = (await findings('google-services.json')).single;
    expect(warning.message, contains('src/prod/google-services.json'));
    expect(warning.message, isNot(contains('src/dev/')));
    expect(warning.hint, contains('moarch create firebase-apps'));

    await write('android/app/src/prod/google-services.json', '{}');
    expect(await findings('google-services.json'), isEmpty);
  });
}
