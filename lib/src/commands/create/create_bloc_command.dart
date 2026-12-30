import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../../templates/stack_templates.dart';
import '../../utils/file_utils.dart';
import '../../utils/injector_utils.dart';
import '../../utils/manifest_saver.dart';
import '../../utils/project_declarations.dart';
import '../../utils/project_paths.dart';
import '../../utils/screen_names.dart';
import '../../utils/state_management.dart';
import '../../utils/string_utils.dart';
import 'screen_writer.dart';

/// Adds one state + event + bloc trio to a feature that already exists.
///
/// `create screen` writes a bloc with its view; this is for a bloc without
/// one: shared by several screens, or a second one in a screen's folder.
class CreateBlocCommand extends Command<int> {
  /// Creates the bloc generator command.
  CreateBlocCommand({required Logger logger}) : _logger = logger {
    argParser.addOption(
      'path',
      abbr: 'p',
      defaultsTo: 'lib',
      help: 'Path to the lib/ directory, or the project root holding it.',
    );
    argParser.addOption(
      'screen',
      defaultsTo: ScreenNames.sharedFolder,
      help:
          'The folder under presentation/ it goes in: a screen, or the one '
          'for what screens share.',
    );
  }

  final Logger _logger;

  @override
  String get name => 'bloc';

  @override
  String get description =>
      'Add a state + event + bloc trio to an existing feature.';

  @override
  String get invocation => 'moarch create bloc <featureName> <blocName>';

  @override
  Future<int> run() async {
    final rest = argResults?.rest ?? const <String>[];
    if (rest.length < 2) {
      _logger.err(
        'Provide a feature and a name.\n'
        '  Usage: moarch create bloc <featureName> <blocName>',
      );
      return 1;
    }

    final libPath = resolveLibPath(argResults?['path'] as String? ?? 'lib');
    final stateManagement = StateManagement.detect(libPath);

    // A Riverpod project has no bloc to add. Say what it does have rather
    // than generating a file nothing in the project can wire up.
    if (!stateManagement.isBloc) {
      _logger.err('This project uses Riverpod, not flutter_bloc.');
      _logger.info(
        '  `moarch create screen <feature> <name>` adds a view with its state '
        'and notifier.',
      );
      return 1;
    }

    final nameProblem =
        StringUtils.nameProblem(rest[0], what: 'feature name') ??
        StringUtils.blocNameProblem(rest[1]);
    if (nameProblem != null) {
      _logger.err(nameProblem);
      return 1;
    }

    final templates = StackTemplates(stateManagement);
    final featureName = StringUtils.toSnakeCase(rest[0]);
    final blocName = StringUtils.toSnakeCase(rest[1]);
    final className = StringUtils.toPascalCase(rest[1]);
    final folder = StringUtils.toSnakeCase(
      argResults?['screen'] as String? ?? ScreenNames.sharedFolder,
    );
    final names = ScreenNames.loneBloc(
      feature: featureName,
      name: blocName,
      folder: folder,
    );

    final featurePath = p.join(libPath, 'features', featureName);
    if (!Directory(featurePath).existsSync()) {
      _logger.err('No feature at $featurePath.');
      _logger.info('  Create it first: moarch create feature $featureName');
      return 1;
    }

    final folderPath = p.join(featurePath, 'presentation', folder);
    if (folder != ScreenNames.sharedFolder &&
        !Directory(folderPath).existsSync()) {
      _logger.err('$featureName has no $folder screen.');
      _logger.info(
        '  Create it first: moarch create screen $featureName $folder',
      );
      return 1;
    }

    final blocFile = p.join(folderPath, templates.holderFile(blocName));
    if (File(blocFile).existsSync()) {
      _logger.err(
        '${className}Bloc already exists at '
        '${p.relative(blocFile, from: p.dirname(p.absolute(libPath)))}.',
      );
      return 1;
    }

    final clash = ProjectDeclarations.read(libPath).clashProblem(
      [
        for (final suffix in ScreenWriter.holderSuffixes(templates))
          '$className$suffix',
      ],
      name: rest[1],
      what: 'bloc',
    );
    if (clash != null) {
      _logger.err(clash);
      return 1;
    }

    // The bloc takes the feature's repository, which is what makes this an
    // addition to a feature rather than a feature of its own.
    final featureClass = StringUtils.toPascalCase(featureName);
    final repositoryFile = File(
      p.join(
        featurePath,
        'data',
        'repositories',
        '${featureName}_repository.dart',
      ),
    );
    final hasRepository = repositoryFile.existsSync();

    _logger.info('');
    _logger.info('🧱 Creating bloc: ${className}Bloc in $featureName');
    _logger.info('');

    final progress = _logger.progress('Scaffolding');
    FileUtils.beginSession();

    var patch = InjectorPatchResult.none;

    try {
      await ScreenWriter(
        libPath: libPath,
        templates: templates,
        screen: names,
        manifests: ManifestSaver(logger: _logger),
      ).writeHolder(hasRepository: hasRepository);
      patch = await InjectorUtils.register(
        libPath,
        className: className,
        registrations: InjectorUtils.registrationsFor(
          featureName: featureName,
          className: className,
          hasRemote: false,
          hasLocal: false,
          hasRepository: false,
          hasBloc: true,
          useFirestore: false,
          // The feature's repository, which this bloc shares rather than
          // declaring a data layer of its own.
          blocRepositoryClass: hasRepository ? featureClass : null,
          // Its own file, though: a second bloc in a feature is not named
          // after the feature.
          blocFileName: blocName,
          screenFolder: folder,
        ),
      );

      progress.complete('Bloc scaffolded');
    } catch (e) {
      progress.fail('Failed: $e');
      FileUtils.rollback();
      _logger.info('  Rolled back partially generated files.');
      return 1;
    }

    _logger.success('');
    _logger.info('  features/$featureName/presentation/');
    _logger.info('  ├── $folder/${blocName}_state.dart');
    _logger.info('  ├── $folder/${blocName}_event.dart');
    _logger.info('  └── $folder/${blocName}_bloc.dart');
    _logger.info('');

    if (patch.complete) {
      _logger.info('  Registered in ${patch.describeWritten}.');
      if (!hasRepository) {
        // Nothing to take, so it was registered taking nothing. Say so — the
        // alternative is finding out from a constructor that does not match.
        _logger.info(
          '  $featureName has no repository, so ${className}Bloc '
          'takes nothing yet.',
        );
      }
    } else {
      _logger.warn(
        '  Nothing was registered in ${patch.describeMissing} — register',
      );
      _logger.info(
        '  ${className}Bloc there yourself, or put back the '
        '`${InjectorUtils.anchor}`',
      );
      _logger.info('  comment.');
    }
    _logger.info('');
    return 0;
  }
}
