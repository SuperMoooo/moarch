@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_table_command.dart';
import 'package:moarch/src/templates/core/cache_templates.dart';
import 'package:moarch/src/utils/drift_table_builder.dart';
import 'package:moarch/src/utils/model_field_parser.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _todoModel = '''
import 'package:freezed_annotation/freezed_annotation.dart';

part 'todo_model.freezed.dart';
part 'todo_model.g.dart';

@freezed
abstract class TodoModel with _\$TodoModel {
  const factory TodoModel({
    required int id,
    required String title,
  }) = _TodoModel;

  factory TodoModel.fromJson(Map<String, dynamic> json) =>
      _\$TodoModelFromJson(json);
}
''';

/// An app already installed has the database at the old schema version, and
/// drift runs `onUpgrade` (which creates the new table) only when
/// `schemaVersion` goes up. Registering a table without the bump leaves every
/// upgraded install with no such table.
///
/// The state below is what a `create table` run leaves when it stops after
/// writing the table and before writing `AppDatabase` (a read-only or
/// unreadable `app_database.dart` does it: the command has no rollback), and
/// the re-run then decides the bump from whether the table file changed in
/// that run.
void main() {
  late Directory tempDir;
  late String root;

  String file(String relative) => p.joinAll([root, ...relative.split('/')]);
  void write(String relative, String content) {
    File(file(relative))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('moarch_table_schema');
    root = tempDir.path;
    write('pubspec.yaml', 'name: demo\ndependencies:\n  drift: ^2.35.3\n');
    write('lib/core/database/app_database.dart', CacheTemplates.appDatabase());
    write('lib/core/database/local_cache.dart', CacheTemplates.localCache());
    write('lib/features/todo/data/models/todo_model.dart', _todoModel);
    write(
      'lib/features/todo/data/tables/todo_table.dart',
      CacheTemplates.featureTable(
        name: 'todo',
        cls: 'Todo',
        plan: DriftTableBuilder.plan(
          ModelFieldParser.parse(_todoModel, 'TodoModel'),
          enums: const {},
          table: 'TodoRows',
        ),
      ),
    );
  });

  tearDown(() async => tempDir.delete(recursive: true));

  test('bumps schemaVersion when it registers a table AppDatabase does not '
      'have yet, even though the table file is already written', () async {
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateTableCommand(logger: Logger(level: Level.quiet)));

    expect(
      await runner.run(['table', '--path', p.join(root, 'lib'), 'todo']),
      0,
    );

    final database = File(
      file('lib/core/database/app_database.dart'),
    ).readAsStringSync();
    expect(database, contains('tables: [CacheEntries, TodoRows]'));
    expect(database, contains('int get schemaVersion => 2;'));
  });
}
