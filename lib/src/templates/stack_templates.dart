import '../api/api_client_reader.dart';
import '../utils/service_options.dart';
import '../utils/state_management.dart';
import 'bloc/app_templates.dart' as bloc;
import 'bloc/async_templates.dart' as bloc;
import 'config/config_templates.dart';
import 'config/injector_templates.dart';
import 'core/api_client_templates.dart';
import 'core/cache_templates.dart';
import 'core/core_templates.dart';
import 'misc/skeleton_templates.dart';
import 'bloc/auth_templates.dart' as bloc;
import 'bloc/feature_templates.dart' as bloc;
import 'bloc/firebase_auth_templates.dart' as bloc;
import 'bloc/maintenance_templates.dart' as bloc;
import 'bloc/offline_templates.dart' as bloc;
import 'bloc/paging_templates.dart' as bloc;
import 'bloc/scope_templates.dart';
import 'bloc/update_gate_templates.dart' as bloc;
import 'riverpod/app_templates.dart' as riverpod;
import 'riverpod/async_templates.dart' as riverpod;
import 'riverpod/auth_templates.dart' as riverpod;
import 'riverpod/feature_templates.dart' as riverpod;
import 'riverpod/firebase_auth_templates.dart' as riverpod;
import 'riverpod/maintenance_templates.dart' as riverpod;
import 'riverpod/offline_templates.dart' as riverpod;
import 'riverpod/paging_templates.dart' as riverpod;
import 'riverpod/update_gate_templates.dart' as riverpod;

export 'bloc/scope_templates.dart' show ScopeBloc, ScopeParent;

/// The one place that knows which stack a template comes from.
///
/// `templates/riverpod/` and `templates/bloc/` hold a matching class per
/// state-bearing file. Every generator goes through this facade rather than
/// importing either folder directly, so adding a third stack is a case here
/// and a folder there — and no caller has to grow an `if`.
///
/// The file *paths* differ too (`presentation/notifiers/x_notifier.dart`
/// versus `presentation/blocs/x_bloc.dart`), so those live here as well.
class StackTemplates {
  /// Creates the facade for [stateManagement]. `sm.templates` is usually
  /// tidier at the call site.
  const StackTemplates(this.stateManagement);

  /// Which stack this facade resolves to.
  final StateManagement stateManagement;

  /// Whether this is the bloc stack.
  bool get isBloc => stateManagement.isBloc;

  // ── Paths ───────────────────────────────────────────────────────────────────

  /// Whether the stack has a shared action base to generate at all.
  ///
  /// Both do, and they are different files: Riverpod's is `ActionState` and
  /// the `runAction` mixin every notifier leans on; bloc's is the `AppStatus`
  /// enum every state carries, with `StatusState` and the `runAction` mixin
  /// every bloc leans on. Bloc needs one enum rather than one per feature
  /// because `AppStatusView` switches over it — a widget cannot switch over a
  /// type it does not know.
  bool get hasActionBase => true;

  /// Whether an action base already on disk, given as its [source], predates
  /// what a newly generated holder needs.
  ///
  /// Bloc's `app_status.dart` from before 8.2.0 carried only the enum; a bloc
  /// generated now mixes in `ActionBlocMixin`, so it will not compile until
  /// the file is refreshed. `writeFile` never overwrites, so the create
  /// commands check this and point at `moarch update app-status`.
  bool isStaleActionBase(String source) =>
      isBloc && !source.contains('mixin ActionBlocMixin');

  /// The shared action base's file name, which differs by stack — see
  /// [hasActionBase].
  String get actionBaseFile =>
      isBloc ? 'app_status.dart' : 'action_notifier.dart';

  /// The presentation folder holding the state holder — `notifiers/` or
  /// `blocs/`.
  String get holderDir => isBloc ? 'blocs' : 'notifiers';

  /// The presentation folder holding the state.
  ///
  /// On bloc that is `blocs/`, beside the events and the bloc itself: the
  /// three are one unit — the bloc's `on<Event>` handlers emit the states, and
  /// a change to any of them is usually a change to all three. Riverpod keeps
  /// `states/` of its own, since the notifier is the only thing that touches
  /// it.
  String get stateDir => isBloc ? 'blocs' : 'states';

