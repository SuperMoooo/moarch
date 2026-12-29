import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/templates/core/cache_templates.dart';
import 'package:moarch/src/templates/core/core_templates.dart';
import 'package:path/path.dart' as p;

import '../../api/api_client_reader.dart';
import '../../templates/stack_templates.dart';
import '../../utils/api_constants_utils.dart';
import '../../utils/checklist.dart';
import '../../utils/file_utils.dart';
import '../../utils/injector_utils.dart';
import '../../utils/project_declarations.dart';
import '../../utils/project_manifest.dart';
import '../../utils/project_paths.dart';
import '../../utils/pubspec_utils.dart';
import '../../utils/router_utils.dart';
import '../../utils/scaffold_catalog.dart';
import '../../utils/state_management.dart';
import '../../utils/string_utils.dart';
import '../../utils/widget_catalog.dart';

// Layer labels used in the checklist
const _kRemoteDatasource = 'Remote Datasource';
// Shown in place of the label above when the project has both backends, so
// the choice of which one this feature talks to is the user's.
const _kDioDatasource = 'Remote Datasource (Dio)';
const _kFirestoreDatasource = 'Remote Datasource (Firestore)';
const _kLocalDatasource = 'Local/Cache Datasource';
const _kRepository = 'Repository';
const _kView = 'View';

/// Creates the feature subcommand for scaffolding.
class CreateFeatureCommand extends Command<int> {
  /// CREATE FEATURE COMMAND
  CreateFeatureCommand({required Logger logger}) : _logger = logger {
    argParser
      ..addOption(
        'path',
        abbr: 'p',
        defaultsTo: 'lib',
        help: 'Path to the lib/ directory, or the project root holding it.',
      )
      ..addFlag(
        'all',
        abbr: 'a',
        negatable: false,
        help: 'Skip checklist and generate all layers.',
      )
      ..addOption(
        'tag',
        help:
            "The API spec's tag the feature's endpoints are under, when it is "
            'not the feature name (projects with `moarch api generate`).',
      );
  }

  final Logger _logger;

  @override
  String get name => 'feature';

  @override
  String get description =>
      'Scaffold a new feature with selectable Clean Architecture layers.';

  @override
  String get invocation => 'moarch create feature <name>';

  @override
  Future<int> run() async {
    try {
      return await _createFeature();
    } on FileSystemException catch (e) {
      // Only the checks before the first write can get here: the writing
      // phase catches its own failures and rolls back. Those checks read the
      // project's pubspec, routes and endpoints, and a file saved in another
      // encoding (UTF-16) cannot be decoded. Nothing has been written yet.
      // A decode failure carries no OS error; access denied and the like do,
      // and saving the file again would not help with those.
      final isNotUtf8 = e.osError == null;
      _logger.err(
        'Could not read ${e.path ?? 'a project file'} '
        '(${e.osError?.message ?? e.message}). Nothing was written.'
        '${isNotUtf8 ? ' Save it as UTF-8 text and run again.' : ''}',
      );
      return 1;
    }
  }

