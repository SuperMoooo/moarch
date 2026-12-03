@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Feature names `featureNameProblem` accepts, per stack, and the class
/// `init` itself already declares that the feature then declares again.
///
/// The measured list behind `featureNameProblem` covers the classes Flutter
/// and the state packages export, not the ones moarch writes into the
/// project. `ActionState` (Riverpod, `core/utils/action_notifier.dart`) and
/// `StatusState` (bloc, `core/utils/app_status.dart`) are what every
/// feature's state implements, so the feature's own state implements itself
/// and its notifier or bloc gets `ambiguous_import`. `AppAsyncView` and
/// `AppStatusView` are the kit widgets every feature view builds with, so the
/// feature's view calls itself with the kit's arguments.
const _clashes = <({String stack, String name, String projectClass})>[
  (stack: 'riverpod', name: 'action', projectClass: 'ActionState'),
  (stack: 'riverpod', name: 'app_async', projectClass: 'AppAsyncView'),
  (stack: 'bloc', name: 'status', projectClass: 'StatusState'),
  (stack: 'bloc', name: 'app_status', projectClass: 'AppStatusView'),
];

/// The public classes, mixins and enums declared in the Dart files under
/// [dir], by name, each with the files declaring it.
Map<String, List<String>> _declaredIn(Directory dir, String libPath) {
  final declared = <String, List<String>>{};
  final declaration = RegExp(
    r'^(?:(?:abstract|base|final|interface|sealed|mixin)\s+)*'
    r'(?:class|mixin|enum)\s+([A-Z]\w*)',
    multiLine: true,
  );
  for (final file in dir.listSync(recursive: true).whereType<File>()) {
    if (!file.path.endsWith('.dart')) continue;
    for (final match in declaration.allMatches(file.readAsStringSync())) {
      (declared[match[1]!] ??= []).add(
        p.relative(file.path, from: libPath).replaceAll(r'\', '/'),
      );
    }
  }
  return declared;
}

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('ultron_project_clash');
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  for (final (:stack, :name, :projectClass) in _clashes) {
    test(
      'create feature $name ($stack) does not declare a second '
      "$projectClass beside the project's own, or refuses the name",
      () async {
        final init = CommandRunner<int>('moarch', 'test')
          ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
        expect(
          await init.run([
            'init',
            '--path',
            tempDir.path,
            '--all',
            '--state',
            stack,
          ]),
          0,
        );
        final libPath = p.join(tempDir.path, 'lib');
        final projectBefore = _declaredIn(Directory(libPath), libPath);
        expect(
          projectBefore.keys,
          contains(projectClass),
          reason: 'init --all on $stack declares $projectClass',
        );

        final runner = CommandRunner<int>(
          'moarch',
          'test',
        )..addCommand(CreateFeatureCommand(logger: Logger(level: Level.quiet)));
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
        final declaredTwice = {
          for (final MapEntry(key: className, value: files) in _declaredIn(
            feature,
            libPath,
          ).entries)
            if (projectBefore.containsKey(className))
              className: [...projectBefore[className]!, ...files],
        };
        expect(
          declaredTwice,
          isEmpty,
          reason:
              'create feature $name exited 0, and the feature declares classes '
              'the project already has. The files that use them import both '
              '(ambiguous_import), or the feature class shadows the one it was '
              'meant to use, and the project stops compiling',
        );
      },
    );
  }
}
