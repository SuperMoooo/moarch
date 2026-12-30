import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:path/path.dart' as p;

import '../../templates/core/cache_templates.dart';
import '../../utils/dart_source.dart';
import '../../utils/drift_table_builder.dart';
import '../../utils/file_utils.dart';
import '../../utils/project_file.dart';
import '../../utils/project_manifest.dart';
import '../../utils/scaffold_catalog.dart';

/// Every edit that gives a feature its own table, worked out before the first
/// one is written.
///
/// A file moarch wrote and nobody edited is rewritten; for any other, the edit
/// becomes one of the [stepsLeft].
class FeatureTablePlan {
  /// Plans the table of the feature called [name], from the [columns] its
  /// model's fields map to.
  ///
  /// Throws an [UnreadableFileException] on a file it cannot read.
  FeatureTablePlan({
    required this.context,
    required this.manifest,
    required this.name,
    required this.className,
    required this.columns,
    required this.modelFile,
  }) {
    _planTable();
    if (isTableHandWritten) return;
    _planDatabase();
    _planLocalCache();
    _planDatasource();
    _planRegistration();
  }

  /// The project.
  final ScaffoldContext context;

  /// The project's record of what moarch wrote.
  final ProjectManifest manifest;

  /// The feature, e.g. `orders`.
  final String name;

  /// The feature's class name, e.g. `Orders`.
  final String className;

  /// The columns, one per field of the model.
  final DriftTablePlan columns;

  /// The feature's model.
  final File modelFile;

  final Map<String, String> _sources = {};
  final Set<String> _moarchOwned = {};

  /// What is left to the developer, since the file was edited.
  final List<String> stepsLeft = [];

  /// Whether the table's file is there and moarch did not write it.
  bool isTableHandWritten = false;

  /// Whether the table's file is new or changes.
  bool isTableChanged = false;

  String? _previousTable;

  /// The table's class, e.g. `OrdersRows`.
  String get tableClass => '${className}Rows';

  /// The table's file.
  late final String tablePath = p.join(
    _dataPath,
    'tables',
    '${name}_table.dart',
  );

  /// The migration an installed app needs to keep its records, or null when
  /// the API fills the table again or the table starts empty anyway.
  late final String? migration = _isRegistered
      ? _changedTableMigration
      : _newTableMigration;

  late final String _databaseSource = _readIfThere(_databasePath) ?? '';

  late final bool _isRegistered = RegExp(
    'tables:\\s*\\[[^\\]]*\\b$tableClass\\b',
  ).hasMatch(_databaseSource);

  late final int _nextVersion =
      context.databaseSchemaVersion +
      (isTableChanged || !_isRegistered ? 1 : 0);

  String get _dataPath => context.resolve('lib/features/$name/data');
  String get _databasePath =>
      context.resolve('lib/core/database/app_database.dart');
  String get _datasourcePath =>
      p.join(_dataPath, 'datasources', '${name}_local_datasource.dart');
  String get _tableGetter =>
      '${tableClass[0].toLowerCase()}${tableClass.substring(1)}';

  /// Writes every planned file and the manifest, or puts all of them back and
  /// throws what stopped it. Returns whether the manifest was saved.
  Future<bool> write() async {
    FileUtils.beginSession();
    FileUtils.keepOriginal([
      ..._sources.keys,
      p.join(context.projectRoot, ProjectManifest.fileName),
    ]);
    try {
      for (final MapEntry(key: path, value: source) in _sources.entries) {
        await FileUtils.writeFile(path, source, overwriteWhen: (_) => true);
        if (_moarchOwned.contains(path)) {
          manifest.record(context.projectRoot, path, source);
        }
      }
      return await manifest.save(context.projectRoot);
    } catch (_) {
      FileUtils.rollback();
      rethrow;
    }
  }

  void _planTable() {
    final previous = _readIfThere(tablePath);
    _previousTable = previous;
    final source = CacheTemplates.featureTable(
      name: name,
      cls: className,
      plan: columns,
      imports: _columnTypeImports(),
    );
    if (previous != null && _isSameSource(previous, source)) return;
    if (previous != null && !previous.contains('moarch create table')) {
      isTableHandWritten = true;
      return;
    }
    isTableChanged = true;
    _sources[tablePath] = source;
    _moarchOwned.add(tablePath);
  }