  /// Checks the name and the project, then scaffolds the feature.
  Future<int> _createFeature() async {
    _warnedUnrecorded = false;
    final rest = argResults?.rest ?? [];
    if (rest.isEmpty) {
      _logger.err(
        'Provide a feature name.\n  Usage: moarch create feature <name>',
      );
      return 1;
    }

    final nameProblem = StringUtils.featureNameProblem(rest.first);
    if (nameProblem != null) {
      _logger.err(nameProblem);
      return 1;
    }

    final featureName = StringUtils.toSnakeCase(rest.first);
    final className = StringUtils.toPascalCase(rest.first);
    final varName = StringUtils.toCamelCase(rest.first);
    final libPath = resolveLibPath(argResults?['path'] as String? ?? 'lib');
    final featurePath = p.join(libPath, 'features', featureName);
    final featureExists = Directory(featurePath).existsSync();

    // Which stack this project took, read off pubspec.yaml rather than asked:
    // a feature in a bloc project has to be a bloc, and the project already
    // knows which it is.
    final templates = StackTemplates(StateManagement.detect(libPath));
    // The layer's label follows the stack, so the checklist reads as what it
    // will actually generate.
    final holderItem = templates.holderChecklistItem;

    // ── Existing feature — offer tests only ───────────────────────────────────
    if (featureExists) {
      _logger.warn('Feature "$featureName" already exists at $featurePath');
      _logger.info('');

      // For existing features we need to know which layers exist
      // to generate the right tests — use the checklist for test selection
      final hasRemote = File(
        p.join(
          featurePath,
          'data',
          'datasources',
          '${featureName}_remote_datasource.dart',
        ),
      ).existsSync();
      final hasRepo = File(
        p.join(
          featurePath,
          'data',
          'repositories',
          '${featureName}_repository.dart',
        ),
      ).existsSync();
      final hasHolder = File(
        p.join(
          featurePath,
          'presentation',
          templates.holderDir,
          templates.holderFile(featureName),
        ),
      ).existsSync();

      final selected = <String>{
        if (hasRemote) _kRemoteDatasource,
        if (hasRepo) _kRepository,
        if (hasHolder) holderItem,
      };

      _printTree(
        featureName,
        className,
        selected,
        templates,
        holderItem,
        testsOnly: true,
      );
      _logger.info('Generate its tests with: moarch create tests $featureName');
      return 0;
    }

    // ── New feature ───────────────────────────────────────────────────────────

    // What this project talks to. The datasource is the one layer whose shape
    // depends on it: Dio and a REST path, or a Firestore collection.
    final context = ScaffoldContext.detect(p.dirname(p.absolute(libPath)));
    if (argResults!.wasParsed('tag') && !context.hasApiClient) {
      _logger.err(
        '--tag picks endpoints from the API client, and this project has '
        'none. Generate it first with: moarch api generate',
      );
      return 1;
    }
    final clash = ProjectDeclarations.read(libPath).clashProblem(
      [
        for (final suffix in [
          'View',
          'Skeleton',
          'State',
          if (templates.isBloc) ...['Page', 'Bloc', 'Event', 'Started'],
          if (!templates.isBloc) 'Notifier',
          'Repository',
          'RemoteDataSource',
          'LocalDataSource',
          'Model',
        ])
          '$className$suffix',
      ],
      name: rest.first,
      what: 'feature',
      // Another feature's model, or the API client's, is never imported
      // beside this one's.
      ignoring: (declared, file) =>
          declared == '${className}Model' &&
          (file.startsWith('features/') || file.startsWith('core/api/')),
    );
    if (clash != null) {
      _logger.err(clash);
      return 1;
    }

    final hasDio = context.hasDio;
    final hasFirestore = context.hasFirestore;
    // Both installed → the user picks per feature. Only one → that one. None
    // detected → Dio, which is what every project scaffolded so far used.
    final bothBackends = hasDio && hasFirestore;
    var useFirestore = hasFirestore && !hasDio;
    // The offline-first cache: a REST feature's local datasource is written
    // against it and asked for by default.
    final hasLocalCache = context.hasLocalCache;
    // A project with the cache and no backend is an offline app: its
    // features live in the local database, so the remote layer starts off.
    final offlineApp = hasLocalCache && !hasDio && !hasFirestore;
    // Neither Dio nor Firestore: a remote datasource would import a client
    // the project does not have, so it is not offered at all.
    final noBackend = !hasDio && !hasFirestore;

    // Layer checklist
    final skipChecklist = argResults?['all'] as bool? ?? false;

    late Set<String> selected;

    if (skipChecklist) {
      selected = {
        if (!noBackend) _kRemoteDatasource,
        _kLocalDatasource,
        _kRepository,
        holderItem,
        _kView,
      };
    }
    if (noBackend) {
      _logger.info(
        '  No backend in this project (neither dio nor cloud_firestore in '
        'pubspec.yaml), so no remote datasource is offered.',
      );
    }
    if (!skipChecklist) {
      try {
        selected = Checklist.prompt(
          title: '  Select layers for "$className":',
          items: [
            if (bothBackends) ...[
              const ChecklistItem(
                _kDioDatasource,
                defaultOn: true,
                description: 'Fetches data from an API via the Dio client.',
                excludes: {_kFirestoreDatasource},
              ),
              const ChecklistItem(
                _kFirestoreDatasource,
                defaultOn: false,
                description:
                    'Reads, writes and watches a Firestore collection.',
                excludes: {_kDioDatasource},
              ),
            ] else if (!noBackend)
              ChecklistItem(
                _kRemoteDatasource,
                defaultOn: !offlineApp,
                description: useFirestore
                    ? 'Reads, writes and watches a Firestore collection.'
                    : 'Fetches data from an API via the Dio client.',
              ),
            ChecklistItem(
              _kLocalDatasource,
              defaultOn: hasLocalCache || noBackend,
              description: offlineApp
                  ? 'Keeps the records in the local database; the screen '
                        'follows it.'
                  : hasLocalCache
                  ? 'Caches the API data in the local database; the screen '
                        'reads it offline (alone: the records live there).'
                  : 'Cache fallback used when there is no connectivity.',
            ),
            const ChecklistItem(
              _kRepository,
              defaultOn: true,
              description:
                  'The class the state holder calls, over the datasources.',
            ),
            ChecklistItem(
              holderItem,
              defaultOn: true,
              description: templates.isBloc
                  ? 'State, a sealed event family and the bloc handling them.'
                  : 'Riverpod state + notifier for this feature.',
            ),
            ChecklistItem(
              _kView,
              defaultOn: true,
              description:
                  'Basic Flutter view wired to the ${templates.holderLabel}.',
            ),
          ],
        );
      } on ChecklistCancelled {
        _logger.info('Cancelled — nothing was generated.');
        return 0;
      }
    }

    // Fold the backend-specific labels back into the canonical one, so
    // everything below only asks "is there a remote datasource?".
    if (selected.remove(_kFirestoreDatasource)) {
      selected.add(_kRemoteDatasource);
      useFirestore = true;
    }
    if (selected.remove(_kDioDatasource)) {
      selected.add(_kRemoteDatasource);
      useFirestore = false;
    }

    // The checklist is taken literally: a holder asked for without a
    // repository is generated without one — it loads nothing and says so in a
    // TODO — rather than pulling in a data layer that was declined.
    final hasRepository = selected.contains(_kRepository);
    // The cache with no remote datasource: the records live in the local
    // database, whatever backend the rest of the app talks to.
    final localOnly =
        hasLocalCache &&
        hasRepository &&
        selected.contains(_kLocalDatasource) &&
        !selected.contains(_kRemoteDatasource);
    if (localOnly) useFirestore = false;
    // Firestore keeps its own offline copy, so only a REST feature is cached,
    // and only one with a local datasource to cache into.
    final withCache = hasLocalCache && !useFirestore;
    final offlineFirst =
        withCache &&
        hasRepository &&
        selected.contains(_kRemoteDatasource) &&
        selected.contains(_kLocalDatasource);
    // With offline sync, the cached feature's writes are queued: the
    // datasource describes them, the repository applies and enqueues them.
    final synced = offlineFirst && context.hasSync;
    // Riverpod's live variant is built on the repository's `watchAll()`, so a
    // feature without one gets the plain state holder whatever the backend is.
    // A local-only feature follows the cache the way a cached one does.
    final followsCache = offlineFirst || localOnly;
    final liveQuery = (useFirestore || followsCache) && hasRepository;

    // A REST feature in a project with the API client is written over the
    // spec's tag: its endpoints, its API models. Offline-first features keep
    // the Dio datasource, since their queued writes are paths and bodies a
    // generated client cannot describe.
    final wantsApiClient =
        context.hasApiClient &&
        selected.contains(_kRemoteDatasource) &&
        !useFirestore;
    final tagName = argResults?['tag'] as String? ?? featureName;
    final apiTags = wantsApiClient && !offlineFirst
        ? ApiClientReader.read(context.projectRoot)
        : const <ApiTag>[];
    final apiTag = ApiClientReader.find(apiTags, tagName);

    // `init` declares home, splash and (with auth) login and register; a
    // feature by one of those names would get no route of its own, while
    // the router kept building init's screen.
    if (selected.contains(_kView)) {
      final screen = _screenFor(featureName, className, templates, selected);
      if (RouterUtils.isTakenByAnotherScreen(
        libPath,
        varName: varName,
        screen: screen.className,
        screenImport: screen.import,
      )) {
        _logger.err(
          'AppRoutes.$varName already exists and routes to another screen, '
          'so "$featureName" cannot name a feature with a view. Pick another '
          'name (${featureName}_feature, say).',
        );
        return 1;
      }
    }

    // The same for the endpoint: init declares `authAccount` as '/auth/me'
    // and `realtime` as '/ws', and reusing either would point the new
    // datasource at a path that is not this feature's.
    final declaresEndpoint =
        selected.contains(_kRemoteDatasource) &&
        !useFirestore &&
        apiTag == null;
    if (declaresEndpoint &&
        ApiConstantsUtils.isTakenByAnotherPath(
          libPath,
          featureName: featureName,
          varName: varName,
        )) {
      _logger.err(
        'ApiConstants.$varName already exists for another path or purpose, '
        'so "$featureName" cannot name a feature with a remote datasource. '
        'Pick another name (${featureName}_feature, say).',
      );
      return 1;
    }

    _logger.info('');
    _logger.info('🧱 Creating feature: $className');
    _logger.info('');

    // The model is what the datasources, the repository and the state share, so
    // it is skipped when no data layer was selected.
    final needsDataLayer =
        selected.contains(_kRemoteDatasource) ||
        selected.contains(_kLocalDatasource) ||
        selected.contains(_kRepository);
    // On the API client the model is the tag's API model, in lib/core/api/.
    final writesModel = needsDataLayer && apiTag == null;

    final progress = _logger.progress('Scaffolding');
    FileUtils.beginSession();

    var injectorPatch = InjectorPatchResult.none;
    var routePatch = RoutePatchResult.noRouter;
    var endpointPatch = EndpointPatchResult.noConstants;
    var databaseKeepsRecords = true;

    try {
      // Inside the try: a kept file that cannot be read stops the spinner
      // and is reported like any other failure.
      FileUtils.keepOriginal(_filesThisRunMayPatch(libPath));
      if (selected.contains(_kRemoteDatasource)) {
        // Every path lives in ApiConstants, so the endpoint goes there first
        // and the datasource names it. Firestore has a collection instead.
        // On the API client the paths live in the generated client.
        if (declaresEndpoint) {
          endpointPatch = await ApiConstantsUtils.register(
            libPath,
            featureName: featureName,
            varName: varName,
          );
        }
        await _writeRemoteDatasource(
          featurePath,
          featureName,
          className,
          varName,
          templates,
          useFirestore: useFirestore,
          withApiConstant: endpointPatch.declared,
          withSync: synced,
          apiTag: apiTag,
        );
        if (useFirestore) {
          // The datasource imports the Firebase wiring and the safe-call
          // wrapper. A project that took Firestore through `moarch init` has
          // both; one that added cloud_firestore by hand does not.
          await _ensureFirebaseFiles(libPath, context, templates);
        }
      }
      if (selected.contains(_kLocalDatasource)) {
        await _writeLocalDatasource(
          featurePath,
          featureName,
          className,
          varName,
          templates,
          withCache: withCache,
        );
      }
      if (selected.contains(_kRepository)) {
        await _writeRepository(
          featurePath,
          featureName,
          className,
          varName,
          templates,
          hasRemote: selected.contains(_kRemoteDatasource),
          hasLocal: selected.contains(_kLocalDatasource),
          useFirestore: useFirestore,
          offlineFirst: offlineFirst,
          localOnly: localOnly,
          withSync: synced,
          apiTag: apiTag,
        );
      }
      if (localOnly) {
        databaseKeepsRecords = await _keepLocalRecords(libPath);
      }
      if (writesModel) {
        await _writeModel(
          featurePath,
          featureName,
          className,
          templates,
          useFirestore: useFirestore,
        );
      }
      if (selected.contains(holderItem)) {
        await _writeState(
          featurePath,
          featureName,
          className,
          templates,
          useFirestore: liveQuery,
        );
        await _writeHolder(
          featurePath,
          featureName,
          className,
          varName,
          templates,
          useFirestore: liveQuery && !followsCache,
          offlineFirst: followsCache,
          localOnly: localOnly,
          hasRepository: hasRepository,
        );
        // Both stacks' state/holder depend on the shared runAction helper —
        // write it if the project doesn't have it yet (writeFile never
        // overwrites, so an older copy is only reported, below).
        if (templates.hasActionBase) {
          final actionBase = p.join(
            libPath,
            'core',
            'utils',
            templates.actionBaseFile,
          );
          await FileUtils.writeFile(actionBase, templates.actionBase());
        }
      }
      if (selected.contains(_kView)) {
        await _writeView(
          featurePath,
          featureName,
          className,
          varName,
          templates,
          hasHolder: selected.contains(holderItem),
          useFirestore: liveQuery,
          offlineFirst: followsCache,
          hasModel: writesModel,
        );
        if (selected.contains(holderItem)) {
          await _ensureViewWidgets(libPath);
        }
      }

      // The feature's dependencies go in the one file that holds them, the
      // same way `init` patches gradle and the manifest. The bloc is part of
      // that on bloc; the Riverpod notifier is not — it stays behind its
      // provider and reads the locator from there, so there is nothing to
      // register for it.
      final hasBloc = templates.isBloc && selected.contains(holderItem);
      injectorPatch = await InjectorUtils.register(
        libPath,
        className: className,
        registrations: InjectorUtils.registrationsFor(
          featureName: featureName,
          className: className,
          hasRemote: selected.contains(_kRemoteDatasource),
          hasLocal: selected.contains(_kLocalDatasource),
          hasRepository: selected.contains(_kRepository),
          hasBloc: hasBloc,
          useFirestore: useFirestore,
          withLocalCache: withCache,
          withSync: synced,
          apiClientGetter: apiTag?.getter,
        ),
      );

      // A screen nothing navigates to is not reachable, so the view gets its
      // route the same way the data layer gets its registrations. On bloc it
      // is the page, which creates the bloc — closing the route closes it.
      if (selected.contains(_kView)) {
        final screen = _screenFor(featureName, className, templates, selected);
        routePatch = await RouterUtils.register(
          libPath,
          featureName: featureName,
          varName: varName,
          screen: screen.className,
          screenImport: screen.import,
        );
      }

      progress.complete('Feature scaffolded');
    } catch (e) {
      progress.fail('Failed: $e');
      FileUtils.rollback();
      _logger.info('  Rolled back partially generated files.');
      return 1;
    }

    _printTree(
      featureName,
      className,
      selected,
      templates,
      holderItem,
      withModel: writesModel,
    );
    _reportApiClient(
      apiTag: apiTag,
      apiTags: apiTags,
      tagName: tagName,
      wantsApiClient: wantsApiClient,
      offlineFirst: offlineFirst,
    );
    if (useFirestore && selected.contains(_kRemoteDatasource)) {
      _logger.info(
        '  Firestore-backed — point `collectionPath` in ${featureName}_remote_datasource.dart',
      );
      _logger.info('  at your collection, and check your security rules.');
      _logger.info('');
    }
    if (localOnly) {
      _logger.info(
        '  Local-only — the repository reads and writes the local database;',
      );
      _logger.info(
        templates.isBloc
            ? '  the bloc loads it through fetchAll(). No API is involved.'
            : '  the screen follows it. No API is involved.',
      );
      if (!databaseKeepsRecords) {
        _logger.warn(
          '  lib/core/database/app_database.dart was edited, so it still '
          'drops every',
        );
        _logger.info(
          "  table on upgrade — and this feature's records with it. "
          '`moarch update',
        );
        _logger.info(
          '  app-database --diff` shows the migration that keeps them.',
        );
      }
      _logger.info('');
    }
    if (offlineFirst) {
      _logger.info(
        '  Offline-first — the repository saves what fetchAll() gets to the '
        'local',
      );
      _logger.info('  cache, and answers from it when there is no connection.');
      if (synced) {
        _logger.info(
          '  Synced — create/update/delete change the cache now and are '
          'queued;',
        );
        _logger.info(
          '  point the SyncRequests in the remote datasource at your API.',
        );
      }
      _logger.info('');
    }
    // Nothing was asked for that the locator holds, so nothing was expected
    // of it either. A bloc counts: it is registered there too.
    final needsInjector =
        selected.contains(_kRemoteDatasource) ||
        selected.contains(_kLocalDatasource) ||
        selected.contains(_kRepository) ||
        (templates.isBloc && selected.contains(holderItem));
    if (needsInjector) {
      if (injectorPatch.complete) {
        _logger.info('  Registered in ${injectorPatch.describeWritten}.');
      } else {
        // Either a module is not there, or its anchor comment was removed.
        // Both leave that half of the feature unresolvable, and neither is
        // guessable from the error the app throws at runtime. A feature can
        // land half-registered — name the half that did, so the warning is
        // about what is actually missing.
        if (injectorPatch.written.isNotEmpty) {
          _logger.info('  Registered in ${injectorPatch.describeWritten}.');
        }
        _logger.warn(
          '  Nothing was registered in ${injectorPatch.describeMissing} —',
        );
        _logger.info('  add what belongs there yourself, or put back the');
        _logger.info('  `${InjectorUtils.anchor}` comment.');
      }
      _logger.info('');
    }
    switch (endpointPatch) {
      case EndpointPatchResult.added:
      case EndpointPatchResult.alreadyThere:
        _logger.info(
          '  Endpoint: ApiConstants.$varName → '
          '${ApiConstantsUtils.pathFor(featureName)} (lib/core/constants/).',
        );
        _logger.info('');
      case EndpointPatchResult.missingAnchor:
        _logger.warn(
          '  api_constants.dart has no `${ApiConstantsUtils.anchor}` comment, '
          'so the',
        );
        _logger.info(
          '  datasource calls ${ApiConstantsUtils.pathFor(featureName)} inline. '
          'Move it into ApiConstants:',
        );
        _logger.info(ApiConstantsUtils.endpointConstant(featureName, varName));
        _logger.info('');
      case EndpointPatchResult.noConstants:
        break;
    }
    switch (routePatch) {
      case RoutePatchResult.added:
      case RoutePatchResult.alreadyThere:
        _logger.info(
          '  Route: AppRoutes.$varName → ${RouterUtils.pathFor(featureName)} '
          '(lib/config/router/).',
        );
        _logger.info('');
      case RoutePatchResult.missingAnchor:
        final screen = _screenFor(featureName, className, templates, selected);
        _logger.warn(
          '  No route was added — app_routes.dart or app_router.dart has no',
        );
        _logger.info(
          '  `${RouterUtils.anchor}` comment. Add it yourself: in AppRoutes,',
        );
        _logger.info('  ${RouterUtils.routeConstant(featureName, varName)}');
        _logger.info("  and in the router's routes list:");
        _logger.info(RouterUtils.goRoute(varName, screen.className, '    '));
        _logger.info('');
      case RoutePatchResult.noRouter:
        break;
    }
    // Tests are generated from the code, so they come once the TODOs above
    // have real methods — generating them now would test the placeholders.
    _logger.info('Once it has real methods, generate its tests with:');
    _logger.info('  moarch create tests $featureName');
    return 0;
  }

