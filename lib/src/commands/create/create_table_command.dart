import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../../utils/drift_table_builder.dart';
import '../../utils/model_field_parser.dart';
import '../../utils/project_declarations.dart';
import '../../utils/project_file.dart';
import '../../utils/project_manifest.dart';
import '../../utils/project_paths.dart';
import '../../utils/scaffold_catalog.dart';
import '../../utils/string_utils.dart';
import 'feature_table_plan.dart';

/// Gives a feature a drift table of its own, read from its freezed model,
/// and moves its local datasource off the shared JSON cache onto it.
///
/// The model is the source of truth: the table is regenerated from it, so
/// after changing the model's fields the command is simply run again. The
/// edits themselves are [FeatureTablePlan]'s.
class CreateTableCommand extends Command<int> {
  /// CREATE TABLE COMMAND
  CreateTableCommand({required Logger logger}) : _logger = logger {
    argParser.addOption(
      'path',
      abbr: 'p',
      defaultsTo: 'lib',
      help: 'Path to the lib/ directory, or the project root holding it.',
    );
    argParser.addFlag(
      'manual-migration',
      negatable: false,
      help:
          'Go ahead where the records exist only on the device: you add the '
          'migration it prints, or no installed app holds records yet.',
    );
  }

  final Logger _logger;

  @override
  String get name => 'table';

  @override
  String get description =>
      "Give a feature its own drift table, read from the feature's model "
      '(offline-first projects).';

  @override
  String get invocation => 'moarch create table <feature_name>';

  @override
  Future<int> run() async {
    final rest = argResults?.rest ?? const <String>[];
    if (rest.isEmpty) {
      _logger.err('Name the feature: $invocation');
      return 64;
    }
    final nameProblem = StringUtils.nameProblem(
      rest.first,
      what: 'feature name',
    );
    if (nameProblem != null) {
      _logger.err(nameProblem);
      return 1;
    }

    final libPath = resolveLibPath(argResults?['path'] as String? ?? 'lib');
    final root = p.dirname(p.absolute(libPath));
    final context = ScaffoldContext.detect(root);

    if (!context.hasLocalCache) {
      _logger.err(
        'This project has no offline-first cache '
        '(lib/core/database/local_cache.dart). A feature table lives in its '
        'drift database: scaffold with the "Offline-first cache" option.',
      );
      return 1;
    }

    final name = StringUtils.toSnakeCase(rest.first);
    final cls = StringUtils.toPascalCase(name);
    final featureDir = p.join(libPath, 'features', name);
    final modelFile = File(
      p.join(featureDir, 'data', 'models', '${name}_model.dart'),
    );
    if (!modelFile.existsSync()) {
      _logger.err('No model at ${_display(root, modelFile.path)}.');
      return 1;
    }

    final unreadable = UnreadableFiles();
    final declarations = ProjectDeclarations.read(
      libPath,
      read: unreadable.read,
    );
    if (unreadable.isNotEmpty) {
      _logger.err('Nothing was written: moarch cannot read these files.');
      for (final file in unreadable.all) {
        _logger.err('    ${file.describeIn(root)}');
      }
      return 1;
    }

    final columns = DriftTableBuilder.plan(
      ModelFieldParser.parse(readProjectFile(modelFile), '${cls}Model'),
      enums: declarations.enums,
      table: '${cls}Rows',
    );
    if (columns.idType == null) {
      _logger.err(
        '${cls}Model needs a non-null `int id` or `String id`: it is the '
        "table's primary key.",
      );
      return 1;
    }
    if (columns.unsupported.isNotEmpty) {
      _logger.err('No column type fits these fields of ${cls}Model:');
      for (final field in columns.unsupported) {
        _logger.err('  $field');
      }
      _logger.info(
        'Supported: int, double, String, bool, DateTime, an enum, a nested '
        'model, and a List or Map<String, …> of those.',
      );
      return 1;
    }

    final plan = FeatureTablePlan(
      context: context,
      manifest: ProjectManifest.loadOrCreate(root),
      name: name,
      className: cls,
      columns: columns,
      modelFile: modelFile,
    );
    if (plan.isTableHandWritten) {
      _logger.err(
        '${_display(root, plan.tablePath)} exists and was not written by '
        'moarch: left alone.',
      );
      return 1;
    }
    final migration = plan.migration;
    if (migration != null && !(argResults?.flag('manual-migration') ?? false)) {
      _refuseWithoutMigration(name, cls, migration);
      return 1;
    }

    try {
      if (!await plan.write()) {
        _logger.warn(ProjectManifest.unrecordedWarning(root));
      }
    } on FileSystemException catch (error) {
      _logger.err(
        'Could not write ${_display(root, error.path ?? root)} '
        '(${error.osError?.message ?? error.message}). Every file was put '
        'back as it was.',
      );
      return 1;
    }

    _report(root, plan);
    return 0;
  }

  void _refuseWithoutMigration(String name, String cls, String migration) {
    _logger.err(
      'Nothing was written: ${cls}Model records exist only on the device, '
      'and an installed app would lose them.',
    );
    _logger.info('');
    _logger.info('This carries them over, at the end of onUpgrade in');
    _logger.info('lib/core/database/app_database.dart:');
    _logger.info('');
    _logCode(migration);
    _logger.info('');
    _logger.info('To go on, run the command below, then add it:');
    _logger.info('  moarch create table $name --manual-migration');
    _logger.info(
      'With no app installed yet there is nothing to carry over: run it and '
      'skip the migration.',
    );
  }

  void _report(String root, FeatureTablePlan plan) {
    final table = plan.tableClass;
    _logger.info('');
    _logger.success(
      plan.isTableChanged
          ? '✓ $table written to ${_display(root, plan.tablePath)}'
          : '✓ $table already matches its model',
    );
    if (plan.stepsLeft.isNotEmpty) {
      _logger.info('');
      _logger.warn('Left for you, since these files were edited:');
      for (final step in plan.stepsLeft) {
        _logger.info('  • $step');
      }
    }
    if (plan.migration case final migration?) {
      _logger.info('');
      _logger.warn('Before a release, add this at the end of onUpgrade:');
      _logCode(migration);
    }
    _logger.info('');
    _logger.info('Next: fvm dart run build_runner build');
  }

  void _logCode(String code) {
    for (final line in code.split('\n')) {
      _logger.info('  $line');
    }
  }

  static String _display(String root, String path) =>
      p.relative(path, from: root).replaceAll(r'\', '/');
}