  /// The state holder's file name for a feature, e.g. `orders_bloc.dart`.
  String holderFile(String name) =>
      isBloc ? '${name}_bloc.dart' : '${name}_notifier.dart';

  /// The event file's name, or null on Riverpod — there are no events there.
  String? eventFile(String name) => isBloc ? '${name}_event.dart' : null;

  /// Whether the stack generates a page beside the view.
  ///
  /// Bloc does: something has to build the bloc and provide it above the
  /// screen, and keeping that out of the view leaves the view a plain widget.
  /// Riverpod does not — a notifier is read through a provider wherever it is
  /// needed, so there is nothing to wrap the screen in.
  bool get hasPage => isBloc;

  /// The page's file name, e.g. `orders_page.dart`. Bloc only — see [hasPage].
  String pageFile(String name) => '${name}_page.dart';

  /// What the state holder is called in CLI output: "bloc" or "notifier".
  String get holderLabel => isBloc ? 'bloc' : 'notifier';

  /// The layer checklist's label for the state holder.
  String get holderChecklistItem =>
      isBloc ? 'State + Bloc' : 'State + Notifier';

  // ── App-level ───────────────────────────────────────────────────────────────

  /// The entry point.
  ///
  /// [withAuthFeature] only matters on bloc, where the auth bloc has to be
  /// provided above the router; Riverpod reads it through a provider.
  /// [withBlocObserver] is bloc's too — see [hasBlocObserver].
  String mainDart({
    bool withRouter = true,
    bool withLocalization = false,
    bool withEasyLocalization = false,
    bool withNotificationsService = false,
    bool withFirebaseNotifications = false,
    bool withCrashlytics = false,
    bool withSentry = false,
    bool withFirebase = false,
    bool withMaintenanceGate = false,
    bool withUpdateGate = false,
    bool withOnboarding = false,
    bool withMoAdapt = false,
    bool withDarkTheme = false,
    bool withThemeMode = false,
    bool withOfflineGate = false,
    bool withAuthFeature = false,
    bool withBlocObserver = false,
    bool withSync = false,
    bool? withSyncStatus,
  }) => isBloc
      ? bloc.AppTemplates.mainDart(
          withRouter: withRouter,
          withLocalization: withLocalization,
          withEasyLocalization: withEasyLocalization,
          withNotificationsService: withNotificationsService,
          withFirebaseNotifications: withFirebaseNotifications,
          withCrashlytics: withCrashlytics,
          withSentry: withSentry,
          withFirebase: withFirebase,
          withMaintenanceGate: withMaintenanceGate,
          withUpdateGate: withUpdateGate,
          withOnboarding: withOnboarding,
          withMoAdapt: withMoAdapt,
          withDarkTheme: withDarkTheme,
          withThemeMode: withThemeMode,
          withOfflineGate: withOfflineGate,
          withAuthFeature: withAuthFeature,
          withBlocObserver: withBlocObserver,
          withSync: withSync,
          withSyncStatus: withSyncStatus,
        )
      : riverpod.AppTemplates.mainDart(
          withRouter: withRouter,
          withLocalization: withLocalization,
          withEasyLocalization: withEasyLocalization,
          withNotificationsService: withNotificationsService,
          withFirebaseNotifications: withFirebaseNotifications,
          withCrashlytics: withCrashlytics,
          withSentry: withSentry,
          withFirebase: withFirebase,
          withMaintenanceGate: withMaintenanceGate,
          withUpdateGate: withUpdateGate,
          withOnboarding: withOnboarding,
          withMoAdapt: withMoAdapt,
          withDarkTheme: withDarkTheme,
          withThemeMode: withThemeMode,
          withOfflineGate: withOfflineGate,
          withSync: withSync,
          withSyncStatus: withSyncStatus,
        );

  /// The stack's shared state vocabulary: bloc's `AppStatus` enum with the
  /// `StatusState` contract and `runAction` mixin every bloc leans on, or the
  /// `ActionState` contract and `runAction` mixin every notifier leans on.
  String actionBase() => isBloc
      ? bloc.AsyncTemplates.appStatus()
      : riverpod.AppTemplates.actionNotifier();

