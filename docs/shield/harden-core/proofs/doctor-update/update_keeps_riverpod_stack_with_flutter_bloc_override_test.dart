@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/commands/update_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('ultron_stack_override');
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  test('update refreshes a Riverpod project as Riverpod after flutter_bloc '
      'lands in its dependency_overrides', () async {
    final root = tempDir.path;
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: Logger(level: Level.quiet)))
      ..addCommand(UpdateCommand(logger: Logger(level: Level.quiet)));
    expect(
      await runner.run([
        'init',
        '--path',
        root,
        '--all',
        '--state',
        'riverpod',
      ]),
      0,
    );

    String read(String relative) =>
        File(p.joinAll([root, ...p.posix.split(relative)])).readAsStringSync();
    const injector = 'lib/config/di/injector.dart';
    const authNotifier =
        'lib/features/auth/presentation/notifiers/auth_notifier.dart';
    final injectorBefore = read(injector);
    final notifierBefore = read(authNotifier);

    // A transitive package needs a newer flutter_bloc; the app itself is
    // still Riverpod and has no bloc of its own.
    final pubspec = File(p.join(root, 'pubspec.yaml'));
    pubspec.writeAsStringSync(
      '${pubspec.readAsStringSync()}'
      'dependency_overrides:\n'
      '  flutter_bloc: ^9.1.0\n',
    );

    expect(await runner.run(['update', '--path', root, '--yes']), 0);

    expect(
      read(injector),
      injectorBefore,
      reason:
          'the bloc injector imports presentation_module.dart and calls '
          'registerBlocs(), neither of which a Riverpod project has',
    );
    expect(
      read(authNotifier),
      notifierBefore,
      reason: "a Bloc in the notifier's file imports auth_event.dart",
    );
  });
}
