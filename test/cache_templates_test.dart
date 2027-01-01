import 'support/screens.dart';
import 'package:moarch/src/templates/auth/firebase_auth_templates.dart';
import 'package:moarch/src/templates/auth/rest_auth_templates.dart';
import 'dart:io';

import 'package:moarch/src/templates/config/injector_templates.dart';
import 'package:moarch/src/templates/core/cache_templates.dart';
import 'package:moarch/src/templates/misc/agents_templates.dart';
import 'package:moarch/src/templates/misc/project_docs_templates.dart';
import 'package:moarch/src/templates/misc/readme_templates.dart';
import 'package:moarch/src/templates/misc/skills_templates.dart';
import 'package:moarch/src/templates/stack_templates.dart';
import 'package:moarch/src/utils/injector_utils.dart';
import 'package:moarch/src/utils/package_versions.dart';
import 'package:moarch/src/utils/scaffold_catalog.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('the database', () {
    final source = CacheTemplates.appDatabase();

    test('is one drift table of JSON records, keyed by feature', () {
      expect(source, contains("part 'app_database.g.dart';"));
      expect(source, contains("@DataClassName('CacheEntry')"));
      expect(source, contains('class CacheEntries extends Table'));
      expect(source, contains('@DriftDatabase(tables: [CacheEntries])'));
      expect(
        source,
        contains('Set<Column> get primaryKey => {collection, id};'),
      );
    });

    test('opens through drift_flutter, and takes an executor for tests', () {
      expect(
        source,
        contains("import 'package:drift_flutter/drift_flutter.dart';"),
      );
      expect(source, contains('AppDatabase([QueryExecutor? executor])'));
      expect(source, contains("driftDatabase(name: 'app_cache')"));
    });

    test('rebuilds every table on a schema upgrade', () {
      expect(source, contains('int get schemaVersion => 1;'));
      expect(
        source,
        contains(
          '      for (final table in allTables) {\n'
          '        await migrator.deleteTable(table.actualTableName);\n'
          '        await migrator.createTable(table);\n'
          '      }',
        ),
      );
    });

    test('keeping records, an upgrade creates new tables and drops none', () {
      final source = CacheTemplates.appDatabase(keepRecords: true);

      expect(source, isNot(contains('deleteTable')));
      expect(
        source,
        contains(
          '      for (final table in allTables) {\n'
          '        if (await _tableExists(table.actualTableName)) continue;\n'
          '        await migrator.createTable(table);\n'
          '      }',
        ),
      );
      expect(source, contains('Future<bool> _tableExists(String name)'));
      expect(source, contains("FROM sqlite_master WHERE type = 'table'"));
      expect(source, contains('drift_dev make-migrations'));
    });

    test('keeping records with sync still adds the queue columns', () {
      final source = CacheTemplates.appDatabase(
        withSync: true,
        keepRecords: true,
      );

      expect(source, isNot(contains('deleteTable')));
      expect(source, isNot(contains('if (table == pendingWrites) continue;')));
      expect(
        source,
        contains('beforeOpen: (details) => _addMissingQueueColumns()'),
      );
    });

    test('registers the feature tables it is handed, at their version', () {
      final source = CacheTemplates.appDatabase(
        featureTables: [
          (
            className: 'TodoRows',
            importPath: '../../features/todo/data/tables/todo_table.dart',
          ),
        ],
        schemaVersion: 4,
      );
      expect(
        source,
        contains(
          "import '../../features/todo/data/tables/todo_table.dart';\n"
          '\n'
          "part 'app_database.g.dart';",
        ),
      );
      expect(
        source,
        contains('@DriftDatabase(tables: [CacheEntries, TodoRows])'),
      );
      expect(source, contains('int get schemaVersion => 4;'));
    });
  });

  group('LocalCache', () {
    final source = CacheTemplates.localCache();

    test('reads, watches and replaces a collection', () {
      for (final method in [
        'Future<List<T>> readAll<T>(',
        'Stream<List<T>> watchAll<T>(',
        'Future<void> replaceAll<T>(',
        'Future<void> clear(String collection)',
        'Future<void> clearAll()',
      ]) {
        expect(source, contains(method));
      }
    });

    test('replaces in one transaction and reads back in saved order', () {
      expect(source, contains('_db.transaction('));
      expect(source, contains('OrderingTerm.asc(entry.position)'));
      expect(source, contains('mode: InsertMode.insertOrReplace'));
    });
  });

  group('a cached feature', () {
    test('the local datasource keeps its records under the feature name', () {
      final source = CacheTemplates.localDatasource('order', 'Order');

      expect(
        source,
        contains("import '../../../../core/database/local_cache.dart';"),
      );
      expect(source, contains('const OrderLocalDataSource(this._cache);'));
      expect(source, contains("static const String collection = 'order';"));
      expect(source, contains('Future<void> saveAll(List<OrderModel> items)'));
      expect(
        source,
        contains('_cache.watchAll(collection, OrderModel.fromJson)'),
      );
    });

    test('the repository saves the API list and falls back offline', () {
      final source = CacheTemplates.repository('order', 'Order');

      expect(
        source,
        contains('const OrderRepository(this._remote, this._local);'),
      );
      expect(source, contains('await _local.saveAll(items);'));
      expect(source, contains('} on NetworkException {'));
      expect(source, contains('if (cached.isEmpty) rethrow;'));
      expect(
        source,
        contains('Stream<List<OrderModel>> watchAll() => _local.watchAll();'),
      );
      expect(
        source,
        contains("import '../../../../core/errors/app_exception.dart';"),
      );
    });

    test('a local-only repository reads and writes the cache alone', () {
      final source = CacheTemplates.localRepository('note', 'Note');

      expect(source, contains('const NoteRepository(this._local);'));
      expect(source, isNot(contains('_remote')));
      expect(source, isNot(contains('NetworkException')));
      expect(source, isNot(contains('remote_datasource')));
      expect(
        source,
        contains('Future<List<NoteModel>> fetchAll() => _local.readAll();'),
      );
      expect(
        source,
        contains('Stream<List<NoteModel>> watchAll() => _local.watchAll();'),
      );
      expect(source, contains('Future<NoteModel> create(NoteModel item)'));
      expect(source, contains('await _local.save(created);'));
      expect(
        source,
        contains('Future<void> update(NoteModel item) => _local.save(item);'),
      );
      expect(
        source,
        contains('Future<void> delete(int id) => _local.remove(id);'),
      );
    });

    test('localOnly picks the local repository on both stacks', () {
      for (final stack in StateManagement.values) {
        final source = StackTemplates(stack).featureRepository(
          'note',
          'Note',
          'note',
          hasRemote: false,
          hasLocal: true,
          localOnly: true,
        );
        expect(source, CacheTemplates.localRepository('note', 'Note'));
      }
    });

    test('the local-only notifier follows the cache and says why', () {
      const templates = StackTemplates(StateManagement.riverpod);
      final local = templates.featureHolder(
        listScreen('note'),
        offlineFirst: true,
        localOnly: true,
      );
      final cached = templates.featureHolder(
        listScreen('note'),
        offlineFirst: true,
      );

      expect(local, contains('_repo.watchAll().listen'));
      expect(local, contains('// What is stored on the device.'));
      expect(local, isNot(contains("The API's list")));
      expect(cached, contains("// The API's list, saved to the cache."));
    });

    test('is the same data layer in both stacks', () {
      const riverpod = StackTemplates(StateManagement.riverpod);
      const bloc = StackTemplates(StateManagement.bloc);

      expect(
        riverpod.featureLocalDatasource(
          'order',
          'Order',
          'order',
          withCache: true,
        ),
        bloc.featureLocalDatasource('order', 'Order', 'order', withCache: true),
      );
      expect(
        riverpod.featureRepository(
          'order',
          'Order',
          'order',
          hasRemote: true,
          hasLocal: true,
          offlineFirst: true,
        ),
        bloc.featureRepository(
          'order',
          'Order',
          'order',
          hasRemote: true,
          hasLocal: true,
          offlineFirst: true,
        ),
      );
    });

    test('without the cache the local datasource stays a stub', () {
      for (final stateManagement in StateManagement.values) {
        final source = StackTemplates(
          stateManagement,
        ).featureLocalDatasource('order', 'Order', 'order');

        expect(
          source,
          isNot(contains('LocalCache')),
          reason: '$stateManagement',
        );
        expect(source, contains('TODO'), reason: '$stateManagement');
      }
    });

    test('the Riverpod notifier loads, then follows the cache', () {
      final source = const StackTemplates(
        StateManagement.riverpod,
      ).featureHolder(listScreen('order'), offlineFirst: true);

      expect(source, contains('_repo.watchAll().listen('));
      expect(source, contains('ref.onDispose(subscription.cancel);'));
      expect(
        source,
        contains('return OrderListState(items: await _repo.fetchAll());'),
      );
      expect(source, contains('Future<void> refresh() => runAction('));
      // Not the Firestore variant's first-snapshot plumbing.
      expect(source, isNot(contains('Completer')));
    });

    test('the bloc loads through fetchAll as it always does', () {
      const stack = StackTemplates(StateManagement.bloc);

      expect(
        stack.featureHolder(listScreen('order'), offlineFirst: true),
        stack.featureHolder(listScreen('order')),
      );
    });

    test('the Riverpod view prints an int id through interpolation', () {
      const stack = StackTemplates(StateManagement.riverpod);

      expect(
        stack.featureView(
          listScreen('order'),
          hasHolder: true,
          useFirestore: true,
          offlineFirst: true,
        ),
        contains(r"title: Text('${item.id}'))"),
      );
      // A Firestore id is already a String.
      expect(
        stack.featureView(
          listScreen('order'),
          hasHolder: true,
          useFirestore: true,
        ),
        contains('title: Text(item.id))'),
      );
    });
  });

  group('the locator', () {
    test('the external module holds the database only with the cache', () {
      final withCache = InjectorTemplates.externalModule(
        withDio: true,
        withLocalCache: true,
      );
      final without = InjectorTemplates.externalModule(withDio: true);

      expect(withCache, contains('registerLazySingleton<AppDatabase>('));
      expect(withCache, contains('dispose: (db) => db.close()'));
      expect(
        withCache,
        contains("import '../../core/database/app_database.dart';"),
      );
      expect(without, isNot(contains('AppDatabase')));
    });

    test('the core module holds LocalCache only with the cache', () {
      final withCache = InjectorTemplates.coreModule(withLocalCache: true);
      final without = InjectorTemplates.coreModule();

      expect(withCache, contains('() => LocalCache(getIt<AppDatabase>())'));
      expect(
        withCache,
        contains("import '../../core/database/local_cache.dart';"),
      );
      expect(without, isNot(contains('LocalCache')));
    });

    test('a cached local datasource is built over LocalCache', () {
      InjectorRegistrations register({required bool withLocalCache}) =>
          InjectorUtils.registrationsFor(
            featureName: 'order',
            className: 'Order',
            hasRemote: true,
            hasLocal: true,
            hasRepository: true,
            hasBloc: false,
            useFirestore: false,
            withLocalCache: withLocalCache,
          );

      final cached = register(withLocalCache: true);
      expect(
        cached.data,
        contains('() => OrderLocalDataSource(getIt<LocalCache>())'),
      );
      expect(
        cached.dataImports,
        contains("import '../../core/database/local_cache.dart';"),
      );

      final stub = register(withLocalCache: false);
      expect(stub.data, contains('OrderLocalDataSource.new'));
      expect(stub.dataImports.join(), isNot(contains('local_cache')));
    });
  });

  group('signing out empties the cache', () {
    test('REST auth clears it on logout, delete and sign-in ', () {
      final source = RestAuthTemplates.repository(withLocalCache: true);

      expect(
        source,
        contains("import '../../../../core/database/local_cache.dart';"),
      );
      expect(
        source,
        contains('AuthRepository(this._remote, this._tokens, this._cache);'),
      );
      // Each clear is its own statement, on its own line.
      expect(
        source,
        contains(
          '      await _tokens.clearSession();\n'
          '      await _cache.clearAll();\n'
          '      _sessionChanges.add(null);\n'
          '    }',
        ),
      );
      expect(
        source,
        contains(
          '    await _tokens.clearSession();\n'
          '    await _cache.clearAll();\n'
          '    _sessionChanges.add(null);\n'
          '  }',
        ),
      );
      expect(
        source,
        contains(
          'Future<UserModel> _saveSession(AuthTokensModel tokens) async {\n'
          '    await _cache.clearAll();\n'
          '    await _tokens.saveSession(',
        ),
      );
      expect(RestAuthTemplates.repository(), isNot(contains('LocalCache')));
    });

    test('Firebase auth clears it on logout and delete ', () {
      final source = FirebaseAuthTemplates.repository(withLocalCache: true);

      expect(
        source,
        contains('const AuthRepository(this._remote, this._cache);'),
      );
      expect(
        source,
        contains(
          '  Future<void> logout() async {\n'
          '    await _remote.logout();\n'
          '    await _cache.clearAll();\n'
          '  }',
        ),
      );
      expect(
        source,
        contains('    await _remote.delete();\n    await _cache.clearAll();\n'),
      );
      expect(
        FirebaseAuthTemplates.repository(),
        contains('Future<void> logout() => _remote.logout();'),
      );
      expect(
        FirebaseAuthTemplates.repository(
          withLocalCache: true,
          withPushNotifications: true,
        ),
        contains(
          '  Future<void> logout() async {\n'
          '    await _forgetDevice();\n'
          '    await _remote.logout();\n'
          '    await _cache.clearAll();\n'
          '  }',
        ),
      );
    });

    test('the data module hands the auth repository LocalCache', () {
      final rest = InjectorTemplates.dataModule(
        withDio: true,
        withAuthFeature: true,
        withLocalCache: true,
      );
      expect(
        rest,
        contains(
          '        getIt<TokenStorage>(),\n        getIt<LocalCache>(),\n',
        ),
      );
      expect(rest, contains("import '../../core/database/local_cache.dart';"));

      final firebase = InjectorTemplates.dataModule(
        withAuthFeature: true,
        withFirebaseAuthFeature: true,
        withLocalCache: true,
      );
      expect(
        firebase,
        contains(
          'AuthRepository(getIt<AuthRemoteDataSource>(), getIt<LocalCache>())',
        ),
      );

      expect(
        InjectorTemplates.dataModule(withDio: true, withAuthFeature: true),
        isNot(contains('LocalCache')),
      );
    });
  });

  group('detection and the catalog', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('moarch_cache_test');
    });

    tearDown(() async => tempDir.delete(recursive: true));

    test('hasLocalCache reads local_cache.dart off disk', () async {
      expect(ScaffoldContext.detect(tempDir.path).hasLocalCache, isFalse);

      final file = File(
        p.join(tempDir.path, 'lib', 'core', 'database', 'local_cache.dart'),
      );
      await file.create(recursive: true);

      expect(ScaffoldContext.detect(tempDir.path).hasLocalCache, isTrue);
    });

    group('keepsLocalRecords', () {
      Future<void> write(String path, [String content = '']) async {
        final file = File(p.join(tempDir.path, path));
        await file.create(recursive: true);
        await file.writeAsString(content);
      }

      bool keeps() => ScaffoldContext.detect(tempDir.path).keepsLocalRecords;

      test('is false without the cache', () async {
        await write('pubspec.yaml', 'name: app\n');
        expect(keeps(), isFalse);
      });

      test('is true for an offline app: the cache and no backend', () async {
        await write('pubspec.yaml', 'name: app\ndependencies:\n  drift: any\n');
        await write('lib/core/database/local_cache.dart');
        expect(keeps(), isTrue);
      });

      test('with an API, once a feature has no remote datasource', () async {
        await write('pubspec.yaml', 'name: app\ndependencies:\n  dio: any\n');
        await write('lib/core/database/local_cache.dart');
        const ds = 'data/datasources';
        await write('lib/features/order/$ds/order_remote_datasource.dart');
        await write('lib/features/order/$ds/order_local_datasource.dart');
        expect(keeps(), isFalse);

        await write('lib/features/note/$ds/note_local_datasource.dart');
        expect(keeps(), isTrue);
      });

      test('the catalog renders app-database from it', () async {
        await write('pubspec.yaml', 'name: app\n');
        await write('lib/core/database/local_cache.dart');
        final spec = ScaffoldCatalog.all.firstWhere(
          (s) => s.name == 'app-database',
        );
        final source = spec.template(ScaffoldContext.detect(tempDir.path));
        expect(source, contains('_tableExists'));
        expect(source, isNot(contains('deleteTable')));
      });
    });

    test('both files are catalog entries, so update can refresh them', () {
      final byName = {for (final s in ScaffoldCatalog.all) s.name: s};

      expect(
        byName['app-database']?.path,
        'lib/core/database/app_database.dart',
      );
      expect(byName['local-cache']?.path, 'lib/core/database/local_cache.dart');
    });

    test('the drift packages carry constraints', () {
      for (final package in ['drift', 'drift_flutter', 'drift_dev']) {
        expect(PackageVersions.packages, contains(package));
      }
    });
  });

  group('what describes the project', () {
    test('the README lists drift only with the cache', () {
      String readme({required bool withLocalCache}) =>
          ReadmeTemplates.projectReadme(
            DocsOptions(
              projectName: 'demo',
              stateManagement: StateManagement.riverpod,
              withDio: true,
              withLocalCache: withLocalCache,
            ),
          );

      expect(readme(withLocalCache: true), contains('pub.dev/packages/drift'));
      expect(
        readme(withLocalCache: false),
        isNot(contains('pub.dev/packages/drift')),
      );
    });

    test('AGENTS.md has the offline-first rules only with the cache', () {
      for (final stateManagement in StateManagement.values) {
        String agents({required bool withLocalCache}) =>
            AgentsTemplates.agentsMd(
              projectName: 'demo',
              stateManagement: stateManagement,
              withDio: true,
              withLocalCache: withLocalCache,
            );

        final withCache = agents(withLocalCache: true);
        expect(withCache, contains('## Offline-first'));
        expect(withCache, contains('getIt<LocalCache>().clearAll()'));
        expect(
          withCache,
          stateManagement.isBloc
              ? isNot(contains('refresh()'))
              : contains('Refetch with its `refresh()`'),
        );
        expect(
          agents(withLocalCache: false),
          isNot(contains('## Offline-first')),
        );
      }
    });

    test('the skills describe the cached data layer only with the cache', () {
      for (final withLocalCache in [true, false]) {
        final options = SkillOptions(
          stateManagement: StateManagement.riverpod,
          withDio: true,
          withLocalCache: withLocalCache,
        );
        final all = [
          for (final skill in SkillsTemplates.all)
            SkillsTemplates.skill(skill, options),
        ].join('\n');

        expect(
          all.contains('saves the\n   API\'s list to `LocalCache`'),
          withLocalCache,
        );
        expect(
          all.contains('A read the screen should have offline'),
          withLocalCache,
        );
      }
    });
  });
}