  /// Says what the API client gave the feature, or why it did not.
  void _reportApiClient({
    required ApiTag? apiTag,
    required List<ApiTag> apiTags,
    required String tagName,
    required bool wantsApiClient,
    required bool offlineFirst,
  }) {
    if (!wantsApiClient) return;
    if (apiTag != null) {
      final list = apiTag.listOperation;
      _logger.info(
        '  API client — ${apiTag.operations.length} endpoint(s) of the '
        '`${apiTag.getter}` tag in the datasource, through '
        '${apiTag.clientClass}.',
      );
      _logger.info(
        list == null
            ? '  The tag has no list endpoint without arguments: fill in '
                  'fetchAll() in the repository.'
            : '  fetchAll() loads `${list.name}` '
                  '(List<${list.listElementType}>).',
      );
      _logger.info('');
      return;
    }
    if (offlineFirst) {
      _logger.info(
        '  Offline-first — the datasource uses Dio, not the API client: its',
      );
      _logger.info(
        '  queued writes are paths and bodies a generated client cannot '
        'describe.',
      );
      _logger.info('');
      return;
    }
    if (apiTags.isEmpty) {
      _logger.warn(
        '  The API client has not been generated yet, so the datasource uses '
        'Dio.',
      );
      _logger.info('  Run `moarch api generate`, then create the feature.');
    } else {
      _logger.warn(
        '  No `$tagName` tag in the API client, so the datasource uses Dio.',
      );
      _logger.info(
        '  Tags: ${apiTags.map((tag) => tag.getter).join(', ')} — pass one '
        'with --tag.',
      );
    }
    _logger.info('');
  }

