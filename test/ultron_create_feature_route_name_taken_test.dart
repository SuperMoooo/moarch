import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/utils/router_utils.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory tempDir;
  late String libPath;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('ultron_route_taken');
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

  // `init` writes `AppRoutes.home = '/'` (a placeholder Scaffold saying
  // "Home — replace me!") and `AppRoutes.splash`. `RouterUtils.register`
  // sees `static const home ` and `path: AppRoutes.home,` already there and
  // returns `alreadyThere`, so the feature's own view gets no route and no
  // import, while the command prints "Route: AppRoutes.home → /home".
  for (final name in ['home', 'splash']) {
    test('create feature $name makes the screen it writes reachable from the '
        'router, or refuses the name', () async {
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(CreateFeatureCommand(logger: Logger(level: Level.quiet)));
      final code = await runner.run([
        'feature',
        '--all',
        '--path',
        libPath,
        name,
      ]);

      final screen = '${name[0].toUpperCase()}${name.substring(1)}View';
      if (code != 0) {
        expect(
          Directory(p.join(libPath, 'features', name)).existsSync(),
          isFalse,
          reason: 'a refused name must leave nothing behind',
        );
        return;
      }
      final router = File(
        RouterUtils.routerFileFor(libPath),
      ).readAsStringSync();
      expect(
        router.contains('const $screen()'),
        isTrue,
        reason:
            'create feature $name exited 0, but no route builds $screen: the '
            'screen it wrote cannot be reached',
      );
    });
  }
}