  /// `core/utils/paged_list.dart`: the `PagedList` state value both stacks
  /// share, and the mixin that loads its next page — on `AsyncNotifier` or on
  /// `Bloc`. Written whenever Dio is, beside the `Paginated` it appends.
  String pagedList() => isBloc
      ? bloc.PagingTemplates.pagedList()
      : riverpod.PagingTemplates.pagedList();

  /// Whether this stack has a `core/utils/app_bloc_observer.dart`.
  ///
  /// Bloc does: its `runAction` hands an unexpected error to `addError`, and
  /// only an installed observer does anything with it. Riverpod has no
  /// equivalent to install.
  bool get hasBlocObserver => isBloc;

  /// The observer that logs every bloc's errors. Only called when
  /// [hasBlocObserver].
  String appBlocObserver() => bloc.AppTemplates.appBlocObserver();

  /// The GoRouter setup.
  ///
  /// [withAccountScreens] adds the forgot-password and verify-email routes,
  /// and holds an unverified user on the second.
  String appRouter({
    bool withAuth = false,
    bool withAccountScreens = false,
    bool withAnalytics = false,
  }) => isBloc
      ? bloc.AppTemplates.appRouter(
          withAuth: withAuth,
          withAccountScreens: withAccountScreens,
          withAnalytics: withAnalytics,
        )
      : riverpod.AppTemplates.appRouter(
          withAuth: withAuth,
          withAccountScreens: withAccountScreens,
          withAnalytics: withAnalytics,
        );

  /// Where the Firebase instances come from — a signpost to the locator, in
  /// both stacks.
  String firebaseProviders({bool hasAuth = false, bool hasDb = false}) =>
      ConfigTemplates.firebaseProviders(hasAuth: hasAuth, hasDb: hasDb);

  /// The saved light / dark / system choice — a `Notifier` on Riverpod, a
  /// `Cubit` on bloc. Only generated with the dark theme.
  String themeModeService() => isBloc
      ? bloc.AppTemplates.themeModeService()
      : riverpod.AppTemplates.themeModeService();

  /// The locale holder — a `Notifier` on Riverpod, a `Cubit` on bloc.
  String languageService() => isBloc
      ? bloc.AppTemplates.languageService()
      : riverpod.AppTemplates.languageService();

  /// The REST client. One body for both stacks — see [CoreTemplates.dioClient].
  String dioClient({
    bool withAuthFeature = false,
    bool withAppleSignIn = false,
    bool withGoogleSignIn = false,
    bool withPinning = false,
    bool withRequestId = false,
    bool withSentry = false,
  }) => CoreTemplates.dioClient(
    withAuthFeature: withAuthFeature,
    withAppleSignIn: withAppleSignIn,
    withGoogleSignIn: withGoogleSignIn,
    withPinning: withPinning,
    withRequestId: withRequestId,
    withSentry: withSentry,
  );

  /// Whether this stack has a `config/di/presentation_module.dart`.
  ///
  /// Bloc does: a bloc is an ordinary dependency, constructed from a
  /// repository and handed out by type. Riverpod does not — a notifier needs
  /// the `Ref` Riverpod owns, so it lives behind its provider and there is
  /// nothing about it for get_it to hold.
  bool get hasPresentationModule => isBloc;

  /// Whether this stack has scopes to generate. Bloc only: a Riverpod
  /// provider lives above the Navigator, so a pushed route or a sheet already
  /// reads the same notifier and there is nothing to carry.
  bool get hasScopes => isBloc;

  /// A bloc scope — see [ScopeTemplates.scope]. Only called when [hasScopes].
  String scope({
    required String name,
    required List<ScopeBloc> blocs,
    ScopeParent? parent,
  }) => ScopeTemplates.scope(name: name, blocs: blocs, parent: parent);

  /// The root of the get_it service locator: `getIt`, and `setupInjector()`
  /// calling one registrar per layer.
  ///
  /// Both stacks have one: DI is get_it's job either way. What varies is only
  /// whether there is a presentation module among the layers — see
  /// [InjectorTemplates].
  String injector({bool withFeatureModule = false}) =>
      InjectorTemplates.injector(
        stateManagement: stateManagement,
        withFeatureModule: withFeatureModule,
      );

