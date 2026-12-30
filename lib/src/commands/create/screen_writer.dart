import 'package:path/path.dart' as p;

import '../../templates/stack_templates.dart';
import '../../utils/file_utils.dart';
import '../../utils/manifest_saver.dart';
import '../../utils/project_manifest.dart';
import '../../utils/pubspec_utils.dart';
import '../../utils/screen_names.dart';
import '../../utils/widget_catalog.dart';

/// Writes one screen's folder: its state, its notifier or bloc, and its view.
class ScreenWriter {
  /// Writes [screen] into the project whose lib/ is [libPath].
  const ScreenWriter({
    required this.libPath,
    required this.templates,
    required this.screen,
    required this.manifests,
  });

  /// The project's lib/ folder.
  final String libPath;

  /// The project's stack.
  final StackTemplates templates;

  /// The screen being written.
  final ScreenNames screen;

  /// Records the kit widgets a view needed.
  final ManifestSaver manifests;

  String get _folder => p.join(
    libPath,
    'features',
    screen.feature,
    'presentation',
    screen.folder,
  );

  /// The classes the screen declares, which the project must not have yet.
  static List<String> classNames(StackTemplates templates, String className) =>
      [
        for (final suffix in [
          'View',
          'Skeleton',
          ...holderSuffixes(templates),
          if (templates.hasPage) 'Page',
        ])
          '$className$suffix',
      ];

  /// The suffixes of the classes a notifier or bloc comes with.
  static List<String> holderSuffixes(StackTemplates templates) =>
      templates.isBloc
      ? const ['State', 'Bloc', 'Event', 'Started']
      : const ['State', 'Notifier'];

  /// The widget the screen's route builds, and its import from the feature's
  /// `presentation/`: the page where the stack has one, else the view.
  ({String className, String import}) routeTarget({required bool hasHolder}) {
    return templates.hasPage && hasHolder
        ? (
            className: '${screen.className}Page',
            import: '${screen.folder}/${templates.pageFile(screen.file)}',
          )
        : (
            className: '${screen.className}View',
            import: '${screen.folder}/${screen.file}_view.dart',
          );
  }

  /// The paths written, relative to `presentation/`.
  List<String> files({required bool hasHolder, required bool hasView}) {
    final event = templates.eventFile(screen.file);
    return [
      if (hasHolder) ...[
        '${screen.folder}/${screen.file}_state.dart',
        if (event != null) '${screen.folder}/$event',
        '${screen.folder}/${templates.holderFile(screen.file)}',
      ],
      if (hasView) ...[
        if (hasHolder && templates.hasPage)
          '${screen.folder}/${templates.pageFile(screen.file)}',
        '${screen.folder}/${screen.file}_view.dart',
        if (hasHolder) '${screen.folder}/widgets/${screen.file}_skeleton.dart',
      ],
    ];
  }

  /// Writes the state and the notifier or bloc, and the action base they use
  /// when the project lacks it.
  ///
  /// [hasItems] puts the feature's records on the state; [useFirestore],
  /// [offlineFirst] and [localOnly] say where the holder follows them from.
  Future<void> writeHolder({
    required bool hasRepository,
    bool hasItems = false,
    bool useFirestore = false,
    bool offlineFirst = false,
    bool localOnly = false,
  }) async {
    await FileUtils.writeDartFile(
      p.join(_folder, '${screen.file}_state.dart'),
      templates.featureState(screen, useFirestore: hasItems),
    );
    final eventFile = templates.eventFile(screen.file);
    if (eventFile != null) {
      await FileUtils.writeDartFile(
        p.join(_folder, eventFile),
        templates.featureEvent(screen),
      );
    }
    await FileUtils.writeDartFile(
      p.join(_folder, templates.holderFile(screen.file)),
      templates.featureHolder(
        screen,
        useFirestore: useFirestore,
        offlineFirst: offlineFirst,
        localOnly: localOnly,
        hasRepository: hasRepository,
      ),
    );
    if (templates.hasActionBase) {
      await FileUtils.writeFile(
        p.join(libPath, 'core', 'utils', templates.actionBaseFile),
        templates.actionBase(),
      );
    }
  }

  /// Writes the view, plus its skeleton, page and kit widgets when it has a
  /// notifier or bloc to follow.
  Future<void> writeView({
    required bool hasHolder,
    bool hasItems = false,
    bool offlineFirst = false,
    bool hasModel = false,
  }) async {
    await FileUtils.writeDartFile(
      p.join(_folder, '${screen.file}_view.dart'),
      templates.featureView(
        screen,
        hasHolder: hasHolder,
        useFirestore: hasItems,
        offlineFirst: offlineFirst,
      ),
    );
    if (!hasHolder) return;
    await FileUtils.writeDartFile(
      p.join(_folder, 'widgets', '${screen.file}_skeleton.dart'),
      templates.featureSkeleton(screen, withModel: hasModel),
    );
    if (templates.hasPage) {
      await FileUtils.writeDartFile(
        p.join(_folder, templates.pageFile(screen.file)),
        templates.featurePage(screen),
      );
    }
    await _ensureViewWidgets();
  }

  /// Writes the kit widgets the generated view imports, and what they import,
  /// where the project lacks them.
  Future<void> _ensureViewWidgets() async {
    final projectRoot = p.dirname(p.absolute(libPath));
    final variants = WidgetVariants.detect(libPath);
    final specs = WidgetCatalog.resolve(
      variants.hasBloc
          ? ['status-view', 'toast']
          : ['async-view', 'action-listener'],
      stateManagement: variants.stateManagement,
    );
    final manifest = ProjectManifest.loadOrCreate(projectRoot);

    var hasWritten = false;
    final packages = <String>{};
    for (final spec in specs) {
      final content = WidgetCatalog.sourceFor(spec, variants);
      final path = spec.pathIn(libPath);
      if (!await FileUtils.writeFile(path, content)) continue;
      manifest.record(projectRoot, path, content);
      packages.addAll(spec.packages);
      hasWritten = true;
    }

    if (!hasWritten) return;
    if (packages.isNotEmpty) {
      await PubspecUtils.ensureDependencies(
        projectRoot,
        dependencies: packages.toList(),
      );
    }
    await manifests.save(manifest, projectRoot);
  }
}
