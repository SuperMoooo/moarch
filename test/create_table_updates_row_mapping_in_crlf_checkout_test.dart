@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_table_command.dart';
import 'package:moarch/src/templates/core/cache_templates.dart';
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

/// A Windows checkout with `core.autocrlf=true` (Git for Windows' default)
/// hands every file back with CRLF line endings. `create table` reads the
/// datasource it wrote earlier, and on a re-run after a model change it must
/// still move the `_row` mapping onto the new columns: a column left out of
/// `_row` is never stored, or the insert no longer compiles.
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

  String read(String relative) => File(file(relative)).readAsStringSync();

  const datasourcePath =
      'lib/features/todo/data/datasources/todo_local_datasource.dart';

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('moarch_table_crlf');
    root = tempDir.path;
    libPath = p.join(root, 'lib');
    write(
      'pubspec.yaml',
      'name: demo\ndependencies:\n  dio: ^5.9.0\n  drift: ^2.35.3\n',
    );
    write(
      'lib/features/todo/data/datasources/todo_remote_datasource.dart',
      'class TodoRemoteDataSource {}\n',
    );
    write('lib/core/database/app_database.dart', CacheTemplates.appDatabase());
    write('lib/core/database/local_cache.dart', CacheTemplates.localCache());
    write('lib/features/todo/data/models/todo_model.dart', _todoModel);
    write(datasourcePath, CacheTemplates.localDatasource('todo', 'Todo'));
    runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateTableCommand(logger: Logger(level: Level.quiet)));
  });

  tearDown(() async => tempDir.delete(recursive: true));

  Future<int?> run() => runner.run(['table', '--path', libPath, 'todo']);

  test('a re-run after a model change updates the row mapping of a '
      'datasource checked out with CRLF line endings', () async {
    expect(await run(), 0);

    // The same datasource, as a Windows checkout of the repository has it.
    write(datasourcePath, read(datasourcePath).replaceAll('\n', '\r\n'));

    // The model grows a field, and the table is regenerated from it.
    write(
      'lib/features/todo/data/models/todo_model.dart',
      _todoModel.replaceFirst(
        'required String title,',
        'required String title,\n    String? note,',
      ),
    );
    expect(await run(), 0);

    expect(
      read('lib/features/todo/data/tables/todo_table.dart'),
      contains('TextColumn get note => text().nullable()();'),
    );
    expect(read(datasourcePath), contains('note: Value(item.note),'));
  });
}
