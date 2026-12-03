import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/utils/api_constants_utils.dart';
import 'package:moarch/src/utils/router_utils.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// `create feature` declares `ApiConstants.<name>` and `AppRoutes.<name>`.
/// A name either class already uses for something else must be refused
/// before anything is written: reusing it calls or routes somewhere the
/// feature does not mean, and a second declaration does not compile.
void main() {
  late Directory tempDir;
  late String libPath;

  Future<int?> createFeature(String name) {
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateFeatureCommand(logger: Logger(level: Level.quiet)));
    return runner.run(['feature', '--all', '--path', libPath, name]);
  }

  String read(String path) => File(path).readAsStringSync();

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('moarch_member_taken');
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

  // init declares these endpoints with paths of their own: `authAccount` is
  // '/auth/me', `configMaintenance` is '/config/maintenance'.
  for (final name in ['auth_account', 'auth_login', 'config_maintenance']) {
    test('create feature $name is refused, because ApiConstants already '
        'declares it for another path', () async {
      final constants = read(ApiConstantsUtils.fileFor(libPath));

      expect(await createFeature(name), 1);

      expect(
        Directory(p.join(libPath, 'features', name)).existsSync(),
        isFalse,
      );
      expect(read(ApiConstantsUtils.fileFor(libPath)), constants);
    });
  }

  test('a deleted feature can be created again while its endpoint still '
      'holds the path it was given', () async {
    expect(await createFeature('orders'), 0);
    Directory(
      p.join(libPath, 'features', 'orders'),
    ).deleteSync(recursive: true);

    expect(await createFeature('orders'), 0);
  });

  // `hashCode`, `toString` and `runtimeType` are instance members every
  // class inherits, and `featureDetailOf` is a static method of the
  // template's AppRoutes: a `static const` of the same name beside either
  // does not compile.
  for (final name in [
    'hash_code',
    'to_string',
    'runtime_type',
    'feature_detail_of',
  ]) {
    test('create feature $name is refused, because its constant would clash '
        'with a member AppRoutes or ApiConstants already has', () async {
      final routes = read(RouterUtils.routesFileFor(libPath));
      final constants = read(ApiConstantsUtils.fileFor(libPath));

      expect(await createFeature(name), 1);

      expect(
        Directory(p.join(libPath, 'features', name)).existsSync(),
        isFalse,
      );
      expect(read(RouterUtils.routesFileFor(libPath)), routes);
      expect(read(ApiConstantsUtils.fileFor(libPath)), constants);
    });
  }
}
