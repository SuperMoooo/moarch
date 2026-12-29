import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/api_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/api_client_fixture.dart';
import 'support/unreadable_files.dart';

const _spec =
    '{"openapi": "3.0.0", "info": {"title": "Shop", "version": "1"}, '
    '"paths": {}}';

void main() {
  late Directory tempDir;
  late String root;
  late String specPath;
  late RecordingLogger logger;

  Future<int> generatesClient(
    String executable,
    List<String> arguments, {
    required String workingDirectory,
  }) async {
    if (arguments.contains('swagger_parser')) {
      writeGeneratedApiClient(workingDirectory);
    }
    return 0;
  }

  Future<int?> generate() {
    logger = RecordingLogger();
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(ApiCommand(logger: logger, runner: generatesClient));
    return runner.run(['api', 'generate', '--path', root, '--from', specPath]);
  }

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('moarch_api_unreadable');
    root = p.join(tempDir.path, 'shop');
    specPath = p.join(tempDir.path, 'openapi.json');
    File(specPath).writeAsStringSync(_spec);
    final init = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
    expect(
      await init.run(['init', '--path', root, '--all', '--state', 'riverpod']),
      0,
    );
    fileIn(
      root,
      'flavorizr.yaml',
    ).writeAsStringSync('flavors:\n  dev:\n    app:\n      name: "Shop"\n');
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  for (final MapEntry(key: encoding, value: encode)
      in unreadableEncodings.entries) {
    for (final relative in [
      'pubspec.yaml',
      'flavorizr.yaml',
      '.mcp.json',
      'analysis_options.yaml',
      'build.yaml',
      'AGENTS.md',
      '.claude/settings.json',
      'docs/NETWORKING.md',
      'lib/config/di/data_module.dart',
      'lib/config/theme/app_theme.dart',
    ]) {
      test('api generate writes nothing and names $relative when it is '
          '$encoding', () async {
        fileIn(root, relative).saveUnreadable(encode);
        final before = snapshotOf(root);

        expect(await generate(), 1);

        expect(snapshotOf(root), before);
        expect(
          logger.errors.join('\n'),
          contains('$relative is not UTF-8 text'),
        );
      });
    }
  }

  test('api generate writes nothing when only the API skill needs the '
      'unreadable file', () async {
    fileIn(root, 'AGENTS.md').deleteSync();
    fileIn(root, '.mcp.json').saveUnreadable(utf16Le);
    final before = snapshotOf(root);

    expect(await generate(), 1);

    expect(snapshotOf(root), before);
    expect(logger.errors.join('\n'), contains('.mcp.json'));
  });

  test('api generate is not stopped by a file only the API skill reads once '
      'the project has the skill', () async {
    expect(await generate(), 0);
    fileIn(root, 'AGENTS.md').deleteSync();
    fileIn(root, '.mcp.json').saveUnreadable(utf16Le);

    expect(await generate(), 0);
  });

  test('api generate finishes and names a datasource it cannot '
      'read', () async {
    const datasource =
        'lib/features/orders/data/datasources/orders_remote_datasource.dart';
    fileIn(root, datasource)
      ..createSync(recursive: true)
      ..writeAsStringSync('class OrdersRemoteDataSource {}\n')
      ..saveUnreadable(unreadableEncodings['Latin-1']!);

    expect(await generate(), 0);

    expect(logger.warnings.join('\n'), contains(datasource));
  });

  test('api generate names both files when two are unreadable', () async {
    fileIn(root, 'flavorizr.yaml').saveUnreadable(utf16Le);
    fileIn(root, 'AGENTS.md').saveUnreadable(utf16Le);

    expect(await generate(), 1);

    expect(
      logger.errors.join('\n'),
      allOf(contains('flavorizr.yaml'), contains('AGENTS.md')),
    );
  });
}