  /// The locator's external layer — Dio, Firebase, secure storage. Same in
  /// both stacks.
  String externalModule({
    bool withDio = false,
    bool withFirestore = false,
    bool withFirebaseAuth = false,
    bool withAuthFeature = false,
    bool withFirebaseAuthFeature = false,
    bool withLocalCache = false,
  }) => InjectorTemplates.externalModule(
    withDio: withDio,
    withLocalCache: withLocalCache,
    withFirestore: withFirestore,
    withFirebaseAuth: withFirebaseAuth,
    withAuthFeature: withAuthFeature,
    withFirebaseAuthFeature: withFirebaseAuthFeature,
  );

  /// The locator's core-services layer. Same in both stacks.
  String coreModule({
    bool withMedia = false,
    bool withUrlLauncher = false,
    bool withNotifications = false,
    bool withFirebaseNotifications = false,
    bool withDebouncer = false,
    bool withBiometric = false,
    bool withConnectivity = false,
    bool withAppLifecycle = false,
    bool withPreferences = false,
    bool withLocalCache = false,
    bool withSync = false,
    bool withAnalytics = false,
    bool withFeatureFlags = false,
    bool flagsFromFirestore = false,
    bool withLlm = false,
    List<ServiceOption> services = const [],
    ServiceVariant serviceVariant = const ServiceVariant(),
  }) => InjectorTemplates.coreModule(
    services: services,
    serviceVariant: serviceVariant,
    withLlm: withLlm,
    withLocalCache: withLocalCache,
    withSync: withSync,
    withAnalytics: withAnalytics,
    withFeatureFlags: withFeatureFlags,
    flagsFromFirestore: flagsFromFirestore,
    withMedia: withMedia,
    withUrlLauncher: withUrlLauncher,
    withNotifications: withNotifications,
    withFirebaseNotifications: withFirebaseNotifications,
    withDebouncer: withDebouncer,
    withBiometric: withBiometric,
    withConnectivity: withConnectivity,
    withAppLifecycle: withAppLifecycle,
    withPreferences: withPreferences,
  );

  /// The locator's feature layer — long-lived services a feature owns, and
  /// the scope helpers. Same in both stacks.
  String featureModule() => InjectorTemplates.featureModule();

  /// The locator's data layer — datasources and repositories. Same in both
  /// stacks, and where `moarch create feature` writes.
  String dataModule({
    bool withDio = false,
    bool withFirestore = false,
    bool withAuthFeature = false,
    bool withFirebaseAuthFeature = false,
    bool withFirebaseNotifications = false,
    bool withLocalCache = false,
  }) => InjectorTemplates.dataModule(
    withDio: withDio,
    withLocalCache: withLocalCache,
    withFirestore: withFirestore,
    withAuthFeature: withAuthFeature,
    withFirebaseAuthFeature: withFirebaseAuthFeature,
    withFirebaseNotifications: withFirebaseNotifications,
  );

  /// The locator's presentation layer — the blocs.
  ///
  /// Only meaningful when [hasPresentationModule]; callers guard on that
  /// rather than this returning something empty.
  String presentationModule({
    bool withAuthFeature = false,
    bool withLocalization = false,
  }) => InjectorTemplates.presentationModule(
    withAuthFeature: withAuthFeature,
    withLocalization: withLocalization,
  );

  /// The pre-split single-file locator, for projects that still have one.
  ///
  /// See [InjectorTemplates.singleFileInjector] — nothing new is generated
  /// with this, but `moarch update` has to be able to refresh a project as
  /// the shape it actually is.
  String singleFileInjector({
    bool withDio = false,
    bool withFirestore = false,
    bool withFirebaseAuth = false,
    bool withAuthFeature = false,
    bool withFirebaseAuthFeature = false,
    bool withMedia = false,
    bool withUrlLauncher = false,
    bool withNotifications = false,
    bool withFirebaseNotifications = false,
    bool withDebouncer = false,
    bool withBiometric = false,
    bool withLocalization = false,
    bool withConnectivity = false,
  }) => InjectorTemplates.singleFileInjector(
    stateManagement: stateManagement,
    withDio: withDio,
    withFirestore: withFirestore,
    withFirebaseAuth: withFirebaseAuth,
    withAuthFeature: withAuthFeature,
    withFirebaseAuthFeature: withFirebaseAuthFeature,
    withMedia: withMedia,
    withUrlLauncher: withUrlLauncher,
    withNotifications: withNotifications,
    withFirebaseNotifications: withFirebaseNotifications,
    withDebouncer: withDebouncer,
    withBiometric: withBiometric,
    withLocalization: withLocalization,
    withConnectivity: withConnectivity,
  );

