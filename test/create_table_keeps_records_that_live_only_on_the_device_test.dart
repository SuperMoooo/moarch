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

/// Keeps every line the command prints, whatever its level.
class _RecordingLogger extends Logger {
  _RecordingLogger() : super(level: Level.quiet);

  final List<String> lines = [];

  @override
  void info(String? message, {LogStyle? style}) => lines.add('$message');

  @override
  void warn(String? message, {LogStyle? style, String tag = 'WARN'}) =>
      lines.add('$message');

  @override
  void err(String? message, {LogStyle? style}) => lines.add('$message');

  @override
  void success(String? message, {LogStyle? style}) => lines.add('$message');
}

const _notesModel = '''
import 'package:freezed_annotation/freezed_annotation.dart';

part 'notes_model.freezed.dart';
part 'notes_model.g.dart';

@freezed
abstract class NotesModel with _\$NotesModel {
  const factory NotesModel({
    required int id,
    required String title,
  }) = _NotesModel;

  factory NotesModel.fromJson(Map<String, dynamic> json) =>
      _\$NotesModelFromJson(json);
}
''';

/// A project with no API (no Dio, no Firestore): `notes` is a feature with a
/// local datasource and no remote one, so its records exist only in the
/// app's database, as JSON rows of `CacheEntries` under the collection
/// `'notes'`. `AppDatabase` is the keep-records variant: an upgrade creates
/// the tables that are new and drops or alters nothing.
///
/// Every installed copy of the app already holds such rows. `create table`
/// moves the datasource onto a new `NotesRows` table, and the upgrade then
/// creates that table empty: unless something carries the rows across, every
/// note a user wrote is still on the device and no longer shown, and the
/// next sign-out (`LocalCache.clearAll`) deletes it.
void main() {
  late Directory tempDir;
  late String root;
  late String libPath;

  String file(String relative) => p.joinAll([root, ...relative.split('/')]);
  void write(String relative, String content) {
    File(file(relative))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  String read(String relative) => File(file(relative)).readAsStringSync();

  const datasourcePath =
      'lib/features/notes/data/datasources/notes_local_datasource.dart';
  const databasePath = 'lib/core/database/app_database.dart';

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('moarch_table_keep');
    root = tempDir.path;
    libPath = p.join(root, 'lib');
    write('pubspec.yaml', 'name: demo\ndependencies:\n  drift: ^2.35.3\n');
    write(databasePath, CacheTemplates.appDatabase(keepRecords: true));
    write('lib/core/database/local_cache.dart', CacheTemplates.localCache());
    write('lib/features/notes/data/models/notes_model.dart', _notesModel);
    write(datasourcePath, CacheTemplates.localDatasource('notes', 'Notes'));
    write(
      'lib/features/notes/data/repositories/notes_repository.dart',
      CacheTemplates.localRepository('notes', 'Notes'),
    );
    final manifest = ProjectManifest.loadOrCreate(root)
      ..record(
        root,
        file('lib/core/database/local_cache.dart'),
        CacheTemplates.localCache(),
      );
    await manifest.save(root);
  });

  tearDown(() async => tempDir.delete(recursive: true));

  Future<(int?, String)> createTable([List<String> flags = const []]) async {
    final logger = _RecordingLogger();
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateTableCommand(logger: logger));
    final code = await runner.run([
      'table',
      '--path',
      libPath,
      'notes',
      ...flags,
    ]);
    return (code, logger.lines.join('\n'));
  }

  test('refuses to move records that live only on the device, and prints the '
      'migration', () async {
    final database = read(databasePath);
    final datasource = read(datasourcePath);

    final (code, output) = await createTable();

    expect(code, 1);
    expect(read(databasePath), database);
    expect(read(datasourcePath), datasource);
    expect(
      Directory(file('lib/features/notes/data/tables')).existsSync(),
      isFalse,
    );
    expect(output, contains('if (from < 2) {'));
    expect(output, contains("entry.collection.equals('notes')"));
    expect(output, contains('--manual-migration'));
  });

  test('--manual-migration goes ahead and still prints it', () async {
    final (code, output) = await createTable(['--manual-migration']);

    expect(code, 0);
    expect(read(datasourcePath), contains('AppDatabase'));
    expect(read(databasePath), contains('int get schemaVersion => 2;'));
    expect(output, contains('if (from < 2) {'));
  });

  test('refuses a changed model on a table an upgrade never rebuilds, and '
      'prints the new column', () async {
    await createTable(['--manual-migration']);
    final table = read('lib/features/notes/data/tables/notes_table.dart');
    final database = read(databasePath);
    write(
      'lib/features/notes/data/models/notes_model.dart',
      _notesModel.replaceFirst(
        'required String title,',
        'required String title,\n    String? body,',
      ),
    );

    final (code, output) = await createTable();

    expect(code, 1);
    expect(read('lib/features/notes/data/tables/notes_table.dart'), table);
    expect(read(databasePath), database);
    expect(output, contains('if (from < 3) {'));
    expect(output, contains('migrator.addColumn(notesRows, notesRows.body);'));
  });

  test('a re-run with the same model has nothing to migrate', () async {
    await createTable(['--manual-migration']);
    final (code, _) = await createTable();
    expect(code, 0);
  });
}
