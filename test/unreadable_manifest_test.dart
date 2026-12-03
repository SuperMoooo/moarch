import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/commands/create/create_tests_command.dart';
import 'package:moarch/src/commands/create/create_widget_command.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A logger that keeps what was reported as a warning.
class _RecordingLogger extends Logger {
  _RecordingLogger() : super(level: Level.quiet);

  final List<String> warnings = [];

  @override
  void warn(String? message, {LogStyle? style, String tag = 'WARN'}) =>
      warnings.add('$message');
}

/// A manifest a merge left conflict markers in.
const _conflicted =
    '<<<<<<< HEAD\nversion: 1\n=======\nversion: 2\n>>>>>>> other\n';

void main() {
  late Directory tempDir;
  late String root;
  late _RecordingLogger logger;

  String at(String relative) => p.joinAll([root, ...p.posix.split(relative)]);
  File manifestFile() => File(at(ProjectManifest.fileName));

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('moarch_unreadable');
    root = tempDir.path;
    logger = _RecordingLogger();
    File(at('pubspec.yaml'))
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'name: demo\ndependencies:\n  flutter:\n    sdk: flutter\n'
        '  flutter_riverpod: ^3.0.0\n  dio: ^5.0.0\n',
      );
    Directory(at('lib')).createSync();
    manifestFile().writeAsStringSync(_conflicted);
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  test('create widget leaves an unreadable manifest as it is and says the '
      'new files went unrecorded', () async {
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateWidgetCommand(logger: logger));

    expect(await runner.run(['widget', '--path', at('lib'), 'toast']), 0);

    expect(manifestFile().readAsStringSync(), _conflicted);
    expect(logger.warnings.join('\n'), contains('cannot be read'));
  });

  test('create tests keeps a generated test edited below its marker, and says '
      'why, when the manifest cannot be read', () async {
    File(
        at(
          'lib/features/orders/data/datasources/orders_remote_datasource.dart',
        ),
      )
      ..createSync(recursive: true)
      ..writeAsStringSync('''
import 'package:dio/dio.dart';

class OrdersRemoteDataSource {
  const OrdersRemoteDataSource(this._dio);
  final Dio _dio;
  Future<void> fetchOne() async => _dio.get<dynamic>('/orders');
}
''');
    Future<int?> createTests() =>
        (CommandRunner<int>('moarch', 'test')
              ..addCommand(CreateTestsCommand(logger: logger)))
            .run(['tests', '--no-unit', '--path', at('lib'), 'orders']);
    expect(await createTests(), 0);
    final generated = File(
      at('test/integration/features/orders/orders_integration_test.dart'),
    );
    // The developer keeps the marker line and edits the test under it. With
    // no record to compare against, the marker alone would let it be
    // replaced.
    final edited = '${generated.readAsStringSync()}\n// team: retry header\n';
    generated.writeAsStringSync(edited);
    logger.warnings.clear();

    expect(await createTests(), 0);

    expect(generated.readAsStringSync(), edited);
    expect(logger.warnings.join('\n'), contains('cannot be read'));
  });

  test('create feature leaves an unreadable manifest as it is and says the '
      'new files went unrecorded', () async {
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateFeatureCommand(logger: logger));

    expect(
      await runner.run(['feature', '--all', '--path', at('lib'), 'orders']),
      0,
    );

    expect(manifestFile().readAsStringSync(), _conflicted);
    expect(logger.warnings.join('\n'), contains('cannot be read'));
  });
}