  // ── Shared widgets ──────────────────────────────────────────────────────────

  /// Whether this stack has the `AppAsyncView` / action-listener pair.
  ///
  /// Riverpod's, both of them: `AsyncValue` is one opaque type that something
  /// has to map onto four screens, and `ref.listen` needs a helper to turn a
  /// one-shot outcome into a toast. Bloc reaches the same four screens through
  /// [appStatusView], off the status field its state already carries, and
  /// reports its outcomes from `BlocConsumer`'s own listener.
  bool get hasAsyncViewWidgets => !isBloc;

  /// `AppAsyncView` — the four-state renderer. Riverpod only.
  String appAsyncView() => riverpod.AsyncTemplates.appAsyncView();

  /// `AppStatusView` — the same four screens off an `AppStatus`. Bloc only,
  /// and the reason a generated view's `builder` is one call rather than a
  /// `switch` repeating the same three shells in every feature.
  String appStatusView() => bloc.AsyncTemplates.appStatusView();

  /// `ref.listenAction(...)`, which turns a notifier's one-shot outcome into
  /// a toast, and `ref.listenChange(...)`, which hands the screen whatever
  /// else the action left on the state. Riverpod only; a bloc screen uses
  /// `BlocConsumer`'s listener.
  String actionListener() => riverpod.AsyncTemplates.actionListener();

  /// The offline gate: covers the app while the device has no connection.
  String offlineGate() => isBloc
      ? bloc.OfflineTemplates.offlineGate()
      : riverpod.OfflineTemplates.offlineGate();

  /// `shared/widgets/sync_status.dart`: the toast for refused writes and the
  /// pending-count banner. Offline sync only.
  String syncStatus() => isBloc
      ? bloc.OfflineTemplates.syncStatus()
      : riverpod.OfflineTemplates.syncStatus();

  /// The maintenance gate.
  String maintenanceGate({bool withFirestore = false, bool withDio = false}) =>
      isBloc
      ? bloc.MaintenanceTemplates.maintenanceGate(
          withFirestore: withFirestore,
          withDio: withDio,
        )
      : riverpod.MaintenanceTemplates.maintenanceGate(
          withFirestore: withFirestore,
          withDio: withDio,
        );

  /// The update gate — the backend's minimum version.
  String updateGate({bool withFirestore = false, bool withDio = false}) =>
      isBloc
      ? bloc.UpdateGateTemplates.updateGate(
          withFirestore: withFirestore,
          withDio: withDio,
        )
      : riverpod.UpdateGateTemplates.updateGate(
          withFirestore: withFirestore,
          withDio: withDio,
        );

  // ── Feature ─────────────────────────────────────────────────────────────────

  /// The data model — the one class a feature passes from datasource to
  /// screen.
  String featureModel(String name, String cls, {bool useFirestore = false}) =>
      isBloc
      ? bloc.FeatureTemplates.model(name, cls, useFirestore: useFirestore)
      : riverpod.FeatureTemplates.model(name, cls, useFirestore: useFirestore);

  /// The remote datasource. [withSync] adds the write requests the sync
  /// queue sends (REST only).
  ///
  /// [apiTag] writes it over the generated API client instead: one method
  /// per endpoint of that tag. The same in both stacks.
  String featureRemoteDatasource(
    String name,
    String cls,
    String varName, {
    bool useFirestore = false,
    bool withApiConstant = false,
    bool withSync = false,
    ApiTag? apiTag,
  }) => apiTag != null
      ? ApiClientTemplates.remoteDatasource(name, cls, apiTag)
      : isBloc
      ? bloc.FeatureTemplates.remoteDatasource(
          name,
          cls,
          varName,
          useFirestore: useFirestore,
          withApiConstant: withApiConstant,
          withSync: withSync,
        )
      : riverpod.FeatureTemplates.remoteDatasource(
          name,
          cls,
          varName,
          useFirestore: useFirestore,
          withApiConstant: withApiConstant,
          withSync: withSync,
        );

