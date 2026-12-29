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

  Future<(int?, _RecordingLogger)> createTable() async {
    final logger = _RecordingLogger();
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateTableCommand(logger: logger));
    final code = await runner.run(['table', '--path', libPath, 'notes']);
    return (code, logger);
  }

  test('moving a feature whose records live only on the device onto its '
      'table carries those records over, or leaves it on the cache and says '
      'why', () async {
    final (code, logger) = await createTable();

    final stillOnTheCache = read(datasourcePath).contains('LocalCache');
    // A migration that copies the collection's CacheEntries rows into
    // NotesRows has to name the collection they are stored under.
    final database = read(databasePath);
    final carriesRecordsOver =
        database.contains("'notes'") ||
        database.contains('NotesLocalDataSource.collection');
    final saysWhereTheRecordsAre = logger.lines.any(
      (line) => line.contains('CacheEntries') || line.contains('cache_entries'),
    );

    expect(
      stillOnTheCache || carriesRecordsOver || saysWhereTheRecordsAre,
      isTrue,
      reason:
          'exit $code; the datasource now reads NotesRows, the upgrade '
          'creates it empty, and the notes already on every device stay in '
          'CacheEntries unread. Output:\n${logger.lines.join('\n')}',
    );
  });

  test('a changed model on a project that keeps its records migrates the '
      'table, or says a migration is needed', () async {
    final (first, _) = await createTable();
    expect(first, 0);
    write(
      'lib/features/notes/data/models/notes_model.dart',
      _notesModel.replaceFirst(
        'required String title,',
        'required String title,\n    String? body,',
      ),
    );

    final (code, logger) = await createTable();

    // The keep-records upgrade skips a table that exists, so an installed
    // app keeps NotesRows without the `body` column the code now reads and
    // writes: every save fails with "table notes_rows has no column named
    // body".
    final database = read(databasePath);
    final addsTheColumn = database.contains('notesRows.body');
    final saysToMigrate = logger.lines.any(
      (line) => line.contains('make-migrations') || line.contains('migrat'),
    );

    expect(
      addsTheColumn || saysToMigrate,
      isTrue,
      reason:
          'exit $code; schemaVersion was bumped but nothing adds the column '
          'to an existing NotesRows, and the output does not say a '
          'migration is needed. Output:\n${logger.lines.join('\n')}',
    );
  });
}
