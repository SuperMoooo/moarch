import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  late Directory tempDir;
  late String root;

  File file(String relative) => File(p.joinAll([root, ...relative.split('/')]));

  setUpAll(() async {
    tempDir = Directory.systemTemp.createTempSync('moarch_assets');
    root = tempDir.path;
    file('pubspec.yaml').writeAsStringSync('name: demo\n');
    final logger = Logger(level: Level.quiet);
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: logger))
      ..addCommand(CreateCommand(logger: logger));
    expect(await runner.run(['init', '--path', root, '--all']), 0);
    expect(
      await runner.run(['create', 'flavors', '--path', root, 'dev', 'prod']),
      0,
    );
  });

  tearDownAll(() => tempDir.deleteSync(recursive: true));

  List<String> bundledFolders() {
    final pubspec = loadYaml(file('pubspec.yaml').readAsStringSync()) as Map;
    return ((pubspec['flutter'] as Map)['assets'] as List).cast<String>();
  }

  test('every folder pubspec.yaml bundles exists and survives a git clone', () {
    expect(
      bundledFolders(),
      containsAll(['assets/brand/', 'assets/icons/', 'assets/images/']),
    );
    for (final folder in bundledFolders()) {
      final contents = Directory(p.joinAll([root, ...folder.split('/')]));
      expect(contents.existsSync(), isTrue, reason: folder);
      expect(contents.listSync().whereType<File>(), isNotEmpty, reason: folder);
    }
  });

  test('AppAssets names each bundled folder', () {
    final appAssets = file(
      'lib/core/constants/app_assets.dart',
    ).readAsStringSync();
    for (final folder in ['brand', 'icons', 'images']) {
      expect(
        appAssets,
        contains("static const String $folder = 'assets/$folder';"),
      );
    }
  });

  test(
    'the launcher icon sources share one folder the app does not bundle',
    () {
      for (final config in [
        'flutter_launcher_icons.yaml',
        'flutter_launcher_icons-dev.yaml',
        'flutter_launcher_icons-prod.yaml',
      ]) {
        final yaml = loadYaml(file(config).readAsStringSync()) as Map;
        final icons = yaml['flutter_launcher_icons'] as Map;
        expect(icons['image_path'], startsWith('assets/brand/launcher/'));
      }
      expect(
        Directory(p.join(root, 'assets', 'brand', 'launcher')).existsSync(),
        isTrue,
      );
      expect(bundledFolders(), isNot(contains('assets/brand/launcher/')));
    },
  );

  test('assets/README.md says what goes in each folder', () {
    final guide = file('assets/README.md').readAsStringSync();
    for (final folder in [
      'brand/',
      'brand/launcher/',
      'fonts/',
      'icons/',
      'images/',
    ]) {
      expect(guide, contains('`$folder`'));
    }
  });
}