  /// The widget a feature's route builds, and its import from
  /// `lib/config/router/`: the page where the stack has one (it provides the
  /// bloc), the view otherwise.
  ({String className, String import}) _screenFor(
    String name,
    String cls,
    StackTemplates templates,
    Set<String> selected,
  ) {
    final hasPage =
        templates.hasPage && selected.contains(templates.holderChecklistItem);
    return hasPage
        ? (
            className: '${cls}Page',
            import:
                '../../features/$name/presentation/pages/${templates.pageFile(name)}',
          )
        : (
            className: '${cls}View',
            import: '../../features/$name/presentation/views/${name}_view.dart',
          );
  }

  // ── Writers ─────────────────────────────────────────────────────────────────

  /// Writes the kit widgets the generated view imports — `AppStatusView` on
  /// bloc, `AppAsyncView` and the action listener on Riverpod — along with
  /// everything they import in turn.
  ///
  /// A no-op where they are all there ([FileUtils.writeFile] never
  /// overwrites); a project that deleted one gets it back.
  Future<void> _ensureViewWidgets(String libPath) async {
    final projectRoot = p.dirname(p.absolute(libPath));
    // Read off the project, so these come out for the stack the view uses.
    final variants = WidgetVariants.detect(libPath);
    final specs = WidgetCatalog.resolve(
      // A bloc view draws its shells through AppStatusView and reports its
      // one-shot messages from BlocConsumer's own listener, so it needs the
      // toast directly; `deps` pulls in the error and empty screens under it.
      variants.hasBloc
          ? ['status-view', 'toast']
          : ['async-view', 'action-listener'],
      stateManagement: variants.stateManagement,
    );
    final manifest = ProjectManifest.loadOrCreate(projectRoot);

    var wroteAny = false;
    final packages = <String>{};

    for (final spec in specs) {
      final content = WidgetCatalog.sourceFor(spec, variants);
      final path = spec.pathIn(libPath);
      final wrote = await FileUtils.writeFile(path, content);
      if (!wrote) continue;
      // Recorded so `moarch update` can tell a file it wrote from one the user
      // has since edited. A file that was already there is left unrecorded:
      // its content is the user's, not ours to vouch for.
      manifest.record(projectRoot, path, content);
      packages.addAll(spec.packages);
      wroteAny = true;
    }

    if (!wroteAny) return;
    if (packages.isNotEmpty) {
      await PubspecUtils.ensureDependencies(
        projectRoot,
        dependencies: packages.toList(),
      );
    }
    await _saveManifest(manifest, projectRoot);
  }