  /// The local/cache datasource.
  ///
  /// [withCache] when the project has the offline-first cache
  /// (`ScaffoldContext.hasLocalCache`): the datasource is then written
  /// against it, the same in both stacks, rather than left as a stub.
  String featureLocalDatasource(
    String name,
    String cls,
    String varName, {
    bool withCache = false,
  }) => withCache
      ? CacheTemplates.localDatasource(name, cls)
      : isBloc
      ? bloc.FeatureTemplates.localDatasource(name, cls, varName)
      : riverpod.FeatureTemplates.localDatasource(name, cls, varName);

  /// The repository — the class the state holder calls.
  ///
  /// [offlineFirst] is a REST datasource and the cache together: the
  /// repository saves the API's list to the cache and answers from it
  /// offline. The same in both stacks.
  ///
  /// [localOnly] is the cache with no remote datasource: the repository
  /// reads and writes the local database and nothing else.
  ///
  /// [apiTag] is a remote datasource over the API client: `fetchAll()`
  /// returns the tag's list of API models. The same in both stacks.
  String featureRepository(
    String name,
    String cls,
    String varName, {
    required bool hasRemote,
    required bool hasLocal,
    bool useFirestore = false,
    bool offlineFirst = false,
    bool localOnly = false,
    bool withSync = false,
    ApiTag? apiTag,
  }) => apiTag != null && hasRemote
      ? ApiClientTemplates.repository(name, cls, apiTag, hasLocal: hasLocal)
      : localOnly
      ? CacheTemplates.localRepository(name, cls)
      : offlineFirst
      ? CacheTemplates.repository(name, cls, withSync: withSync)
      : isBloc
      ? bloc.FeatureTemplates.repository(
          name,
          cls,
          varName,
          hasRemote: hasRemote,
          hasLocal: hasLocal,
          useFirestore: useFirestore,
        )
      : riverpod.FeatureTemplates.repository(
          name,
          cls,
          varName,
          hasRemote: hasRemote,
          hasLocal: hasLocal,
          useFirestore: useFirestore,
        );

  /// The feature state.
  ///
  /// [useFirestore] is Riverpod's alone: its state is built from the live
  /// query. A bloc's state carries a status and the screen's own fields —
  /// nothing the backend decides.
  String featureState(String name, String cls, {bool useFirestore = false}) =>
      isBloc
      ? bloc.FeatureTemplates.state(name, cls)
      : riverpod.FeatureTemplates.state(name, cls, useFirestore: useFirestore);

  /// The feature's sealed event family — bloc only.
  String featureEvent(String name, String cls) =>
      bloc.FeatureTemplates.event(name, cls);

  /// The state holder: an `AsyncNotifier` or a `Bloc`.
  ///
  /// [hasRepository] is false when the feature was scaffolded without a data
  /// layer: the holder then loads nothing and leaves a TODO, rather than
  /// importing a repository that was never generated.
  ///
  /// [offlineFirst] is Riverpod's alone, like [useFirestore]: the notifier
  /// loads through `fetchAll()` and then follows the cache. A bloc loads
  /// through `fetchAll()` either way, which answers from the cache offline.
  /// [localOnly] goes with [offlineFirst] for a feature with no API, and
  /// only changes what the notifier's comments say it loads.
  ///
  /// [repositoryName] / [repositoryClass] point the holder at a repository
  /// other than the one named after it — what `moarch create bloc` needs when
  /// adding a second bloc to an existing feature. Bloc-only; the Riverpod
  /// notifier reads its repository through a provider.
  String featureHolder(
    String name,
    String cls,
    String varName, {
    bool useFirestore = false,
    bool offlineFirst = false,
    bool localOnly = false,
    bool hasRepository = true,
    String? repositoryName,
    String? repositoryClass,
  }) => isBloc
      ? bloc.FeatureTemplates.bloc(
          name,
          cls,
          varName,
          hasRepository: hasRepository,
          repositoryName: repositoryName,
          repositoryClass: repositoryClass,
        )
      : riverpod.FeatureTemplates.notifier(
          name,
          cls,
          varName,
          useFirestore: useFirestore,
          offlineFirst: offlineFirst,
          localOnly: localOnly,
          hasRepository: hasRepository,
        );

