import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Feature names `nameProblem` accepts, and the Flutter class (exported by
/// `package:material_ui/material_ui.dart`) the generated code then declares
/// a second time.
const _clashes = {
  'list': 'ListView',
  'page': 'PageView',
  'grid': 'GridView',
  'form': 'FormState',
};

void main() {
  late Directory tempDir;
  late String libPath;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('ultron_flutter_clash');
    final init = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
    expect(
      await init.run([
        'init',
        '--path',
        tempDir.path,
        '--all',
        '--state',
        'riverpod',
      ]),
      0,
    );
    libPath = p.join(tempDir.path, 'lib');
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  // The view is `<Name>View` and the state `<Name>State`. For `list` that is
  // `ListView`, which app_router.dart then imports beside material_ui's own:
  // `dart analyze` reports `ambiguous_import` at the GoRoute, and for `form`
  // in form_view.dart. The command exits 0 and the project stops compiling.
  for (final MapEntry(key: name, value: flutterClass) in _clashes.entries) {
    test('create feature $name does not declare a second $flutterClass beside '
        "Flutter's, or refuses the name", () async {
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(CreateFeatureCommand(logger: Logger(level: Level.quiet)));
      final code = await runner.run([
        'feature',
        '--all',
        '--path',
        libPath,
        name,
      ]);

      final feature = Directory(p.join(libPath, 'features', name));
      if (code != 0) {
        expect(feature.existsSync(), isFalse);
        return;
      }
      final declaring = [
        for (final file in feature.listSync(recursive: true).whereType<File>())
          if (RegExp(
            'class $flutterClass\\b',
          ).hasMatch(file.readAsStringSync()))
            p.relative(file.path, from: libPath).replaceAll(r'\', '/'),
      ];
      expect(
        declaring,
        isEmpty,
        reason:
            'create feature $name exited 0, and these declare $flutterClass, '
            'which material_ui already exports: every file importing both '
            'fails with ambiguous_import',
      );
    });
  }
}