  /// Writes the Firebase files the Firestore datasource imports, for a project
  /// that has cloud_firestore but was never scaffolded with it.
  ///
  /// Mirrors [_ensureViewWidgets]: [FileUtils.writeFile] never overwrites, so
  /// a project that already has them is left exactly as it is.
  Future<void> _ensureFirebaseFiles(
    String libPath,
    ScaffoldContext context,
    StackTemplates templates,
  ) async {
    final projectRoot = p.dirname(p.absolute(libPath));
    final manifest = ProjectManifest.loadOrCreate(projectRoot);

    final files = <String, String>{
      p.join(
        libPath,
        'config',
        'firebase',
        'firebase_providers.dart',
      ): templates.firebaseProviders(
        hasAuth: context.hasFirebaseAuth,
        hasDb: true,
      ),
      p.join(libPath, 'core', 'network', 'safe_firebase_call.dart'):
          CoreTemplates.safeFirebaseCall(withAuth: context.hasFirebaseAuth),
    };

    var wroteAny = false;
    for (final entry in files.entries) {
      if (!await FileUtils.writeFile(entry.key, entry.value)) continue;
      // Recorded so `moarch update` can tell a file it wrote from one the
      // user has since edited.
      manifest.record(projectRoot, entry.key, entry.value);
      wroteAny = true;
    }

    if (wroteAny) await _saveManifest(manifest, projectRoot);
  }