  /// The page that creates the bloc and provides it above the view. Bloc
  /// only — see [hasPage].
  String featurePage(String name, String cls) =>
      bloc.FeatureTemplates.page(name, cls);

  /// The screen.
  String featureView(
    String name,
    String cls,
    String varName, {
    required bool hasHolder,
    bool useFirestore = false,
    bool offlineFirst = false,
  }) => isBloc
      ? bloc.FeatureTemplates.view(name, cls, varName, hasBloc: hasHolder)
      : riverpod.FeatureTemplates.view(
          name,
          cls,
          varName,
          hasNotifier: hasHolder,
          useFirestore: useFirestore,
          offlineFirst: offlineFirst,
        );

  /// The loading skeleton the view hands to `skeleton:`. The same on both
  /// stacks. [withModel] is false for a feature without a data layer.
  String featureSkeleton(String name, String cls, {bool withModel = true}) =>
      SkeletonTemplates.feature(name, cls, withModel: withModel);

  // ── Auth feature (REST) ─────────────────────────────────────────────────────

  /// The token-pair model.
  String authModel() =>
      isBloc ? bloc.AuthTemplates.model() : riverpod.AuthTemplates.model();

  /// The signed-in user model — what `GET /auth/me` returns.
  String authUserModel() => isBloc
      ? bloc.AuthTemplates.userModel()
      : riverpod.AuthTemplates.userModel();

  /// The auth datasource. [withAppleSignIn] adds Sign in with Apple,
  /// [withGoogleSignIn] Sign in with Google.
  String authRemoteDatasource({
    bool withPushNotifications = false,
    bool withAppleSignIn = false,
    bool withGoogleSignIn = false,
  }) => isBloc
      ? bloc.AuthTemplates.remoteDatasource(
          withPushNotifications: withPushNotifications,
          withAppleSignIn: withAppleSignIn,
          withGoogleSignIn: withGoogleSignIn,
        )
      : riverpod.AuthTemplates.remoteDatasource(
          withPushNotifications: withPushNotifications,
          withAppleSignIn: withAppleSignIn,
          withGoogleSignIn: withGoogleSignIn,
        );

  /// The auth repository. [withLocalCache] empties the
  /// offline-first cache whenever a session starts or ends.
  String authRepository({
    bool withPushNotifications = false,
    bool withLocalCache = false,
    bool withAppleSignIn = false,
    bool withGoogleSignIn = false,
  }) => isBloc
      ? bloc.AuthTemplates.repository(
          withPushNotifications: withPushNotifications,
          withLocalCache: withLocalCache,
          withAppleSignIn: withAppleSignIn,
          withGoogleSignIn: withGoogleSignIn,
        )
      : riverpod.AuthTemplates.repository(
          withPushNotifications: withPushNotifications,
          withLocalCache: withLocalCache,
          withAppleSignIn: withAppleSignIn,
          withGoogleSignIn: withGoogleSignIn,
        );

  /// The auth state. [withEmailVerification] reads `UserModel.emailVerified`.
  String authState({bool withEmailVerification = false}) => isBloc
      ? bloc.AuthTemplates.state(withEmailVerification: withEmailVerification)
      : riverpod.AuthTemplates.state(
          withEmailVerification: withEmailVerification,
        );

  /// The auth event family — bloc only.
  String authEvent({
    bool withAppleSignIn = false,
    bool withGoogleSignIn = false,
  }) => bloc.AuthTemplates.event(
    withAppleSignIn: withAppleSignIn,
    withGoogleSignIn: withGoogleSignIn,
  );

  /// The auth state holder.
  ///
  /// [withConcurrency] is bloc's: `droppable()` on the submit events.
  String authHolder({
    bool withPushNotifications = false,
    bool withConcurrency = false,
    bool withAppleSignIn = false,
    bool withGoogleSignIn = false,
  }) => isBloc
      ? bloc.AuthTemplates.bloc(
          withPushNotifications: withPushNotifications,
          withConcurrency: withConcurrency,
          withAppleSignIn: withAppleSignIn,
          withGoogleSignIn: withGoogleSignIn,
        )
      : riverpod.AuthTemplates.notifier(
          withPushNotifications: withPushNotifications,
          withAppleSignIn: withAppleSignIn,
          withGoogleSignIn: withGoogleSignIn,
        );

