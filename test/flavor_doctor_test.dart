import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/utils/project_inspector.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// What `doctor` says about flavors.
void main() {
  late Directory project;

  File file(String path) =>
      File(p.joinAll([project.path, ...p.posix.split(path)]));

  Future<void> write(String path, String content) async {
    await file(path).create(recursive: true);
    await file(path).writeAsString(content);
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
