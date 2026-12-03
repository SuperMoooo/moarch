@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_table_command.dart';
import 'package:moarch/src/templates/core/cache_templates.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A model whose field shares a name with one of the settings drift's
/// `Table` declares (`tableName`, `primaryKey`, `withoutRowId`...) or one of
/// its other column builders (`int64`, `blob`). The column getter
/// `TextColumn get tableName` overrides `String? get tableName` with another
/// type (`invalid_override`), and `IntColumn get primaryKey` sits beside the
/// `Set<Column> get primaryKey` the template writes (`duplicate_definition`):
/// the table does not compile. A restaurant app's booking model with a
/// `tableName` is enough.
String _bookingModel(String field) =>
    '''
import 'package:freezed_annotation/freezed_annotation.dart';

part 'booking_model.freezed.dart';
part 'booking_model.g.dart';

@freezed
abstract class BookingModel with _\$BookingModel {
  const factory BookingModel({
    required int id,
    required $field,
  }) = _BookingModel;

  factory BookingModel.fromJson(Map<String, dynamic> json) =>
      _\$BookingModelFromJson(json);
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
    tempDir = await Directory.systemTemp.createTemp('moarch_table_settings');
    root = tempDir.path;
    write('pubspec.yaml', 'name: demo\ndependencies:\n  drift: ^2.35.3\n');
    write('lib/core/database/app_database.dart', CacheTemplates.appDatabase());
    write('lib/core/database/local_cache.dart', CacheTemplates.localCache());
  });

  tearDown(() async => tempDir.delete(recursive: true));

  for (final field in [
    'String tableName',
    'int primaryKey',
    'bool withoutRowId',
    'bool isStrict',
    'bool dontWriteConstraints',
    'List<String> customConstraints',
    'int int64',
    'String blob',
  ]) {
    test('refuses a model field declared as `$field`, and writes no table '
        'that cannot compile', () async {
      write(
        'lib/features/booking/data/models/booking_model.dart',
        _bookingModel(field),
      );
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(CreateTableCommand(logger: Logger(level: Level.quiet)));

      final exitCode = await runner.run([
        'table',
        '--path',
        p.join(root, 'lib'),
        'booking',
      ]);

      expect(exitCode, 1);
      expect(
        File(
          file('lib/features/booking/data/tables/booking_table.dart'),
        ).existsSync(),
        isFalse,
      );
    });
  }
}
