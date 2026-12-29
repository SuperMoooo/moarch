@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_table_command.dart';
import 'package:moarch/src/templates/core/cache_templates.dart';
import 'package:moarch/src/utils/model_field_parser.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A freezed model documented the way its fields usually are: a doc comment
/// with a comma, one with an apostrophe. `moarch init`'s own `UserModel`
/// documents `emailVerified` with "The API's `email_verified`."
const _noteModel = '''
import 'package:freezed_annotation/freezed_annotation.dart';

part 'note_model.freezed.dart';
part 'note_model.g.dart';

@freezed
abstract class NoteModel with _\$NoteModel {
  const factory NoteModel({
    required int id,

    /// Shown in the list, trimmed to one line.
    String? title,

    /// The note's body, as the user typed it.
    String? body,
    DateTime? updatedAt,
  }) = _NoteModel;

  factory NoteModel.fromJson(Map<String, dynamic> json) =>
      _\$NoteModelFromJson(json);
}
''';

void main() {
  test('reads every field of a freezed model whose parameters carry doc '
      'comments with commas or apostrophes', () {
    final fields = ModelFieldParser.parse(_noteModel, 'NoteModel');
    expect(fields.map((f) => f.name), ['id', 'title', 'body', 'updatedAt']);
  });

  group('create table', () {
    late Directory tempDir;
    late String root;

    String file(String relative) => p.joinAll([root, ...relative.split('/')]);
    void write(String relative, String content) {
      File(file(relative))
        ..createSync(recursive: true)
        ..writeAsStringSync(content);
    }

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('moarch_doc_comments');
      root = tempDir.path;
      write('pubspec.yaml', 'name: demo\ndependencies:\n  drift: ^2.35.3\n');
      write(
        'lib/core/database/app_database.dart',
        CacheTemplates.appDatabase(),
      );
      write('lib/core/database/local_cache.dart', CacheTemplates.localCache());
      write('lib/features/note/data/models/note_model.dart', _noteModel);
    });

    tearDown(() async => tempDir.delete(recursive: true));

    test('gives every documented field a column, so none is dropped from the '
        'offline copy', () async {
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(CreateTableCommand(logger: Logger(level: Level.quiet)));
      expect(
        await runner.run(['table', '--path', p.join(root, 'lib'), 'note']),
        0,
      );
      final table = File(
        file('lib/features/note/data/tables/note_table.dart'),
      ).readAsStringSync();
      expect(table, contains('TextColumn get title => text().nullable()();'));
      expect(table, contains('TextColumn get body => text().nullable()();'));
      expect(
        table,
        contains('DateTimeColumn get updatedAt => dateTime().nullable()();'),
      );
    });
  });
}
