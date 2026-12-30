import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../../templates/stack_templates.dart';
import '../../utils/file_utils.dart';
import '../../utils/injector_utils.dart';
import '../../utils/manifest_saver.dart';
import '../../utils/project_declarations.dart';
import '../../utils/project_manifest.dart';
import '../../utils/project_paths.dart';
import '../../utils/router_utils.dart';
import '../../utils/screen_names.dart';
import '../../utils/state_management.dart';
import '../../utils/string_utils.dart';
import 'screen_writer.dart';

/// Adds a screen to a feature: a folder under `presentation/` with its view,
/// its state and its notifier or bloc, registered and routed.
class CreateScreenCommand extends Command<int> {
  /// Creates the screen generator command.
  CreateScreenCommand({required Logger logger}) : _logger = logger {
    argParser.addOption(
      'path',
      abbr: 'p',
      defaultsTo: 'lib',
      help: 'Path to the lib/ directory, or the project root holding it.',
    );
  }

  final Logger _logger;

  @override
  String get name => 'screen';

  @override
  String get description =>
      'Add a screen to an existing feature: view, state and notifier or bloc.';

  @override
  String get invocation => 'moarch create screen <feature> <name>';

  @override
  Future<int> run() async {
    final rest = argResults?.rest ?? const <String>[];
    if (rest.length < 2) {
      _logger.err(
        'Provide a feature and a screen name.\n'
        '  Usage: moarch create screen <feature> <name>',
      );
      return 1;
    }

    final libPath = resolveLibPath(argResults?['path'] as String? ?? 'lib');
    final templates = StackTemplates(StateManagement.detect(libPath));
    final screen = ScreenNames(feature: rest[0], screen: rest[1]);
    final writer = ScreenWriter(
      libPath: libPath,
      templates: templates,
      screen: screen,
      manifests: ManifestSaver(logger: _logger),
    );
    final target = writer.routeTarget(hasHolder: true);

    final problem = _problemWith(rest, libPath, templates, screen, target);
    if (problem != null) {
      _logger.err(problem);
      return 1;
    }

    _logger.info('');
    _logger.info('🧱 Creating screen: ${screen.className}');
    _logger.info('');

    final path = RouterUtils.pathFor([screen.feature, screen.folder]);
    final hasRepository = File(
      p.join(
        libPath,
        'features',
        screen.feature,
        'data',
        'repositories',
        '${screen.feature}_repository.dart',
      ),
    ).existsSync();
    final progress = _logger.progress('Scaffolding');
    FileUtils.beginSession();

    var blocPatch = InjectorPatchResult.none;
    var routePatch = RoutePatchResult.noRouter;
    try {
      FileUtils.keepOriginal([
        InjectorUtils.fileFor(libPath),
        InjectorUtils.presentationFileFor(libPath),
        RouterUtils.routesFileFor(libPath),
        RouterUtils.routerFileFor(libPath),
        RouterUtils.featureRoutesFileFor(libPath, screen.feature),
        p.join(p.dirname(p.absolute(libPath)), 'pubspec.yaml'),
        p.join(p.dirname(p.absolute(libPath)), ProjectManifest.fileName),
      ]);
      await writer.writeHolder(hasRepository: hasRepository);
      await writer.writeView(hasHolder: true);
      if (templates.isBloc) {
        blocPatch = await _registerBloc(libPath, screen, hasRepository);
      }
      routePatch = await RouterUtils.register(
        libPath,
        feature: screen.feature,
        path: path,
        varName: screen.varName,
        screen: target.className,
        screenImport: target.import,
      );
      progress.complete('Screen scaffolded');
    } catch (e) {
      progress.fail('Failed: $e');
      FileUtils.rollback();
      _logger.info('  Rolled back partially generated files.');
      return 1;
    }

    _report(
      writer,
      templates,
      path: path,
      routed: target.className,
      blocPatch: blocPatch,
      routePatch: routePatch,
    );
    return 0;
  }

  /// Why the screen cannot be created, checked before the first write.
  String? _problemWith(
    List<String> typed,
    String libPath,
    StackTemplates templates,
    ScreenNames screen,
    ({String className, String import}) target,
  ) {
    final nameProblem =
        StringUtils.featureNameProblem(typed[0]) ??
        StringUtils.screenNameProblem(typed[0], typed[1]);
    if (nameProblem != null) return nameProblem;

    final featurePath = p.join(libPath, 'features', screen.feature);
    if (!Directory(featurePath).existsSync()) {
      return 'No feature at $featurePath.\n'
          '  Create it first: moarch create feature ${screen.feature}';
    }
    if (Directory(
      p.join(featurePath, 'presentation', screen.folder),
    ).existsSync()) {
      return '${screen.feature} already has presentation/${screen.folder}/.';
    }
    final clash = ProjectDeclarations.read(libPath).clashProblem(
      ScreenWriter.classNames(templates, screen.className),
      name: typed[1],
      what: 'screen',
    );
    if (clash != null) return clash;
    if (RouterUtils.isTakenByAnotherScreen(
      libPath,
      feature: screen.feature,
      path: RouterUtils.pathFor([screen.feature, screen.folder]),
      varName: screen.varName,
      screen: target.className,
      screenImport: target.import,
    )) {
      return 'AppRoutes.${screen.varName} already exists and routes to '
          'another screen. Pick another name.';
    }
    return null;
  }

  Future<InjectorPatchResult> _registerBloc(
    String libPath,
    ScreenNames screen,
    bool hasRepository,
  ) => InjectorUtils.register(
    libPath,
    className: screen.className,
    registrations: InjectorUtils.registrationsFor(
      featureName: screen.feature,
      className: screen.className,
      hasRemote: false,
      hasLocal: false,
      hasRepository: false,
      hasBloc: true,
      useFirestore: false,
      blocRepositoryClass: hasRepository ? screen.featureClass : null,
      blocFileName: screen.file,
      screenFolder: screen.folder,
    ),
  );

  void _report(
    ScreenWriter writer,
    StackTemplates templates, {
    required String path,
    required String routed,
    required InjectorPatchResult blocPatch,
    required RoutePatchResult routePatch,
  }) {
    final screen = writer.screen;
    _logger.success('');
    _logger.info('  features/${screen.feature}/presentation/');
    final files = writer.files(hasHolder: true, hasView: true);
    for (final file in files) {
      _logger.info('  ${file == files.last ? '└──' : '├──'} $file');
    }
    _logger.info('');
    if (templates.isBloc) {
      if (blocPatch.complete) {
        _logger.info('  Registered in ${blocPatch.describeWritten}.');
      } else {
        _logger.warn(
          '  ${screen.className}Bloc was not registered in '
          '${blocPatch.describeMissing}: register it',
        );
        _logger.info(
          '  yourself, or put back the `${InjectorUtils.anchor}` comment.',
        );
      }
    }
    switch (routePatch) {
      case RoutePatchResult.added:
      case RoutePatchResult.alreadyThere:
        _logger.info(
          '  Route: AppRoutes.${screen.varName} → $path '
          '(${screen.feature}_routes.dart)',
        );
      case RoutePatchResult.missingAnchor:
        _logger.warn(
          '  No route was added: a router file has no `${RouterUtils.anchor}` '
          'comment.',
        );
        final steps = RouterUtils.manualSteps(
          feature: screen.feature,
          path: path,
          varName: screen.varName,
          screen: routed,
        );
        for (final step in steps) {
          _logger.info('  $step');
        }
      case RoutePatchResult.noRouter:
        break;
    }
    _logger.info('');
  }
}
