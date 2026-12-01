import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/api_command.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/templates/core/api_client_templates.dart';
import 'package:moarch/src/templates/misc/dev_templates.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/api_client_fixture.dart';

/// Keeps what the command says, so a test can read its report.
class _RecordingLogger extends Logger {
  _RecordingLogger() : super(level: Level.quiet);

  final lines = <String>[];

  @override
  void info(String? message, {LogStyle? style}) => lines.add(message ?? '');

  @override
  void err(String? message, {LogStyle? style}) => lines.add(message ?? '');

  @override
  void warn(String? message, {String tag = 'WARN', LogStyle? style}) =>
      lines.add(message ?? '');

  @override
  void success(String? message, {LogStyle? style}) => lines.add(message ?? '');

  String get output => lines.join('\n');
}

const _dataModule = '''
import 'injector.dart';

/// Datasources and repositories.
void registerData() {
  // moarch:registrations
}
''';

void main() {
  late Directory tempDir;
  late String root;
  late _RecordingLogger logger;
  late List<String> ran;
  String? fetchedUrl;

  String read(String relative) =>
      File(p.joinAll([root, ...relative.split('/')])).readAsStringSync();
  bool exists(String relative) =>
      File(p.joinAll([root, ...relative.split('/')])).existsSync();
  void write(String relative, String content) {
    final file = File(p.joinAll([root, ...relative.split('/')]));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  }

  /// Stands in for the real tools: records each command, and does what
  /// swagger_parser would.
  Future<int> fakeRunner(
    String executable,
    List<String> arguments, {
    required String workingDirectory,
  }) async {
    ran.add([executable, ...arguments].join(' '));
    if (arguments.contains('swagger_parser')) {
      writeGeneratedApiClient(workingDirectory);
    }
    return 0;
  }

  Future<int?> generate(List<String> arguments) {
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(
        ApiCommand(
          logger: logger,
          runner: fakeRunner,
          fetchSpec: (url) async {
            fetchedUrl = '$url';
            return File(fixtureSpecPath).readAsStringSync();
          },
        ),
      );
    return runner.run(['api', 'generate', '--path', root, ...arguments]);
  }

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('moarch_api_command');
    root = tempDir.path;
    logger = _RecordingLogger();
    ran = [];
    fetchedUrl = null;
    write('pubspec.yaml', '''
name: demo
dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^3.5.0
  dio: ^5.11.1
  freezed_annotation: ^3.1.0
  json_annotation: ^4.12.0
dev_dependencies:
  build_runner: ^2.15.2
  freezed: ^4.0.1
  json_serializable: ^6.15.2
''');
    write('.fvmrc', '{\n  "flutter": "3.50.0"\n}\n');
    write('lib/config/di/data_module.dart', _dataModule);
    // build.yaml as init wrote it, recorded so setup may refresh it.
    final buildYaml = DevTemplates.buildYaml();
    write('build.yaml', buildYaml);
    final manifest = ProjectManifest.loadOrCreate(root)
      ..record(root, p.join(root, 'build.yaml'), buildYaml);
    await manifest.save(root);
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  group('moarch api generate refuses', () {
    test('a project without Dio', () async {
      write(
        'pubspec.yaml',
        'name: demo\ndependencies:\n  flutter:\n    sdk: flutter\n',
      );
      expect(await generate(['--from', fixtureSpecPath]), 1);
      expect(logger.output, contains('no Dio client'));
      expect(exists(ApiClientTemplates.configPath), isFalse);
      expect(ran, isEmpty);
    });

    test('to guess where the spec is', () async {
      expect(await generate([]), 1);
      expect(logger.output, contains('No API spec in api/'));
      expect(ran, isEmpty);
    });

    test('a file that is not an API spec', () async {
      final notSpec = p.join(root, 'notes.json');
      File(notSpec).writeAsStringSync('{"name": "demo"}');
      expect(await generate(['--from', notSpec]), 1);
      expect(logger.output, contains('no `openapi` or `swagger` version'));
      expect(ran, isEmpty);
    });

    test('a Flutter pin older than swagger_parser needs', () async {
      write('.fvmrc', '{"flutter": "3.41.0"}');
      expect(await generate(['--from', fixtureSpecPath]), 1);
      expect(logger.output, contains('needs 3.47 or newer'));
      expect(ran, isEmpty);
    });
  });

  group('the first run', () {
    test('saves the spec and points the config at it', () async {
      expect(await generate(['--from', fixtureSpecPath]), 0);
      expect(
        read('api/openapi.json'),
        File(fixtureSpecPath).readAsStringSync(),
      );
      expect(
        read(ApiClientTemplates.configPath),
        contains('schema_path: api/openapi.json'),
      );
    });

    test('fetches a spec from a URL', () async {
      const url = 'http://localhost:8000/openapi.json';
      expect(await generate(['--from', url]), 0);
      expect(fetchedUrl, url);
      expect(exists('api/openapi.json'), isTrue);
    });

    test('adds swagger_parser and registers Api over the Dio client', () async {
      expect(await generate(['--from', fixtureSpecPath]), 0);
      expect(read('pubspec.yaml'), contains('swagger_parser: ^2.4.0'));
      final dataModule = read('lib/config/di/data_module.dart');
      expect(
        dataModule,
        contains('getIt.registerLazySingleton<Api>(() => Api(getIt<Dio>()));'),
      );
      expect(dataModule, contains(ApiClientTemplates.diImport));
    });

    test(
      'runs pub get, swagger_parser and build_runner, through fvm',
      () async {
        expect(await generate(['--from', fixtureSpecPath]), 0);
        expect(ran, [
          'fvm flutter pub get',
          'fvm dart run swagger_parser',
          'fvm dart run build_runner build',
        ]);
      },
    );

    test('runs the tools from PATH in a project without .fvmrc', () async {
      File(p.join(root, '.fvmrc')).deleteSync();
      expect(await generate(['--from', fixtureSpecPath]), 0);
      expect(ran.last, 'dart run build_runner build');
    });

    test('moves an untouched build.yaml onto the api target', () async {
      expect(await generate(['--from', fixtureSpecPath]), 0);
      expect(read('build.yaml'), DevTemplates.buildYaml(withApiClient: true));
    });

    test(
      'leaves an edited build.yaml alone and says how to see the change',
      () async {
        write('build.yaml', '${DevTemplates.buildYaml()}# mine\n');
        expect(await generate(['--from', fixtureSpecPath]), 0);
        expect(read('build.yaml'), endsWith('# mine\n'));
        expect(logger.output, contains('moarch update build-yaml --diff'));
      },
    );

    test('stops at the first tool that fails, with its exit code', () async {
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(
          ApiCommand(
            logger: logger,
            runner: (executable, arguments, {required workingDirectory}) async {
              ran.add([executable, ...arguments].join(' '));
              return arguments.contains('swagger_parser') ? 3 : 0;
            },
          ),
        );
      final code = await runner.run([
        'api',
        'generate',
        '--path',
        root,
        '--from',
        fixtureSpecPath,
      ]);
      expect(code, 3);
      expect(ran.last, 'fvm dart run swagger_parser');
    });
  });

  test('a second run changes neither the pubspec nor the locator', () async {
    expect(await generate(['--from', fixtureSpecPath]), 0);
    final pubspec = read('pubspec.yaml');
    final dataModule = read('lib/config/di/data_module.dart');
    ran.clear();

    expect(await generate([]), 0);
    expect(read('pubspec.yaml'), pubspec);
    expect(read('lib/config/di/data_module.dart'), dataModule);
    expect(ran, [
      'fvm dart run swagger_parser',
      'fvm dart run build_runner build',
    ]);
  });

  group('create feature on the API client', () {
    Future<int?> createFeature(List<String> arguments) {
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(CreateFeatureCommand(logger: logger));
      return runner.run([
        'feature',
        '--path',
        p.join(root, 'lib'),
        '--all',
        ...arguments,
      ]);
    }

    setUp(() => generate(['--from', fixtureSpecPath]));

    test(
      'writes the tag endpoints into the datasource, and no model',
      () async {
        expect(await createFeature(['orders']), 0);
        final datasource = read(
          'lib/features/orders/data/datasources/orders_remote_datasource.dart',
        );
        expect(datasource, contains('final OrdersClient _client;'));
        expect(datasource, contains('_client.createOrder(body: body)'));
        expect(
          exists('lib/features/orders/data/models/orders_model.dart'),
          isFalse,
        );
        expect(
          read('lib/features/orders/data/repositories/orders_repository.dart'),
          contains('Future<List<Order>> fetchAll()'),
        );
        expect(
          read('lib/config/di/data_module.dart'),
          contains('OrdersRemoteDataSource(getIt<Api>().orders)'),
        );
      },
    );

    test('takes the tag from --tag when the names differ', () async {
      expect(await createFeature(['--tag', 'users', 'profile']), 0);
      expect(
        read(
          'lib/features/profile/data/datasources/profile_remote_datasource.dart',
        ),
        contains('final UsersClient _client;'),
      );
    });

    test('falls back to Dio and lists the tags when none matches', () async {
      expect(await createFeature(['payments']), 0);
      final datasource = read(
        'lib/features/payments/data/datasources/payments_remote_datasource.dart',
      );
      expect(datasource, contains('final Dio _dio;'));
      expect(logger.output, contains('Tags: orders, users'));
    });

    test(
      'generate then reports the endpoints a datasource does not call',
      () async {
        expect(await createFeature(['orders']), 0);
        const path =
            'lib/features/orders/data/datasources/orders_remote_datasource.dart';
        // The developer dropped getOrder; the spec still has it.
        write(
          path,
          read(
            path,
          ).replaceAll(RegExp(r'  /// GET — `getOrder`[\s\S]*?\n  }\n'), ''),
        );
        logger.lines.clear();
        expect(await generate([]), 0);
        expect(
          logger.output,
          contains('Endpoints the features do not call yet'),
        );
        expect(logger.output, contains('getOrder'));
        expect(logger.output, isNot(contains('listOrders')));
      },
    );
  });
}