  /// Registers the table and bumps the schema version, which is what makes an
  /// installed app run `onUpgrade`.
  void _planDatabase() {
    final current = _databaseSource;
    final tables = [
      for (final table in context.featureTables)
        if (table.className != tableClass) table,
      (
        className: tableClass,
        importPath: p
            .relative(tablePath, from: p.dirname(_databasePath))
            .replaceAll(r'\', '/'),
      ),
    ]..sort((a, b) => a.importPath.compareTo(b.importPath));
    final next = CacheTemplates.appDatabase(
      withSync: context.hasSync,
      featureTables: tables,
      schemaVersion: _nextVersion,
      encrypted: context.hasEncryptedDatabase,
      keepRecords: context.keepsLocalRecords,
    );
    if (_isSameSource(current, next)) return;

    final before = CacheTemplates.appDatabase(
      withSync: context.hasSync,
      featureTables: [
        for (final table in tables)
          if (_isRegistered || table.className != tableClass) table,
      ],
      schemaVersion: context.databaseSchemaVersion,
      encrypted: context.hasEncryptedDatabase,
      keepRecords: current.contains('_tableExists'),
    );
    if (_isSameSource(current, before) || _isUntouched(_databasePath)) {
      _sources[_databasePath] = next;
      _moarchOwned.add(_databasePath);
      return;
    }
    final importPath = tables
        .firstWhere((table) => table.className == tableClass)
        .importPath;
    final edits = [
      if (!_isRegistered)
        "import '$importPath' and add $tableClass to "
            '@DriftDatabase(tables: [...])',
      if (_nextVersion > context.databaseSchemaVersion)
        'raise schemaVersion to $_nextVersion',
    ];
    if (edits.isEmpty) return;
    stepsLeft.add(
      'lib/core/database/app_database.dart: ${edits.join(', and ')}.',
    );
  }

  /// `clearAll` must empty the new table when the user signs out.
  void _planLocalCache() {
    final path = context.resolve('lib/core/database/local_cache.dart');
    if (_read(path).contains('allTables')) return;
    if (_isUntouched(path)) {
      _sources[path] = CacheTemplates.localCache(withSync: context.hasSync);
      _moarchOwned.add(path);
      return;
    }
    stepsLeft.add(
      'lib/core/database/local_cache.dart: make clearAll() delete from every '
      'table in _db.allTables, or sign-out leaves this table full '
      '(`moarch update local-cache --diff` shows the change).',
    );
  }

  void _planDatasource() {
    final next = CacheTemplates.tableLocalDatasource(
      name: name,
      cls: className,
      plan: columns,
    );
    final current = _readIfThere(_datasourcePath);
    if (current != null && _isSameSource(current, next)) return;
    if (current == null ||
        _isSameSource(
          current,
          CacheTemplates.localDatasource(name, className),
        )) {
      _sources[_datasourcePath] = next;
      return;
    }
    if (!current.contains('AppDatabase')) {
      stepsLeft.add(
        '${_display(_datasourcePath)}: read and write $tableClass through '
        'AppDatabase instead of LocalCache.',
      );
      return;
    }
    _planRowMapping(current, next);
  }

  /// A datasource already on the table, with queries of its own: only the
  /// mapping from the model to a row follows the model.
  void _planRowMapping(String current, String next) {
    final mapping = _generatedRowMapping(current);
    final fresh = _generatedRowMapping(next)!;
    final freshSource = next.substring(fresh.offset, fresh.end);
    if (mapping == null) {
      stepsLeft.add(
        '${_display(_datasourcePath)}: write every column of $tableClass when '
        'saving a ${className}Model.',
      );
      return;
    }
    if (_isSameSource(
      current.substring(mapping.offset, mapping.end),
      freshSource,
    )) {
      return;
    }
    _sources[_datasourcePath] = current.replaceRange(
      mapping.offset,
      mapping.end,
      current.contains('\r\n')
          ? freshSource.replaceAll('\n', '\r\n')
          : freshSource,
    );
  }

  /// The `_row` method, while it still only returns the table's companion.
  MethodDeclaration? _generatedRowMapping(String source) {
    final finder = _RowMethodFinder();
    parseString(content: source, throwIfDiagnostics: false).unit.accept(finder);
    final body = finder.row?.body;
    if (body is! BlockFunctionBody) return null;
    final statement = body.block.statements.singleOrNull;
    return statement is ReturnStatement &&
            '${statement.expression}'.startsWith(
              '${tableClass}Companion.insert(',
            )
        ? finder.row
        : null;
  }

  void _planRegistration() {
    final modules = Directory(context.resolve('lib/config/di'));
    if (!modules.existsSync()) return;
    final onCache = _registrationOver('LocalCache');
    final onDatabase = _registrationOver('AppDatabase');
    for (final file in modules.listSync().whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final source = _read(file.path);
      if (onDatabase.hasMatch(source)) return;
      if (!onCache.hasMatch(source)) continue;
      _sources[file.path] = _movedOffTheCache(source, onCache);
      return;
    }
    stepsLeft.add(
      'lib/config/di: register ${className}LocalDataSource with '
      '`getIt<AppDatabase>()` instead of `getIt<LocalCache>()`.',
    );
  }

  String _movedOffTheCache(String source, RegExp registration) {
    const cacheImport = "import '../../core/database/local_cache.dart';";
    final moved = DartSource.addImports(
      source.replaceAllMapped(
        registration,
        (match) => match[0]!.replaceFirst('LocalCache', 'AppDatabase'),
      ),
      ["import '../../core/database/app_database.dart';"],
    );
    final isCacheStillUsed = RegExp(
      r'\bLocalCache\b',
    ).hasMatch(moved.replaceAll(cacheImport, ''));
    return isCacheStillUsed
        ? moved
        : moved.replaceAll(RegExp('${RegExp.escape(cacheImport)}\\r?\\n'), '');
  }

  /// Where the datasource is built from `getIt<[store]>()`, on one line or
  /// wrapped by the formatter.
  RegExp _registrationOver(String store) => RegExp(
    '\\b${className}LocalDataSource\\(\\s*getIt<$store>\\(\\),?\\s*\\)',
  );

  /// Records the feature holds only on the device sit in `CacheEntries`; the
  /// new table starts empty.
  String? get _newTableMigration {
    final hasRemote = File(
      p.join(_dataPath, 'datasources', '${name}_remote_datasource.dart'),
    ).existsSync();
    final readsTheCache = (_readIfThere(_datasourcePath) ?? '').contains(
      'LocalCache',
    );
    if (hasRemote || !readsTheCache) return null;
    return """
// Imports: dart:convert and ${name}_local_datasource.dart.
if (from < $_nextVersion) {
  final saved = await (select(cacheEntries)
        ..where((entry) => entry.collection.equals('$name'))
        ..orderBy([(entry) => OrderingTerm.asc(entry.position)]))
      .get();
  await ${className}LocalDataSource(this).saveAll([
    for (final entry in saved)
      ${className}Model.fromJson(
        jsonDecode(entry.payload) as Map<String, dynamic>,
      ),
  ]);
}""";
  }

  /// A project that keeps its records never rebuilds a table on upgrade, so a
  /// changed one needs its columns added.
  String? get _changedTableMigration {
    if (!isTableChanged || !context.keepsLocalRecords) return null;
    final before = {
      for (final match in RegExp(
        r'Column get (\w+) =>',
      ).allMatches(_previousTable ?? ''))
        match[1]!,
    };
    final added = [
      for (final column in columns.columns)
        if (!before.contains(column.name)) column,
    ];
    return [
      'if (from < $_nextVersion) {',
      for (final column in added)
        '  await migrator.addColumn($_tableGetter, '
            '$_tableGetter.${column.name});',
      '}',
      if (added.any((column) => !column.nullable))
        '// SQLite adds a required column only with a default: withDefault(...).',
      '// Renamed, removed or retyped columns: '
          'fvm dart run drift_dev make-migrations',
    ].join('\n');
  }

  /// The model's own imports that declare a column's type, relative to the
  /// table's folder. A package's are left out: moarch maps no such type.
  List<String> _columnTypeImports() {
    final types = {
      for (final column in columns.columns)
        ...RegExp(r'[A-Z]\w*').allMatches(column.dartType).map((m) => m[0]!),
    }..removeAll(const {'String', 'DateTime', 'List', 'Map', 'Object'});
    if (types.isEmpty) return const [];

    final declaresOne = RegExp(
      '\\b(?:class|enum|typedef|mixin)\\s+'
      '(?:${types.map(RegExp.escape).join('|')})\\b',
    );
    final imports = <String>[];
    final pattern = RegExp(r'''^import\s+['"]([^'"]+)['"]''', multiLine: true);
    for (final match in pattern.allMatches(readProjectFile(modelFile))) {
      final uri = match.group(1)!;
      final file = _projectFileAt(uri);
      if (file == null || !file.existsSync()) continue;
      if (!declaresOne.hasMatch(readProjectFile(file))) continue;
      imports.add(
        uri.startsWith('package:')
            ? uri
            : p
                  .relative(file.path, from: p.dirname(tablePath))
                  .replaceAll(r'\', '/'),
      );
    }
    return imports;
  }

  /// The file of this project the model imports as [uri], or null for another
  /// package's.
  File? _projectFileAt(String uri) {
    if (uri.startsWith('dart:')) return null;
    if (!uri.startsWith('package:')) {
      return File(p.normalize(p.join(p.dirname(modelFile.path), uri)));
    }
    final ownPackage = 'package:${context.projectName}/';
    if (!uri.startsWith(ownPackage)) return null;
    return File(context.resolve('lib/${uri.substring(ownPackage.length)}'));
  }

  bool _isUntouched(String path) {
    final recorded = manifest.recordedHash(context.projectRoot, path);
    return recorded != null &&
        recorded == ProjectManifest.hashContent(_read(path));
  }

  String _read(String path) => readProjectFile(File(path));

  String? _readIfThere(String path) =>
      File(path).existsSync() ? _read(path) : null;

  String _display(String path) =>
      p.relative(path, from: context.projectRoot).replaceAll(r'\', '/');

  static bool _isSameSource(String a, String b) =>
      a.replaceAll('\r\n', '\n') == b.replaceAll('\r\n', '\n');
}

class _RowMethodFinder extends RecursiveAstVisitor<void> {
  MethodDeclaration? row;

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.name.lexeme == '_row') row ??= node;
  }
}