  /// The project files a feature edits rather than creates, so a failed run
  /// can put them back ([FileUtils.keepOriginal]): the endpoint, the
  /// locator modules, the routes, `AppDatabase`, the packages and the
  /// manifest.
  static List<String> _filesThisRunMayPatch(String libPath) {
    final root = p.dirname(p.absolute(libPath));
    return [
      ApiConstantsUtils.fileFor(libPath),
      InjectorUtils.fileFor(libPath),
      InjectorUtils.dataFileFor(libPath),
      InjectorUtils.presentationFileFor(libPath),
      RouterUtils.routesFileFor(libPath),
      RouterUtils.routerFileFor(libPath),
      ScaffoldContext.detect(
        root,
      ).resolve('lib/core/database/app_database.dart'),
      p.join(root, 'pubspec.yaml'),
      p.join(root, ProjectManifest.fileName),
    ];
  }

  /// Whether this run already said the manifest could not be read.
  bool _warnedUnrecorded = false;

  /// Saves [manifest], saying once per run when an unreadable manifest was
  /// left as it is: three steps of a feature may each save it.
  Future<void> _saveManifest(ProjectManifest manifest, String root) async {
    if (await manifest.save(root) || _warnedUnrecorded) return;
    _warnedUnrecorded = true;
    _logger.warn(ProjectManifest.unrecordedWarning(root));
  }

