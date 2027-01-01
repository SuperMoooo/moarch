import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A logger that keeps what was reported as an error.
class _RecordingLogger extends Logger {
  _RecordingLogger() : super(level: Level.quiet);

  final List<String> errors = [];

  @override
  void err(String? message, {LogStyle? style}) => errors.add('$message');
}

/// Every file under [root], by relative path, with its content.
Map<String, String> _snapshot(String root) => {
  for (final file in Directory(
    root,
  ).listSync(recursive: true).whereType<File>())
    p.relative(file.path, from: root): base64.encode(file.readAsBytesSync()),
};

void main() {
  // `init --all` declares AppRoutes for its own screens: home (a placeholder),
  // splash, and the auth feature's login, register, forgot-password,
  // verify-email and account. A feature by one of those names would get no route of its
  // own while the router kept building init's screen, so it must be refused
  // before anything is written.
  for (final stack in ['riverpod', 'bloc']) {
    group('create feature on a fresh $stack project', () {
      late Directory tempDir;
      late String libPath;
      late _RecordingLogger logger;

      Future<int?> createFeature(String name) =>
          (CommandRunner<int>('moarch', 'test')
                ..addCommand(CreateFeatureCommand(logger: logger)))
              .run(['feature', '--all', '--path', libPath, name]);

      setUp(() async {
        tempDir = Directory.systemTemp.createTempSync('moarch_route_taken');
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
        libPath = p.join(tempDir.path, 'lib');
        logger = _RecordingLogger();
      });

      tearDown(() => tempDir.deleteSync(recursive: true));

      for (final name in [
        'home',
        'splash',
        'login',
        'register',
        'forgot_password',
        'verify_email',
        'account',
      ]) {
        test('refuses "$name", whose route init already owns, and changes '
            'no file', () async {
          final before = _snapshot(tempDir.path);

          expect(await createFeature(name), 1);

          expect(logger.errors.join('\n'), contains('already exists'));
          expect(
            _snapshot(tempDir.path),
            before,
            reason: 'a refused name must leave the project as it was',
          );
        });
      }

      test('still re-creates a feature whose route already builds its own '
          'screen', () async {
        expect(await createFeature('orders'), 0);
        Directory(
          p.join(libPath, 'features', 'orders'),
        ).deleteSync(recursive: true);

        expect(
          await createFeature('orders'),
          0,
          reason: logger.errors.join('\n'),
        );
        expect(
          Directory(p.join(libPath, 'features', 'orders')).existsSync(),
          isTrue,
        );
      });
    });
  }
}
