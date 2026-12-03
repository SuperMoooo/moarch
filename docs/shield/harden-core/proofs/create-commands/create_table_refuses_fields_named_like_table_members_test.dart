@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_table_command.dart';
import 'package:moarch/src/templates/core/cache_templates.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A model whose fields share a name with a member of drift's `Table`:
/// `TextColumn get text => text()();` declares a getter over the `text()`
/// builder it calls, and the table does not compile
/// (`conflicting_field_and_method`). `@UseRowClass` matches columns to the
/// model's parameters by getter name, so the column cannot be renamed
/// either: the field has no column, and is refused like any other.
String _messageModel(String field) =>
    '''
import 'package:freezed_annotation/freezed_annotation.dart';

part 'message_model.freezed.dart';
part 'message_model.g.dart';

@freezed
abstract class MessageModel with _\$MessageModel {
  const factory MessageModel({
    required int id,
    required $field,
  }) = _MessageModel;

  factory MessageModel.fromJson(Map<String, dynamic> json) =>
      _\$MessageModelFromJson(json);
}
''';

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
    tempDir = await Directory.systemTemp.createTemp('moarch_table_members');
    root = tempDir.path;
    write('pubspec.yaml', 'name: demo\ndependencies:\n  drift: ^2.35.3\n');
    write('lib/core/database/app_database.dart', CacheTemplates.appDatabase());
    write('lib/core/database/local_cache.dart', CacheTemplates.localCache());
  });

  tearDown(() async => tempDir.delete(recursive: true));

  for (final field in [
    'String text',
    'DateTime dateTime',
    'int integer',
    'double real',
    'bool boolean',
  ]) {
    test('refuses a model field declared as `$field`, and writes no table '
        'that cannot compile', () async {
      write(
        'lib/features/message/data/models/message_model.dart',
        _messageModel(field),
      );
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(CreateTableCommand(logger: Logger(level: Level.quiet)));

      final exitCode = await runner.run([
        'table',
        '--path',
        p.join(root, 'lib'),
        'message',
      ]);

      expect(exitCode, 1);
      expect(
        File(
          file('lib/features/message/data/tables/message_table.dart'),
        ).existsSync(),
        isFalse,
      );
    });
  }
}