  /// A local-only feature's records exist nowhere else, so `AppDatabase`
  /// must stop rebuilding its tables on upgrade. Rewritten while it is still
  /// what moarch wrote; false when it was edited and still rebuilds.
  Future<bool> _keepLocalRecords(String libPath) async {
    final root = p.dirname(p.absolute(libPath));
    final context = ScaffoldContext.detect(root);
    final path = context.resolve('lib/core/database/app_database.dart');
    final file = File(path);
    if (!file.existsSync()) return true;
    final current = file.readAsStringSync().replaceAll('\r\n', '\n');
    // Already keeps them (an offline app, or an earlier local feature).
    if (current.contains('_tableExists')) return true;
    String render({required bool keepRecords}) => CacheTemplates.appDatabase(
      withSync: context.hasSync,
      featureTables: context.featureTables,
      schemaVersion: context.databaseSchemaVersion,
      encrypted: context.hasEncryptedDatabase,
      keepRecords: keepRecords,
    );
    final manifest = ProjectManifest.loadOrCreate(root);
    final recorded = manifest.recordedHash(root, path);
    final untouched =
        current == render(keepRecords: false) ||
        (recorded != null && recorded == ProjectManifest.hashContent(current));
    if (!untouched) return false;
    final next = render(keepRecords: true);
    await FileUtils.writeFile(path, next, overwriteWhen: (_) => true);
    manifest.record(root, path, next);
    await _saveManifest(manifest, root);
    return true;
  }

  Future<void> _writeRemoteDatasource(
    String fp,
    String name,
    String cls,
    String varName,
    StackTemplates templates, {
    bool useFirestore = false,
    bool withApiConstant = false,
    bool withSync = false,
    ApiTag? apiTag,
  }) async {
    await FileUtils.writeDartFile(
      p.join(fp, 'data', 'datasources', '${name}_remote_datasource.dart'),
      templates.featureRemoteDatasource(
        name,
        cls,
        varName,
        useFirestore: useFirestore,
        withApiConstant: withApiConstant,
        withSync: withSync,
        apiTag: apiTag,
      ),
    );
  }

  Future<void> _writeLocalDatasource(
    String fp,
    String name,
    String cls,
    String varName,
    StackTemplates templates, {
    bool withCache = false,
  }) async {
    await FileUtils.writeDartFile(
      p.join(fp, 'data', 'datasources', '${name}_local_datasource.dart'),
      templates.featureLocalDatasource(
        name,
        cls,
        varName,
        withCache: withCache,
      ),
    );
  }

  Future<void> _writeRepository(
    String fp,
    String name,
    String cls,
    String varName,
    StackTemplates templates, {
    required bool hasRemote,
    required bool hasLocal,
    bool useFirestore = false,
    bool offlineFirst = false,
    bool localOnly = false,
    bool withSync = false,
    ApiTag? apiTag,
  }) async {
    await FileUtils.writeDartFile(
      p.join(fp, 'data', 'repositories', '${name}_repository.dart'),
      templates.featureRepository(
        name,
        cls,
        varName,
        hasRemote: hasRemote,
        hasLocal: hasLocal,
        useFirestore: useFirestore,
        offlineFirst: offlineFirst,
        localOnly: localOnly,
        withSync: withSync,
        apiTag: apiTag,
      ),
    );
  }