  /// The forgot-password screen: a code by email, then a new password.
  String authForgotPasswordView() => isBloc
      ? bloc.AuthTemplates.forgotPasswordView()
      : riverpod.AuthTemplates.forgotPasswordView();

  /// The verify-email screen the router holds an unverified user on.
  String authVerifyEmailView() => isBloc
      ? bloc.AuthTemplates.verifyEmailView()
      : riverpod.AuthTemplates.verifyEmailView();

  /// The login screen.
  String authLoginView() => isBloc
      ? bloc.AuthTemplates.loginView()
      : riverpod.AuthTemplates.loginView();

  /// The register screen.
  String authRegisterView() => isBloc
      ? bloc.AuthTemplates.registerView()
      : riverpod.AuthTemplates.registerView();

  // ── Auth feature (Firebase) ─────────────────────────────────────────────────

  /// The signed-in-user model.
  String firebaseAuthModel({bool withFirestore = false}) => isBloc
      ? bloc.FirebaseAuthTemplates.model(withFirestore: withFirestore)
      : riverpod.FirebaseAuthTemplates.model(withFirestore: withFirestore);

  /// The FirebaseAuth + Google datasource.
  String firebaseAuthRemoteDatasource({
    bool withFirestore = false,
    bool withPushNotifications = false,
  }) => isBloc
      ? bloc.FirebaseAuthTemplates.remoteDatasource(
          withFirestore: withFirestore,
          withPushNotifications: withPushNotifications,
        )
      : riverpod.FirebaseAuthTemplates.remoteDatasource(
          withFirestore: withFirestore,
          withPushNotifications: withPushNotifications,
        );

  /// The Firebase auth repository. [withLocalCache] empties
  /// the offline-first cache on sign-out and account deletion.
  String firebaseAuthRepository({
    bool withFirestore = false,
    bool withPushNotifications = false,
    bool withLocalCache = false,
  }) => isBloc
      ? bloc.FirebaseAuthTemplates.repository(
          withFirestore: withFirestore,
          withPushNotifications: withPushNotifications,
          withLocalCache: withLocalCache,
        )
      : riverpod.FirebaseAuthTemplates.repository(
          withFirestore: withFirestore,
          withPushNotifications: withPushNotifications,
          withLocalCache: withLocalCache,
        );

  /// The Firebase auth state.
  String firebaseAuthState() => isBloc
      ? bloc.FirebaseAuthTemplates.state()
      : riverpod.FirebaseAuthTemplates.state();

  /// The Firebase auth event family — bloc only.
  String firebaseAuthEvent() => bloc.FirebaseAuthTemplates.event();

  /// The Firebase auth state holder.
  ///
  /// [withConcurrency] is bloc's: `droppable()` on the submit events.
  String firebaseAuthHolder({
    bool withPushNotifications = false,
    bool withConcurrency = false,
  }) => isBloc
      ? bloc.FirebaseAuthTemplates.bloc(
          withPushNotifications: withPushNotifications,
          withConcurrency: withConcurrency,
        )
      : riverpod.FirebaseAuthTemplates.notifier(
          withPushNotifications: withPushNotifications,
        );

  /// The Firebase login screen.
  String firebaseAuthLoginView() => isBloc
      ? bloc.FirebaseAuthTemplates.loginView()
      : riverpod.FirebaseAuthTemplates.loginView();

  /// The Firebase register screen.
  String firebaseAuthRegisterView() => isBloc
      ? bloc.FirebaseAuthTemplates.registerView()
      : riverpod.FirebaseAuthTemplates.registerView();

  /// The Firebase forgot-password screen: Firebase emails a reset link.
  String firebaseAuthForgotPasswordView() => isBloc
      ? bloc.FirebaseAuthTemplates.forgotPasswordView()
      : riverpod.FirebaseAuthTemplates.forgotPasswordView();

  /// The Firebase verify-email screen.
  String firebaseAuthVerifyEmailView() => isBloc
      ? bloc.FirebaseAuthTemplates.verifyEmailView()
      : riverpod.FirebaseAuthTemplates.verifyEmailView();
}

/// The facade for this stack.
extension StateManagementTemplates on StateManagement {
  /// The templates that belong to this stack.
  StackTemplates get templates => StackTemplates(this);
}
