import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/utils/router_utils.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Every file under [root], by project-relative path, with its content.
Map<String, String> _snapshot(String root) => {
  for (final file in Directory(
    root,
  ).listSync(recursive: true).whereType<File>())
    p.relative(file.path, from: root).replaceAll(r'\', '/'): base64.encode(
      file.readAsBytesSync(),
    ),
};

/// Makes [path] read-only, or writable again, the way the platform does it:
/// `dart:io` has no call for either.
Future<void> _setReadOnly(String path, {required bool readOnly}) async {
  final result = Platform.isWindows
      ? await Process.run('attrib', [readOnly ? '+R' : '-R', path])
      : await Process.run('chmod', [readOnly ? '444' : '644', path]);
  expect(result.exitCode, 0, reason: '${result.stderr}');
}

void main() {
  late Directory tempDir;
  late String root;
  late String routerFile;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('moarch_feature_rollback');
    root = tempDir.path;
    final init = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
    expect(
      await init.run(['init', '--path', root, '--all', '--state', 'riverpod']),
      0,
    );
    routerFile = RouterUtils.routerFileFor(p.join(root, 'lib'));
  });

  tearDown(() async {
    await _setReadOnly(routerFile, readOnly: false);
    tempDir.deleteSync(recursive: true);
  });

  test('a create feature that fails at its last step leaves every file as '
      'it found it', () async {
    final before = _snapshot(root);
    // The route is the last thing a feature registers, so a router that
    // cannot be written fails the run after the endpoint, the locator and
    // the manifest were already patched.
    await _setReadOnly(routerFile, readOnly: true);

    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateFeatureCommand(logger: Logger(level: Level.quiet)));
    final code = await runner.run([
      'feature',
      '--all',
      '--path',
      p.join(root, 'lib'),
      'orders',
    ]);

    expect(code, 1);
    final after = _snapshot(root);
    expect(after.keys, unorderedEquals(before.keys));
    final changed = [
      for (final path in before.keys)
        if (after[path] != before[path]) path,
    ];
    expect(changed, isEmpty, reason: 'still patched after the rollback');
  });

  test('a manifest that is not UTF-8 does not stop create feature, and is '
      'left byte for byte', () async {
    // `doctor` and `update` already report such a manifest as unreadable;
    // keeping the files a run may patch must not be what trips over it.
    final manifest = File(p.join(root, '.moarch.yaml'));
    final utf16 = [
      0xFF,
      0xFE,
      for (final unit in manifest.readAsStringSync().codeUnits) ...[
        unit & 0xFF,
        unit >> 8,
      ],
    ];
    manifest.writeAsBytesSync(utf16);

    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateFeatureCommand(logger: Logger(level: Level.quiet)));
    final code = await runner.run([
      'feature',
      '--all',
      '--path',
      p.join(root, 'lib'),
      'orders',
    ]);

    expect(code, 0);
    expect(
      Directory(p.join(root, 'lib', 'features', 'orders')).existsSync(),
      isTrue,
    );
    expect(manifest.readAsBytesSync(), utf16);
  });
}