  Future<void> _writeModel(
    String fp,
    String name,
    String cls,
    StackTemplates templates, {
    bool useFirestore = false,
  }) async {
    await FileUtils.writeDartFile(
      p.join(fp, 'data', 'models', '${name}_model.dart'),
      templates.featureModel(name, cls, useFirestore: useFirestore),
    );
  }

  Future<void> _writeState(
    String fp,
    String name,
    String cls,
    StackTemplates templates, {
    bool useFirestore = false,
  }) async {
    await FileUtils.writeDartFile(
      p.join(fp, 'presentation', templates.stateDir, '${name}_state.dart'),
      templates.featureState(name, cls, useFirestore: useFirestore),
    );
  }

  /// The state holder, plus the event family when the stack has one.
  Future<void> _writeHolder(
    String fp,
    String name,
    String cls,
    String varName,
    StackTemplates templates, {
    bool useFirestore = false,
    bool offlineFirst = false,
    bool localOnly = false,
    bool hasRepository = true,
  }) async {
    final eventFile = templates.eventFile(name);
    if (eventFile != null) {
      await FileUtils.writeDartFile(
        p.join(fp, 'presentation', templates.holderDir, eventFile),
        templates.featureEvent(name, cls),
      );
    }
    await FileUtils.writeDartFile(
      p.join(
        fp,
        'presentation',
        templates.holderDir,
        templates.holderFile(name),
      ),
      templates.featureHolder(
        name,
        cls,
        varName,
        useFirestore: useFirestore,
        offlineFirst: offlineFirst,
        localOnly: localOnly,
        hasRepository: hasRepository,
      ),
    );
  }

  /// The screen, plus the page that provides its state holder where the stack
  /// has one — without a holder there is nothing to provide.
  Future<void> _writeView(
    String fp,
    String name,
    String cls,
    String varName,
    StackTemplates templates, {
    required bool hasHolder,
    bool useFirestore = false,
    bool offlineFirst = false,
    bool hasModel = true,
  }) async {
    await FileUtils.writeDartFile(
      p.join(fp, 'presentation', 'views', '${name}_view.dart'),
      templates.featureView(
        name,
        cls,
        varName,
        hasHolder: hasHolder,
        useFirestore: useFirestore,
        offlineFirst: offlineFirst,
      ),
    );
    // Only a view with a holder draws a loading state.
    if (hasHolder) {
      await FileUtils.writeDartFile(
        p.join(fp, 'presentation', 'widgets', '${name}_skeleton.dart'),
        templates.featureSkeleton(name, cls, withModel: hasModel),
      );
    }
    if (hasHolder && templates.hasPage) {
      await FileUtils.writeDartFile(
        p.join(fp, 'presentation', 'pages', templates.pageFile(name)),
        templates.featurePage(name, cls),
      );
    }
  }

  // ── Tree summary ─────────────────────────────────────────────────────────────

  void _printTree(
    String name,
    String cls,
    Set<String> selected,
    StackTemplates templates,
    String holderItem, {
    bool testsOnly = false,
    bool withModel = true,
  }) {
    _logger.success('');

    void line(String s) => _logger.info('  $s');

    final hasDataLayer =
        selected.contains(_kRemoteDatasource) ||
        selected.contains(_kLocalDatasource) ||
        selected.contains(_kRepository);

    if (!testsOnly) {
      if (hasDataLayer) {
        line('data/');
        if (selected.contains(_kRemoteDatasource)) {
          line('├── datasources/${name}_remote_datasource.dart');
        }
        if (selected.contains(_kLocalDatasource)) {
          line('├── datasources/${name}_local_datasource.dart');
        }
        if (withModel) line('├── models/${name}_model.dart');
        if (selected.contains(_kRepository)) {
          line('└── repositories/${name}_repository.dart');
        }
      }

      final hasHolder = selected.contains(holderItem);
      final eventFile = templates.eventFile(name);
      final presentation = <String>[
        if (hasHolder) ...[
          '${templates.stateDir}/${name}_state.dart',
          if (eventFile != null) '${templates.holderDir}/$eventFile',
          '${templates.holderDir}/${templates.holderFile(name)}',
        ],
        if (selected.contains(_kView)) ...[
          // The page only exists where there is a holder for it to provide.
          if (hasHolder && templates.hasPage)
            'pages/${templates.pageFile(name)}',
          'views/${name}_view.dart',
          if (hasHolder) 'widgets/${name}_skeleton.dart',
        ],
      ];

      line('presentation/');
      for (var i = 0; i < presentation.length; i++) {
        final connector = i == presentation.length - 1 ? '└──' : '├──';
        line('$connector ${presentation[i]}');
      }
      line('');
    }

    _logger.info('');
  }
}
