@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_table_command.dart';
import 'package:moarch/src/templates/core/cache_templates.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A freezed model for the feature [file] whose class is `${cls}Model`.
String _model(String cls, String file) =>
    '''
import 'package:freezed_annotation/freezed_annotation.dart';

part '$file.freezed.dart';
part '$file.g.dart';

@freezed
abstract class ${cls}Model with _\$${cls}Model {
  const factory ${cls}Model({
    required int id,
    required String title,
  }) = _${cls}Model;

  factory ${cls}Model.fromJson(Map<String, dynamic> json) =>
      _\$${cls}ModelFromJson(json);
}
''';

/// Two features whose class names end the same way: `ItemLocalDataSource`
/// is the tail of `OrderItemLocalDataSource`. `create table` moves one
/// feature's registration from `getIt<LocalCache>()` to
/// `getIt<AppDatabase>()`, and each datasource's constructor takes exactly
/// one of the two, so touching the other feature's registration, or leaving
/// this feature's behind, stops the project compiling.
void main() {
  late Directory tempDir;
  late String root;
  late String libPath;
  late CommandRunner<int> runner;

  String file(String relative) => p.joinAll([root, ...relative.split('/')]);
  void write(String relative, String content) {
    File(file(relative))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  String dataModule() =>
      File(file('lib/config/di/data_module.dart')).readAsStringSync();

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('moarch_table_suffix');
    root = tempDir.path;
    libPath = p.join(root, 'lib');
    write(
      'pubspec.yaml',
      'name: demo\ndependencies:\n  dio: ^5.0.0\n  drift: ^2.35.3\n',
    );
    write('lib/core/database/app_database.dart', CacheTemplates.appDatabase());
    write('lib/core/database/local_cache.dart', CacheTemplates.localCache());
    for (final (name, cls) in [('item', 'Item'), ('order_item', 'OrderItem')]) {
      write(
        'lib/features/$name/data/models/${name}_model.dart',
        _model(cls, '${name}_model'),
      );
      write(
        'lib/features/$name/data/datasources/${name}_local_datasource.dart',
        CacheTemplates.localDatasource(name, cls),
      );
      write(
        'lib/features/$name/data/datasources/${name}_remote_datasource.dart',
        'class ${cls}RemoteDataSource {}\n',
      );
    }
    write('lib/config/di/data_module.dart', '''
import '../../core/database/local_cache.dart';
import '../../features/item/data/datasources/item_local_datasource.dart';
import '../../features/order_item/data/datasources/order_item_local_datasource.dart';
import 'injector.dart';

void registerData() {
  getIt.registerLazySingleton<ItemLocalDataSource>(
    () => ItemLocalDataSource(getIt<LocalCache>()),
  );
  getIt.registerLazySingleton<OrderItemLocalDataSource>(
    () => OrderItemLocalDataSource(getIt<LocalCache>()),
  );
  // moarch:registrations
}
''');
    final manifest = ProjectManifest.loadOrCreate(root)
      ..record(
        root,
        file('lib/core/database/local_cache.dart'),
        CacheTemplates.localCache(),
      );
    await manifest.save(root);
    runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateTableCommand(logger: Logger(level: Level.quiet)));
  });

  tearDown(() async => tempDir.delete(recursive: true));

  Future<int?> createTable(String feature) =>
      runner.run(['table', '--path', libPath, feature]);

  test('create table item leaves order_item, still on the JSON cache, '
      'registered with LocalCache', () async {
    expect(await createTable('item'), 0);

    final module = dataModule();
    expect(module, contains(' ItemLocalDataSource(getIt<AppDatabase>())'));
    // OrderItemLocalDataSource still takes a LocalCache: handing it the
    // database does not compile.
    expect(module, contains('OrderItemLocalDataSource(getIt<LocalCache>())'));
    expect(module, contains('core/database/local_cache.dart'));
  });

  test('create table moves a registration the formatter wrapped', () async {
    write('lib/config/di/data_module.dart', '''
import '../../core/database/local_cache.dart';
import 'injector.dart';

void registerData() {
  getIt.registerLazySingleton<ItemLocalDataSource>(
    () => ItemLocalDataSource(
      getIt<LocalCache>(),
    ),
  );
  // moarch:registrations
}
''');

    expect(await createTable('item'), 0);

    expect(dataModule(), contains('getIt<AppDatabase>()'));
    expect(dataModule(), isNot(contains('LocalCache')));
  });

  test('create table item moves its own registration after order_item '
      'already moved to AppDatabase', () async {
    expect(await createTable('order_item'), 0);
    expect(await createTable('item'), 0);

    // ItemLocalDataSource now takes the AppDatabase: still handing it the
    // LocalCache does not compile, and nothing told the developer.
    final module = dataModule();
    expect(module, contains(' ItemLocalDataSource(getIt<AppDatabase>())'));
    expect(
      module,
      isNot(contains(' ItemLocalDataSource(getIt<LocalCache>())')),
    );
  });
}
