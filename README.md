# moarch

A simple Dart/Flutter CLI for scaffolding Clean Architecture-style apps.

[![pub version](https://img.shields.io/pub/v/moarch.svg)](https://pub.dev/packages/moarch)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://opensource.org/licenses/MIT)

Built first as a helper for me and the people I work with — it encodes the
conventions *our* projects share. Anyone is welcome to it: if the conventions
match yours, use it as-is; if they *almost* do, [clone it and make them
yours](#make-it-your-own) — every template is a plain Dart string meant to be
edited.

## Install

```bash
dart pub global activate moarch
```

If `moarch` is not found, make sure your Pub bin folder is on your `PATH`.
It needs Dart 3.9 or later (Flutter 3.35+).

## Quick start

```bash
flutter create --platforms=android,ios my_app
cd my_app
moarch package-name com.acme.my_app   # your own id instead of com.example.my_app
moarch init
fvm use          # creates .fvm/flutter_sdk — see below, do this before opening the editor
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs  # generates app_env.g.dart
moarch create feature auth
moarch create model auth login_response
```

`init` writes a `.fvmrc` pin and a `.vscode/settings.json` that points
`dart.flutterSdkPath` at `.fvm/flutter_sdk` — the symlink `fvm use` creates.
`.fvm/` is gitignored, so **every fresh clone has to run `fvm use` once**.
Skip it and nothing errors: the Dart extension quietly falls back to the first
Flutter on your `PATH`, so debug, hot reload and the analyzer all run the SDK
the pin exists to avoid. `moarch doctor` flags it if you forget.

The generated `.fvmrc` pins an exact Flutter release (`"flutter": "3.50.4"`,
the stable of this moarch version), not the `stable` channel: a channel is
whatever commit each machine installed it at, while CI resolves the newest, so
two checkouts could build on two SDKs. To move to another release, edit the
version in `.fvmrc`, or:

```bash
fvm use 3.50.4   # rewrites .fvmrc to that exact version
```

`fvm use` also rewrites `.vscode/settings.json` to a versioned path and strips
its comments. Put `".fvm/flutter_sdk"` back — it follows `.fvmrc`, so later SDK
switches never touch the editor config. `moarch doctor --fix` does exactly that.

## Commands

```bash
moarch init          # interactive scaffold
moarch init --all    # generate the default structure without prompts
moarch init --state bloc   # pick the stack without the checklist (riverpod | bloc)
moarch init --preset fintech   # start the checklists from a kind of app (see below)
moarch create feature <featureName>   # all layers, registered in the locator, with its route
moarch create model <featureName> <modelName> # generate the model
moarch create model <featureName> <modelName> --from-json sample.json # infer the fields from a JSON payload
moarch create model --empty <featureName> <modelName> # Inject a .empty() factory into an existing model.
moarch create flavors # dev/staging/prod via flutter_flavorizr — one main.dart, untouched
moarch create firebase-apps <firebase-project-id> # one Firebase app per flavor, in one project
moarch env [flavor]   # which .env.<flavor> is active, or switch it and regenerate AppEnv
moarch create empty-factories # generate .empty() in all models
moarch create bloc <featureName> <blocName> # add a state+event+bloc trio to an existing feature
moarch create widget <name>        # add a UI-kit widget on demand (e.g. switch, otp, list-tile)
moarch create widget all           # generate the whole UI kit + the preview screen
moarch create widget --list        # list every available widget
moarch create theme --dark         # add the dark palette, AppTheme.dark and the saved theme-mode switch
moarch create theme --no-dark      # ...and drop back to the single brand theme
moarch create tests [feature]      # unit tests for every notifier/bloc, integration tests for every GET endpoint
moarch create scope <feature> <name> [--blocs A,B] [--parent XScope]  # carry a screen's blocs to what it opens (bloc)
moarch create table <feature>      # a drift table read from the feature's model, for offline queries (offline-first)
moarch create feature <name> --tag <tag>  # on the API client: the feature over another tag of the API spec

moarch api generate --from <path>         # the API client in lib/core/api/, from the backend's OpenAPI spec file
moarch api generate                       # ...regenerate it from the spec already in api/

moarch update        # refresh every generated file against the current templates
moarch update <name> # ...or just one (e.g. validation, extensions, theme)
moarch update <group># ...or one group (widgets, core, security, config, docs...)
moarch update --list # list every name and group update accepts
moarch doctor        # check the project for common scaffolding issues
moarch doctor --fix  # ...and apply the ones that don't need a decision

moarch package-name <id> [--ios-bundle-id <id>] [--dry-run]  # your app id in place of com.example.*, MainActivity moved
moarch release bump <major|minor|patch|build> [--changelog]  # raise version+build in pubspec.yaml
moarch l10n extract [--dry-run]    # move hard-coded screen strings into the translation files
```

## What it generates

- `lib/main.dart`, `core/`, `config/`, `shared/`, and `features/`
- `README.md` — the project's front page, written for someone who has never worked on a Clean Architecture Flutter app: what it is, the first run through FVM, the tech stack, the folder tree, and a table linking every guide in `docs/`. It replaces the stock `flutter create` README and only that one — a README you wrote is left alone, and `moarch update readme --diff` shows what a refresh would change
- `docs/` — one guide per topic, each written only when the project has it: `ARCHITECTURE.md` (one piece of data through every layer, the locator, errors, adding a feature), `STATE_MANAGEMENT.md` (the stack you picked, step by step), `NETWORKING.md` (Dio, endpoints, errors, the token refresh, retries, pagination), `AUTH.md`, `ROUTING.md`, `NATIVE.md` (calling Kotlin, Swift or a platform SDK with Pigeon, JNIgen or FFIgen), `THEME.md` (the tokens, the theme, dark mode, the kit), `LOCALIZATION.md`, `NOTIFICATIONS.md`, `SERVICES.md` (every service under `lib/core/`), `TESTING.md`, `FLAVORS.md`, `BUILD_AND_RELEASE.md` (the builds, CI and its secrets) and `CODE_STANDARDS.md`, beside the setup guides and checklists below. Each is in the catalog's `docs` group, so `moarch update docs` refreshes them; a project from before 10.2.0 gets them from `moarch doctor --fix`, then `moarch update readme`
- Riverpod **or** flutter_bloc (see below) + optional GoRouter setup
- Envied-based `.env` support
- secure storage, logger, helpers, and a full shared UI kit / design system (see below)
- optional services such as notifications (local or Firebase push), URL launcher, media, debounce — each with what it needs declared in `AndroidManifest.xml` and `Info.plist` (camera and photo permissions for media, the exact-alarm permission and receivers for scheduled notifications, `<queries>` for the URL launcher, `INTERNET` for Dio's release build), since a missing declaration fails at runtime rather than at build time
- `core/constants/api_constants.dart` — every endpoint path the app calls, never a string at the call site. `moarch create feature` declares each new feature's above a `// moarch:endpoints` anchor, the way it registers the data layer and the route
- an optional maintenance gate — a backend flag that empties the app (see below)
- optional feature flags — typed switches read from the backend the gates read, with a default each while it cannot be read (see below)
- optional analytics — an `AnalyticsService` interface on Firebase Analytics, with every screen view logged by a router observer (see below)
- an `X-Request-ID` on every Dio call, and optional error reporting with Sentry, so a failure leads to the backend's log lines for it (see below)
- `assets/` — `brand/` (with `launcher/` for the icon sources), `fonts/`, `icons/` and `images/`, declared in `pubspec.yaml`, with a README on what goes where and `core/constants/app_assets.dart` for the paths
- `flutter_launcher_icons.yaml` — the app icon on both platforms, every size made from one 1024px `assets/brand/launcher/icon.png` (`fvm dart run flutter_launcher_icons`); `moarch create flavors` adds one `flutter_launcher_icons-<flavor>.yaml` per flavor, so dev and prod are told apart on a home screen
- an optional offline screen over the app, and a hook that runs when the connection comes back — for a sync (see below)
- optional deep links: https links open the app on the matching route, Android App Links and iOS Universal Links (see below)
- optional localization: flutter_localizations (`lib/l10n/` + `.arb` files) or easy_localization (`assets/translations/` JSON files) — pick one, the checklist keeps them mutually exclusive
- a backend: Dio against a REST API, Firebase (Firestore / Auth), or both (see below)
- `AGENTS.md` + `CLAUDE.md` — the project's rules for coding agents (Codex, Cursor, Copilot, Gemini CLI, Claude Code): the layout, no entity layer, the state stack's patterns, the UI kit and tokens, and the commands that prove a change is done. `CLAUDE.md` is only `@AGENTS.md`, so there is one set of instructions. Both are catalog entries, so `moarch update agents claude-md` keeps them in step with the templates
- `.agents/skills/` — step-by-step skills for the tasks agents get asked most, written for the project's stack and options: `moarch-add-feature`, `moarch-plan-feature` (an interview that settles a feature's data, screens, actions, route and platform needs before any code, one round of questions at a time, each with a recommended answer), `moarch-add-endpoint`, `moarch-add-action`, `moarch-add-model`, `moarch-build-screen`, `moarch-preview-widget` (`@Preview` functions for Flutter's widget previewer, in the app's theme through a project `AppPreview` annotation), `moarch-add-env-key`, `moarch-native-code` (Pigeon, JNIgen or FFIgen, behind a service), `moarch-write-tests`, `moarch-fix-bug` (reproduce first: a failing test at the layer that owns the symptom, then the fix), `moarch-update-scaffold`, `moarch-review` (a checklist review of a diff against the rules), `moarch-make-readable` (clear names, one job per function and comments that explain why, without changing behaviour) and `moarch-explain` (traces what happens through the project's files and teaches the Flutter and Dart behind each step, with links and something to try). Codex, Cursor, Copilot and Gemini CLI read `.agents/skills/`; Claude Code reads only `.claude/skills/`, so each skill has a pointer there, the same way `CLAUDE.md` imports `AGENTS.md`. Alongside them: `.claude/settings.json` allows the format / analyze / test / build_runner commands without a prompt and denies reading `.env` and editing `*.g.dart`, `*.freezed.dart` and `.moarch.yaml`, and `.gemini/settings.json` points Gemini CLI at `AGENTS.md`. `.mcp.json` (Claude Code) and `.gemini/settings.json` both start the Dart MCP server through FVM (`fvm dart mcp-server`), so an agent can launch the app, hot reload it and read its runtime errors and widget tree; `AGENTS.md` and the build-screen and fix-bug skills tell it to when the server is there. All of it is the `ai` group: `moarch update ai` refreshes it, and `moarch doctor --fix` adds the skills moarch gained since the project was scaffolded. Generic skills can be installed beside these — Flutter ones (like `flutter/skills`' `flutter-fix-layout-issues`) and process ones (like `mattpocock/skills`' `grill-me`); `AGENTS.md` says that where one disagrees with the project's rules, the rules win
- `.vscode/` — `settings.json` pointing the Dart extension at the fvm SDK `.fvmrc` pins, and `launch.json` with an entry each for debug, profile and release. `moarch create flavors` replaces them with one per flavor, and adds a `tasks.json` that switches the values before each run
- `.github/workflows/` (optional) — CI on every push and pull request (format check, analyze, unit and widget tests, then integration tests, a scan of the git history for secrets and a check of `pubspec.lock` for known CVEs, a newer push cancelling the stale run), the supply-chain report on release tags and by hand, and an iOS build on demand: development, ad hoc or App Store, compiled once on the macOS runner, obfuscated, with its debug symbols kept, and uploaded to TestFlight when an App Store Connect key is in the secrets. An Android build on demand does the same with a signed app bundle and Google Play's internal track. Nothing runs on a schedule, so an untouched repository never fails on its own
- `core/constants/app_info.dart` — the support email, the privacy and terms addresses and the store ids, in one place; the backend can override them (see below)
- optional release files: a landing page with privacy policy and terms drafts, store screenshots, code push (see [Releasing](#releasing))
- `android/app/proguard-rules.pro` — the R8 keep rules for the Flutter engine, Firebase, OkHttp and coroutines. Inert until you enable minification for the release build type, so it costs the debug build nothing; the gradle block that turns it on is in `docs/SECURITY_BEFORE_DEPLOYMENT.md`

## Start from a kind of app

The first thing `moarch init` asks is what you are building. **Let me
decide** opens the checklists with the usual defaults. Any other answer
pre-ticks them for that kind of app and locks the options it cannot do
without, shown as `(required by …)`. Everything else stays yours to toggle.

| Preset | `--preset` | Required | Also ticked |
| --- | --- | --- | --- |
| FinTech / banking | `fintech` | auth, biometrics, update gate, device integrity, screenshot block, session lock | Dio, certificate pinning, maintenance gate, feature flags, offline screen, lifecycle, notifications, links, debouncer, onboarding, dark theme, l10n |
| E-commerce / marketplace | `ecommerce` | router, deep links | Dio, auth, analytics, FCM, feature flags, both gates, offline screen, lifecycle, links, debouncer, share, review prompt, onboarding, dark theme, l10n |
| Social / community | `social` | auth, media, report & block | Firestore, Firebase Auth, Crashlytics, analytics, FCM, deep links, realtime, share, review prompt, lifecycle, links, debouncer, onboarding, dark theme, l10n |
| Health / fitness | `health` | offline cache, encrypted database, notifications, health data | Dio, auth, sync, biometrics, screenshot block, session lock, lifecycle, update gate, onboarding, dark theme, l10n |
| Field service / delivery | `field` | Dio, offline cache, sync, location | auth, media, scanner, signature pad, links, notifications, lifecycle, update gate |
| News / media / content | `content` | router, deep links | Dio, auth, offline cache, analytics, FCM, feature flags, purchases, share, review prompt, update gate, lifecycle, links, onboarding, dark theme, l10n |
| Personal utility (no backend) | `local` | offline cache | notifications, debouncer, review prompt, onboarding, dark theme, l10n |
| AI assistant (on-device) | `ai` | on-device AI | voice, on-device search, offline cache, debouncer, review prompt, onboarding, dark theme, l10n |
| MVP on Firebase | `mvp` | Firestore, Firebase Auth | auth, Crashlytics, analytics, share, review prompt |

Every preset except `mvp` also ticks the router, the workflows, MoAdapt and
the agent guide. The state management question still follows. Nothing
records which preset you picked: like every option, what a project has is
read back off disk.

`--preset <slug>` skips the question. `--all` cannot be combined with it.

### Security and product features

Two checklists follow *What to generate*. Each service is one file under
`lib/core/`, registered in the core module, with what it needs declared in
`AndroidManifest.xml` and `Info.plist`, and a row in `docs/SERVICES.md`.

| Option | Writes | Notes |
| --- | --- | --- |
| Device integrity | `security/device_integrity_service.dart` | `isCompromised()` (root, jailbreak, emulator) and `attest()`: Play Integrity / App Attest, checked by your backend. Needs Dio. Its iOS half still needs CocoaPods. |
| Screenshot block | `security/screen_security_service.dart` | `protect()` / `release()`, app-wide or per screen (FLAG_SECURE on Android, a blurred app switcher). |
| Session lock | `security/session_lock_service.dart` | `lockRequired` after more than 5 min away; `unlock()` with biometrics when ticked. Adds the lifecycle service. |
| Certificate pinning | `network/certificate_pins.dart` | The Dio client accepts only the SHA-256 fingerprints you list. Empty pins nothing. Needs Dio. |
| Onboarding | `shared/widgets/onboarding_gate.dart` | First-launch pages over the app, seen once (saved in `PreferencesService`). |
| Report & block | `services/moderation_service.dart` | Required by both stores for user-generated content. Firestore with Firebase Auth, otherwise the REST API. |
| Share sheet | `services/share_service.dart` | Text, links and files. |
| Review prompt | `services/review_service.dart` | The store's own rating prompt. Call `recordSuccess()` when something went well: it asks after 5 of them and 7 days, at most every 120 days. |
| App info from the backend | `services/app_info_service.dart` | Reads overrides for `AppInfo` at launch; the built-in values stay the fallback. Needs Dio or Firestore. |
| Location | `services/location_service.dart` | `current()`, `watch()`, permission on demand. |
| Scanner | `services/scanner_service.dart` | `await scan(context)` returns the first barcode or QR code. |
| Health data | `services/health_service.dart` | Apple Health and Health Connect, steps to start. Adds the HealthKit entitlement and Health Connect's manifest entries. |
| Purchases | `services/purchase_service.dart` | in_app_purchase. A purchase is delivered only after your backend verifies the receipt (a TODO without Dio). |
| Realtime | `services/realtime_service.dart` | One WebSocket at `BASE_URL` + `/ws`, reconnecting with backoff. |
| On-device voice | `services/voice_service.dart` | Whisper speech-to-text and a Matcha voice. Needs on-device AI. |
| On-device search | `services/knowledge_index.dart` | EmbeddingGemma and a SQLite vector store, to ground the model in your own text. Needs on-device AI. |
| Signature pad | `shared/widgets/inputs/app_signature_pad.dart` | A kit widget; the PNG goes in a proof of delivery. Also `moarch create widget signature-pad`. |

The endpoints these services call (`/integrity/*`, `/moderation/*`,
`/purchases/verify`, `/ws`) are in `ApiConstants`, and your backend
implements them. `moarch update <name>` refreshes each file (`--list` shows
the names).

### On-device AI

**On-device AI (Gemma 4 via LiteRT-LM)**, under *Backend / networking*,
writes `core/services/llm_service.dart`: an `LlmService` running Gemma 4 E2B
on the phone through [flutter_edge_ai](https://pub.dev/packages/flutter_edge_ai)
and its LiteRT-LM engine (formerly flutter_gemma). Prompts and replies never
leave the device. There is no screen: the service is registered in the core
module, and your features call it.

```dart
final llm = getIt<LlmService>();
if (!await llm.isInstalled()) {
  await llm.install(onProgress: (percent) => ...);   // ~2.6 GB, once
}
final chat = await llm.openChat();                  // one per conversation
await for (final piece in llm.reply(chat, 'Hello')) { ... }
```

The model is not bundled. `install` downloads a catalog build pinned to a
Hugging Face commit and checked against its size. It is Apache 2.0 and needs
no token. On Android the download runs as a foreground service, so it
outlives the 9 minutes Android gives a background one. `init` declares that
service and its permissions in `AndroidManifest.xml` and raises `minSdk` to
30, the floor LiteRT-LM runs on. Only arm64 devices run it. On iOS, add the
`com.apple.developer.kernel.increased-memory-limit` entitlement to the Runner
before loading a model this size. The Simulator runs it on the CPU only.

## Riverpod or flutter_bloc

The first question `moarch init` asks. It decides the shape of every
state-bearing file, and nothing else about the architecture moves: the same
layers, the same file names, the same `AppException` reaching the same
`AppAsyncView`.

| | Riverpod | flutter_bloc |
| --- | --- | --- |
| state holder | `AsyncNotifier<OrdersState>` | `Bloc<OrdersEvent, OrdersState>` |
| lives in | `presentation/notifiers/orders_notifier.dart` | `presentation/blocs/orders_bloc.dart` (+ `orders_event.dart`) |
| the state | one class inside `AsyncValue`, in `presentation/states/` | one class with an `AppStatus` field, in `presentation/blocs/` beside the bloc |
| you call | `ref.read(p.notifier).refresh()` | `context.read<OrdersBloc>().add(const OrdersStarted())` |
| the screen | `presentation/views/orders_view.dart` | `presentation/pages/orders_page.dart` provides the bloc, `presentation/views/orders_view.dart` draws it |
| the view uses | `AppAsyncView` + `ref.listenAction` | `BlocConsumer` + `AppStatusView` |
| dependencies | `get_it`, in `config/di/injector.dart` | `get_it`, in `config/di/injector.dart` |
| extra packages | `get_it` | `flutter_bloc`, `bloc`, `equatable`, `get_it`, `bloc_lint` |

Every command reads the choice back off `pubspec.yaml`, so there is no flag to
remember: `moarch create feature orders` in a bloc project generates a bloc.

### The state a screen is in

The two stacks answer this differently on purpose, because they already
disagree about it.

**Riverpod** has `AsyncValue`, which is the four states, so the generated
`OrdersState` is only the data plus the one-shot action fields — unchanged
from previous versions:

```dart
class OrdersState implements ActionState<OrdersState> {
  final bool isLoadingAction;
  final String? error;      // cleared by every copyWith, so it toasts once
  final String? success;
}
```

**Bloc** gets the same one class, with the phase as a field:

```dart
enum AppStatus { initial, loading, success, failure }   // core/utils/

class OrdersState extends Equatable {
  final AppStatus status;
  final String? errorMessage;    // dropped by every copyWith, so it toasts once
  final String? successMessage;  // ← and you add the screen's own fields
}
```

The state is generated with nothing but those three, and a TODO. What a screen
shows is the screen's business, and a scaffolded `List<OrderModel> items` that
half the features do not want is a line to delete rather than a head start.

**One class rather than a sealed state per phase, because the data outlives
the phase.** A screen that keeps its list up while a save runs leaves the
status on `success`; with a class per phase, that list has to be re-declared on
every phase that can show it, and the view grows a body per shape. Here the
view has one — and does not switch at all:

```dart
builder: (context, state) => AppStatusView(
  status: state.status,
  message: state.errorMessage,
  onRetry: () => context.read<OrdersBloc>().add(const OrdersStarted()),
  isEmpty: state.items.isEmpty,
  skeleton: (context) => const OrdersSkeleton(),
  builder: (context) => _body(context, state),
),

// handed the whole state, whatever the status
Widget _body(BuildContext context, OrdersState state) => ...;
```

`AppStatusView` is bloc's half of the pair `AppAsyncView` is Riverpod's: the
same four screens — skeleton, failure, empty, body — reached from the status
the state already carries instead of from an `AsyncValue`. The status lives in
`core/utils/app_status.dart` rather than per feature precisely so one widget
can switch over it.

`Equatable` is load-bearing rather than decorative: bloc drops an emit whose
state equals the current one, and `BlocConsumer` rebuilds — and fires its
listener — on the same test.
Without value equality every emit is a new object, so every emit repaints —
including the Firestore snapshots that changed nothing.

### A bloc feature

```dart
sealed class OrdersEvent extends Equatable {}
final class OrdersStarted extends OrdersEvent {}   // the route, and the retry
// TODO: one per action the screen can take

class OrdersBloc extends Bloc<OrdersEvent, OrdersState> {
  OrdersBloc(this._repo) : super(const OrdersState()) {
    on<OrdersStarted>(_onStarted);

    on<OrdersDeleted>((event, emit) async {
      emit(state.copyWith(status: AppStatus.loading));
      try {
        await _repo.delete(event.id);
        emit(state.copyWith(
          status: AppStatus.success,
          successMessage: 'Deleted',
        ));
      } on AppException catch (e) {
        emit(state.copyWith(
          status: AppStatus.failure,
          errorMessage: e.message,
        ));
      }
    });
  }
}
```

No mixin and no base class of moarch's own — that is the whole handler.

The screen is plain `flutter_bloc`, split across two files. `pages/orders_page.dart`
owns the bloc so leaving the route closes it, and with it anything it holds
— it is what a `GoRoute` points at. `views/orders_view.dart` draws
the state with one `switch` and reacts to it with one `listener`, and never
touches the locator, so a widget test can pump it with a bloc of its own:

```dart
// presentation/pages/orders_page.dart
class OrdersPage extends StatelessWidget {
  Widget build(context) => BlocProvider(
    create: (_) => getIt<OrdersBloc>()..add(const OrdersStarted()),
    child: const OrdersView(),
  );
}

// presentation/views/orders_view.dart — inside OrdersView
BlocConsumer<OrdersBloc, OrdersState>(
  // The two message fields are one-shot, so this fires once each.
  listenWhen: (previous, current) =>
      previous.errorMessage != current.errorMessage ||
      previous.successMessage != current.successMessage,
  listener: (context, state) {
    final error = state.errorMessage;
    if (error != null) AppToast.error(context, error);

    final success = state.successMessage;
    if (success != null) AppToast.success(context, success);
  },
  builder: (context, state) => AppStatusView(
    status: state.status,
    message: state.errorMessage,
    onRetry: () => context.read<OrdersBloc>().add(const OrdersStarted()),
    // presentation/widgets/orders_skeleton.dart — the same rows over
    // BoneMock data, shimmered while the first load runs.
    skeleton: (context) => const OrdersSkeleton(),
    builder: (context) => _body(context, state),
  ),
)
```

`_body` takes the whole `OrdersState`, so a phase that has to draw over data
already loaded needs nothing extra — no second body, and no case to add.

`listener` is the bloc answer to `ref.listen`: it runs **once** per new state,
which is where a toast, a dialog or a `context.push` belongs. `builder` runs on
every rebuild, so the same toast raised there would repeat.

`AppAsyncView` and `ref.listenAction` are **not** generated into a bloc
project — the first because bloc has `AppStatusView` instead, the second
because `BlocConsumer`'s own listener already does that job. `moarch create
widget async-view` in a bloc project says so rather than writing a file that
cannot compile, and `create widget status-view` says the same in a Riverpod
one. Each stack's shared base follows: `core/utils/action_notifier.dart` on
Riverpod, `core/utils/app_status.dart` on bloc.

`AuthState` is the exception that stays sealed — `AuthInitial` (restoring —
what parks the router on splash), `AuthLoading`, `AuthAuthenticated`,
`AuthUnauthenticated` and `AuthFailure`. Signed in versus signed out is a real
either/or the router guard switches on, and the two carry different things.

### Dependencies live in one file

`lib/config/di/injector.dart` holds every dependency, **in both stacks**:
clients, services, datasources and repositories are constructed once and
handed out by type. `moarch create feature` **writes into it** at the
`// moarch:registrations` anchor:

```dart
getIt.registerLazySingleton<OrdersRepository>(
  () => OrdersRepository(getIt<OrdersRemoteDataSource>()),
);
// bloc only. A factory, not a singleton: the screen's BlocProvider creates it
// and closing the route closes it, subscriptions and all.
getIt.registerFactory<OrdersBloc>(() => OrdersBloc(getIt<OrdersRepository>()));
```

What differs is only the **state holder**. A bloc is registered like anything
else. A Riverpod notifier is not: an `AsyncNotifier` needs the `Ref` Riverpod
hands it, so it stays behind its provider and reaches into the locator from
there —

```dart
final ordersNotifierProvider =
    AsyncNotifierProvider<OrdersNotifier, OrdersState>(OrdersNotifier.new);

class OrdersNotifier extends AsyncNotifier<OrdersState>
    with ActionNotifierMixin<OrdersState> {
  OrdersRepository get _repo => getIt<OrdersRepository>();
}
```

**Riverpod holds the state; get_it holds everything the state is built from.**
So `hasInternetProvider`, `maintenanceStatusProvider`, `languageProvider`,
`routerProvider` and the feature notifiers are still providers — they are
state — while the services beneath them come out of `getIt`.

That anchor comment is load-bearing. Delete it and `create feature` still
generates the feature but says it could not register it; `moarch doctor`
flags it too.

`AuthBloc` is the one bloc registered as a **singleton**: the router's redirect
and every screen have to read the same session. Its submit events (login,
register, logout, delete) are registered with `droppable()` from
`bloc_concurrency`, so a double tap sends one request.

`feature_module.dart` is where a feature's long-lived services go: a socket
the chat feature keeps open, a call engine. They are not cross-cutting enough
for `core_module.dart`, and they are not repositories. It also carries
`openScope` / `closeScope` for what one *flow* owns. A scope is opened when
the flow starts, shared by its screens, and disposed when it ends, which a
singleton (outlives the flow) or a factory (one per screen) cannot do.

### bloc_lint

A bloc project gets `bloc_lint` as a dev dependency and the recommended
ruleset in `analysis_options.yaml`. Those rules are read by the bloc analysis
server rather than by `dart analyze`, so they need their own run:

```bash
dart pub global activate bloc_tools   # once
bloc lint .
```

The generated CI workflow runs it alongside `flutter analyze`, and a freshly
scaffolded project passes with no findings.

`prefer_bloc` and `prefer_cubit` are deliberately left out of the generated
ruleset. Features scaffold as event-driven Blocs, but a holder with one value
and no vocabulary of events — the locale, the maintenance flag — is a Cubit on
purpose, and neither rule can tell the two cases apart.

### Dio or Firebase

The backend you pick in the first checklist decides what the data layer is made
of. Nothing else about the architecture moves: the same layers, the same class
names, the same `AppException` reaching the same `AppAsyncView`.

| | Dio | Firebase |
| --- | --- | --- |
| datasource holds | `final Dio _dio;` | `final FirebaseFirestore _firestore;` |
| calls go through | `safeApiCall` | `safeFirebaseCall` / `safeFirebaseStream` |
| model `id` | `int` | `String` — a document id |
| model shape | freezed + json_serializable | plus `fromDoc`, an id kept out of the body, and dates stored as `Timestamp` |
| errors mapped by | `AppException.fromDioError` | `fromFirebaseError` + `fromFirebaseAuthError` |
| auth feature | tokens in secure storage, refresh interceptor, the user from `GET /auth/me`; Sign in with Apple opt-in | Firebase Auth, email/password, Google and Apple |

`moarch create feature <name>` follows the same choice. In a Firestore project
the datasource comes out with `fetchAll` / `fetchOne` / `watchAll` /
`create` / `save` / `delete` over one collection; in a project with **both**
backends installed, the layer checklist asks which one this feature talks to.

**A Firestore feature is live end to end.** `watchAll` is not left on the
datasource for you to wire up: the repository exposes it, the notifier
subscribes to it in `build()` and the view renders `state.items` — so the screen
redraws whenever the collection changes, on this device or another, with no
pull-to-refresh and no `invalidate` anywhere. One subscription serves both the
first frame and every change after it (taking `.first` for the initial load and
then listening would register the query twice — twice the billed reads), and
Riverpod cancels it with the provider. Writes don't touch `items` either:
Firestore applies them to the local cache before the server confirms, and the
subscription re-emits. The REST feature is unchanged — a `Future`, and a `TODO`
where the fetch goes.

Both auth features come with **password reset** and **email verification**: a
forgot-password screen (Firebase emails a link to its page; REST emails a code
to `POST /auth/password/forgot`, then sets the new password at
`/auth/password/reset`), and a verify-email screen the router holds a signed-in
user on until the address is verified (REST reads `email_verified` off
`GET /auth/me`, true when the API sends none). Both screens are stubs with the
calls they make, like login and register.

**Sign in with Apple** is in the Firebase auth feature always — App Store review
requires it in an app that offers Google sign-in — through FirebaseAuth's
`AppleAuthProvider`, and deleting the account revokes the Apple grant, which
review also requires. The REST feature gets it from the **Sign in with Apple**
checklist option: `sign_in_with_apple` returns Apple's identity token and
`POST /auth/apple` trades it for a session; your backend verifies the token.
Either way `Runner.entitlements` declares the capability.

**Sign in with Google** for the REST feature is the **Sign in with Google**
checklist option: `google_sign_in` returns Google's ID token and
`POST /auth/google` `{id_token}` trades it for a session; your backend checks
it was issued to one of your client ids. Set `kGoogleServerClientId` (the web
client id) and `kGoogleIosClientId` in `auth_remote_datasource.dart`; `init`
adds `GIDClientID` and the URL scheme to `Info.plist` as placeholders, which
`moarch doctor --fix` finishes. A project gets it later by adding
`google_sign_in` to the pubspec and running `moarch update auth`.

**Zero-tap sign-in on a new Android phone** is a checklist option for the REST
feature, on by default. From April 2027
[Google Play requires it](https://support.google.com/googleplay/android-developer/answer/17492799)
of every app with sign-in, except permanently private ones. The app keeps a
**restore key** (Android's Restore Credentials, in a small Kotlin class under
`android/`) that moves to the user's next phone and signs them in there on the
first launch. Your backend needs four endpoints, which `docs/AUTH.md`
describes; until it has them, sign-in works as before. A project from before
12.2.0 gets it from `moarch doctor --fix`. Firebase Authentication is due to get
the same built in, so that feature only needs an upgrade.

**Errors from the API** reach the app as an `AppException` with the server's
`message` and its `code` (`account_locked`, `invalid_credentials`,
`weak_password`…), read from `{"error": {"code", "message"}}` (the
[moarch-py](https://pypi.org/project/moarch-py/) shape) or a flat
`{"message", "code"}`. Branch on `code`, never on the wording; 401, 403 and 423
arrive as an `AuthException`. The paths and bodies of the auth feature and of
the integrity, report & block, purchases and realtime services match what a
moarch-py backend serves.

Selecting **Firebase Auth** together with the auth feature generates it against
Firebase instead of REST: email/password, Google and Apple sign-in, password
reset, email verification, account deletion, and a session restored from
`authStateChanges()` rather than from a stored refresh token. With Firestore also selected it keeps a `users/{uid}`
profile document in step with the account. Dio is not pulled in for it, and no
tokens are stored — Firebase persists the session itself.

Google sign-in needs work outside Dart that nothing in the build will remind you
about, so `init` writes **`docs/FIREBASE_SETUP.md`** with all of it: enabling the
providers, the Android SHA-1/SHA-256 fingerprints, and the two iOS `Info.plist`
keys (`GIDClientID` and the `REVERSED_CLIENT_ID` URL scheme). Those two are
written into `Info.plist` for you when `GoogleService-Info.plist` already exists;
otherwise placeholders go in and `moarch doctor --fix` copies the real values
across once `flutterfire configure` has run.

### An API client from the backend's spec

A backend that publishes an OpenAPI spec — a [moarch-py](https://pypi.org/project/moarch-py/)
or any FastAPI app serves one at `/openapi.json` — does not need its calls
written by hand. In a Dio project, download the spec and pass the file:

```bash
curl -o openapi.json http://localhost:8000/openapi.json
moarch api generate --from openapi.json
```

copies the spec to `api/openapi.json` and builds the **API client** in
`lib/core/api/` with [swagger_parser](https://pub.dev/packages/swagger_parser):
one client class per tag of the spec, one method per endpoint, and every
payload as a freezed **API model** with the spec's own JSON keys. `Api` holds
the clients and is registered over the app's one `Dio`, so the calls get its
auth header, retries and request IDs. Run `moarch api generate` again whenever
the backend changes; with no `--from` it rebuilds from the spec in `api/`.

The first run sets the project up: `swagger_parser.yaml`, swagger_parser as a
dev dependency, a `build.yaml` target that keeps the app's snake_case renaming
away from the API models, `Api` in `data_module.dart`, and — where moarch wrote
them and nobody edited them — the networking guide, `AGENTS.md`, the Claude
Code settings, the CI workflow and a `moarch-api` skill. An edited file is
left alone, with the `moarch update <name> --diff` that shows the change.

`moarch create feature orders` then writes the feature over the spec's
`orders` tag (`--tag` picks another): a remote datasource with one method per
endpoint, each the client's own call inside `safeApiCall`, and a repository
whose `fetchAll()` loads the tag's list. The feature has no `data/models/`: the
API models are its models, with no copy and no mapping. Later runs of
`api generate` never touch a feature; they list the endpoints its datasource
does not call yet.

`lib/core/api/` is rewritten on every run, so it is never edited: commit it
with the spec, and CI's `dart run swagger_parser --check` fails when the two
differ. Offline-first features, the REST auth feature and integration tests
from `create tests` stay on hand-written Dio calls for now. Why the client is
one shared folder rather than split into features is
[ADR 0002](docs/adr/0002-api-client-in-one-shared-folder.md).

### Input validation

`core/security/validation_service.dart` checks a value against an `InputType`
(email, url, phone, password, username, number, creditCard, cardExpiry, cvv,
filePath, text) and hands back the cleaned form. It is what `AppInput` calls, and
what `AppInputFormat` maps onto.

It deliberately does **not** blocklist SQL keywords and does **not** HTML-escape
what it returns: `O'Brien` is a name, `Create the report` is a note, and escaping
on the way in is how `Tom & Jerry` ends up stored as `Tom &amp; Jerry`. Injection
belongs to parameterised queries on the server; escaping belongs to
`ValidationService.escapeHtml` at the point you build HTML. What it does enforce
is scoped: shape per type, control characters stripped everywhere, markup in free
text, path traversal in a file path, and an http/https allowlist on a URL.

The password rule is one assignment at startup:

```dart
ValidationService.passwordPolicy = PasswordPolicy.lengthOnly;      // 12+ chars
ValidationService.passwordPolicy = const PasswordPolicy(minLength: 8);
```

### Maintenance gate

A kill switch your backend owns. `MaintenanceGate` watches a flag and, while it
is on, replaces the entire app with a screen carrying whatever title and message
the backend sent — so the team taking the API down can empty the app without an
app release, and change the wording without one either.

```dart
MaterialApp.router(
  builder: (context, child) => MaintenanceGate(child: child!),
  routerConfig: router,
)
```

It goes in `MaterialApp.builder`, which wraps the Navigator — so it sits above
every route the router can reach, including anything pushed after the flag
flips. And it *replaces* the app rather than covering it: with no Navigator
mounted there is nothing left to tap, nothing for the back button to pop, and no
route that can push itself on top of the gate.

**It fails open.** While the first read is in flight, and if the flag cannot be
read at all — offline, endpoint down, Firestore rules denied — the app runs
normally. A fault in the check itself must not be able to lock out every user at
once. The trade-off runs the other way: a backend that is completely unreachable
shows your usual error states rather than the maintenance screen.

The source follows the backend you picked. Firestore gets a live `snapshots()`
listener on `config/maintenance`, so flipping the flag empties every open app
within a second. Dio gets the endpoint polled every five minutes and again on
resume. With neither, you get a stub provider to point at whatever you use.
Either way it is one provider, and the gate above it is identical:

```json
{ "active": true, "title": "Back at 14:00", "message": "Upgrading the database." }
```

> Whichever source you use, make it readable **without a token**. A signed-out
> user, or one whose session expired during the outage, still has to be told the
> app is down — and a permission denial fails open.

```bash
moarch create widget maintenance-gate   # or take it in the init checklist
```

### Update gate

The maintenance gate's sibling for a minimum version. `UpdateGate` compares the
installed version (`package_info_plus`) with the minimum your backend sends and,
while the app is older, replaces it with an "update required" screen whose
button opens the store. Mounted in `MaterialApp.builder` too, inside the
maintenance gate, so an outage is announced before an update is asked for:

```dart
builder: (context, child) => MaintenanceGate(child: UpdateGate(child: child!)),
```

`min_version` blocks. `latest_version`, optional, only suggests: a card over the
running app, which the user can dismiss once per version. Shared keys apply
everywhere and a platform object overrides them, since store
review can leave one platform a release behind:

```json
{
  "min_version": "2.4.0",
  "latest_version": "2.6.0",
  "android": { "store_url": "https://play.google.com/store/apps/details?id=com.example.app" },
  "ios": { "min_version": "2.3.0", "store_url": "https://apps.apple.com/app/id0000000000" }
}
```

It fails open the same way. Until both the installed version and the policy are
known, or if either cannot be read or parsed, the app runs. The source follows
the backend: a live `config/app_version` document on Firestore, or
`GET /config/app-version` on Dio at launch and on every resume (no timer, since a
minimum changes with a release, not by the minute).

```bash
moarch create widget update-gate   # or take it in the init checklist
```

### Feature flags

Tick **Feature flags** and `lib/core/services/feature_flags.dart` reads a map of
switches from where the gates read theirs: the `config/flags` document, live,
with Firestore; `GET /config/flags` (`ApiConstants.configFlags`) at first use,
every 15 minutes and on resume, with Dio. Each flag is a getter on
`FeatureFlags` with the value it has until the backend answers, so an
unreachable backend leaves the app as it shipped:

```dart
// TODO in the generated class: one getter per flag.
bool get newCheckout => flag('new_checkout', fallback: false);
```

Screens read them through `featureFlagsProvider` on Riverpod, or a
`FeatureFlagsCubit` on bloc. A read that fails keeps the flags already there.
Like the gates, the source is read signed in or not: add the endpoint to
`_kPublicEndpoints`, or allow unauthenticated reads of the document.

### Analytics

Tick **Firebase Analytics** (it needs `flutterfire configure`, like
Crashlytics) and the app logs through `AnalyticsService`
(`lib/core/services/analytics_service.dart`): `logEvent`, `setUser`,
`logScreen`. Its implementation is on Firebase Analytics, so another
provider is a second class registered in `core_module.dart`, and nothing that
logs changes. **Mixpanel**, a second option, is that class ready made: every
event goes to both (`--dart-define=MIXPANEL_TOKEN=…`). Nothing is collected until
the user agrees: `AnalyticsConsentGate` asks once over the app, and
`AnalyticsConsentSwitch` goes in your settings screen. With the router, `AnalyticsRouteObserver` logs a screen view for
every page under its route's name or path pattern (`/orders/:id`), so no id
ends up in a screen name.

### Request IDs and error reporting

With Dio, every call carries an `X-Request-ID`
(`lib/core/network/request_id.dart`), set once so that a call's retries share
it. A [moarch-py](https://pypi.org/project/moarch-py/) backend logs every line
of the request under that ID and returns it; a failed call's `AppException`
holds it as `requestId`, and its log line shows it.

Tick **Error reporting (Sentry)** and errors go to Sentry from release builds,
when the DSN is given at build time (`--dart-define=SENTRY_DSN=https://…`; an
empty DSN turns it off). No Firebase needed. The two error handlers in
`main.dart` and every `AppException` report to it, a Dio failure tagged with
its `request_id`; `AppLogger` records become breadcrumbs; and with Dio,
`sentry_dio` makes each call a span whose trace headers the backend continues.
It can sit beside Crashlytics. A project that adds `sentry_flutter` (and
`sentry_dio`) later gets it with `moarch update main exception logger dio-client`.

### Offline screen and reconnect

Tick **Offline screen + reconnect hook** in `init` and `OfflineGate` covers the
app with a "You're offline" screen while the device has no connection, and
lifts it the moment the connection is back. It is mounted in
`MaterialApp.builder` with the other gates, innermost:

```dart
builder: (context, child) => MaintenanceGate(child: UpdateGate(child: OfflineGate(child: child!))),
```

It **covers** rather than replaces. The maintenance gate unmounts the app on
purpose; being offline is no reason to lose the screen the user was on or the
form they were half way through, so the app stays mounted underneath. It fails
open, like the other gates.

What should happen when the connection returns goes through
`ConnectivityService.onReconnect`, which fires only on the way back from
offline, never at start-up. `main.dart` gets the app-wide hook:

```dart
getIt<ConnectivityService>().onReconnect(() async {
  // TODO: sync what changed while offline.
});
```

A feature that owns its own sync subscribes the same way and cancels the
subscription in `close()` / `dispose()`. Screens can watch the connection too:
`hasInternetProvider` on Riverpod, `context.watch<ConnectivityCubit>()` on bloc
(the gate provides it above the navigator). If parts of your app work offline,
take the gate out of `main.dart` and show an `AppBanner` there instead.

### Offline-first cache

Tick **Offline-first cache (drift)** under *Backend / networking* in `init` and
the project gets a local database the REST features cache into:

```text
lib/core/database/app_database.dart   # drift: one table of records as JSON
lib/core/database/local_cache.dart    # readAll / watchAll / replaceAll / clearAll
```

Both are registered in the locator (`AppDatabase` in `external_module.dart`,
`LocalCache` in `core_module.dart`), and `drift` / `drift_dev` run with the
same `build_runner` as the models. From then on `moarch create feature` ticks the
local datasource by default and writes the data layer against the cache:

- `<name>_local_datasource.dart` keeps the feature's records in `LocalCache`,
  under the feature's name. It stores the freezed model's own JSON, so a new
  feature needs no table and no migration.
- `<name>_repository.dart`: `fetchAll()` saves the API's list to the
  cache and, on a `NetworkException`, answers from the cache instead. It
  rethrows only when nothing is cached yet. `watchAll()` follows the cache.
- On Riverpod the notifier loads through `fetchAll()` and then follows
  `watchAll()`, so every save redraws the screen, and `refresh()` refetches
  without dropping the list. A bloc loads through `fetchAll()`, which already
  answers offline.

Firestore keeps its own offline copy, so a Firestore feature is never cached
twice. The option also replaces the offline screen, since an app that works
offline has no business covering itself. The generated auth feature empties the cache on logout and account
deletion, and the REST variant also empties it at every sign-in, which covers a
session that expired while the app was away. Anything else that switches
accounts calls `getIt<LocalCache>().clearAll()`.

#### Features with no API

Untick the remote datasource and keep the local one, and the feature has no
API at all: its repository reads and writes `LocalCache` alone (`fetchAll`,
`watchAll`, `create`, `update`, `delete`), and the screen is a cached
feature's (on Riverpod it follows `watchAll()`). That is the whole of an offline app: tick the cache in
`init` without Dio or Firestore, and `create feature` starts with the remote
datasource unticked.

Those records exist nowhere else, so the database stops rebuilding itself on
a schema upgrade: `onUpgrade` creates the new tables and drops none, and a
changed table is migrated with `drift_dev make-migrations`. `init` writes it
that way for an offline app, and `create feature` switches an existing
`app_database.dart` over when it writes the first such feature (or says so,
if the file was edited). Signing out still empties the whole cache; see
`docs/OFFLINE_FIRST.md` for keeping these records across sessions.

#### A feature's own table

JSON is enough to show a list offline, not to query it. Once a feature's model
has its fields, `moarch create table <feature>` gives it a drift table read
from the model — Room's `@Entity`, without a second class:

```dart
// lib/features/orders/data/tables/orders_table.dart — written from OrderModel
@UseRowClass(OrderModel)
class OrderRows extends Table {
  IntColumn get id => integer()();
  TextColumn get title => text()();
  DateTimeColumn get dueAt => dateTime().nullable()();
  TextColumn get status => textEnum<OrderStatus>()();
  TextColumn get tags => text().map(OrderRows.tagsConverter)();  // List<String> as JSON
  IntColumn get listOrder => integer()();                          // the API's order

  @override
  Set<Column> get primaryKey => {id};
}
```

`@UseRowClass` makes drift return the freezed model itself, so there is still
one data type per feature. Primitives and `DateTime` get their own column, an
enum is stored by name, a nested model or a `List` / `Map` as JSON; a field
nothing fits is reported and nothing is written. The command also registers the
table in `AppDatabase`, bumps `schemaVersion`, moves the local datasource (and
its locator registration) from `LocalCache` onto the table, and makes
`LocalCache.clearAll()` empty it on sign-out. The repository is unchanged; the
datasource can now answer SQL queries offline. After changing the model, run it
again: the table and the datasource's row mapping follow, the queries you added
stay. A file you edited is never rewritten — the change is printed instead.

On a schema upgrade the cache and the feature tables are rebuilt from the API.
Anything that holds data the server does not have — the sync queue, a table of
drafts — is migrated instead: `build.yaml` configures drift's
`make-migrations`, which saves each version's schema under `drift_schemas/` and
writes a test per upgrade step under `test/drift/`.

### Offline sync

Tick **Offline sync (outbox + background)** as well (it sends over Dio), and writes stop needing a
connection. A cached feature's repository gets `create`, `update` and `delete`:
each changes the cache at once, so the screen redraws, and queues the request
the remote datasource *describes*:

```dart
// orders_remote_datasource.dart — describes the call, never sends it
SyncRequest update(OrdersModel item) =>
    SyncRequest.put('${ApiConstants.orders}/${item.id}', item.toJson());

// orders_repository.dart
Future<void> update(OrdersModel item) async {
  await _local.save(item);                                   // the screen, now
  await _sync.enqueue(OrdersLocalDataSource.collection, _remote.update(item));
}
```

`SyncService` (`lib/core/sync/`) sends the queue in order at start-up, after each
write, on reconnect and on resume. A 2xx leaves the queue; offline or a 401
stops and waits; any other 4xx is dropped and reported on
`SyncService.rejected`; a 5xx is retried with a growing wait. Afterwards it
refetches every collection it touched, so the server's version wins, and a
record created offline swaps its temporary negative id for the real one.

Each queued write records the record it changes (`recordId:`). A record
created offline can be edited and deleted before it syncs: when its POST is
answered, the id the server gave it (`SyncService.createdIdOf`, the body's
`id` by default) replaces the temporary one in every write queued for it, and
a POST the server refuses takes them with it. While a collection has unsent
writes, `fetchAll` answers from the cache instead of overwriting it, so a
refresh never hides a pending change. Every write carries an
`Idempotency-Key` header that stays the same across its retries, so an API
that honours it never applies a write twice when an answer is lost.

`SyncStatusListener`, mounted around the app in `main.dart`, shows a toast
for each refused write, and `SyncStatusBanner` (`lib/shared/widgets/
sync_status.dart`) shows how many changes are waiting, with a "Sync now".

Tick **Encrypted local database** as well and the drift database is encrypted
at rest: `pubspec.yaml` selects the SQLite3MultipleCiphers build of SQLite
(`hooks: user_defines: sqlite3: source: sqlite3mc`), and
`lib/core/database/database_key.dart` makes a random key on first open and
keeps it in the Keychain / Keystore. A database restored onto a device that
never had its key is deleted and refilled from the API. `moarch doctor` flags
a project whose pubspec lost the cipher build.

A `workmanager` task sends the queue every ~15 minutes while the app is closed.
Android needs nothing; `init` adds the two `Info.plist` keys iOS needs, and
`docs/SYNC_SETUP.md` in the generated project covers the rules and how to
trigger a background run on each platform, and `docs/OFFLINE_FIRST.md` (written
with the cache, sync or not) explains the whole flow step by step, with a
timeline.

A network interface is not a working internet, so with Dio `ConnectivityService`
checks the API: once an interface is up, a `HEAD` to `BASE_URL` (3-second
timeout) has to get an answer — any status counts. Wifi behind a captive
portal reads as offline. A Firestore-only project keeps the interface check.
The gate decides what to show; requests still handle `NetworkException`.

### Deep links

Tick **Deep links** in `init` (it needs the router) and `https://<your
domain>/orders` opens the app on `AppRoutes.orders`, on Android (App Links) and
iOS (Universal Links). GoRouter does the routing — Flutter hands it the link's
path — so there is no package and no Dart to write. `init` adds the
`autoVerify` intent filter to `MainActivity` with `example.com` as the domain,
and `docs/DEEP_LINKS.md` covers what no file in the repository can do: the
`assetlinks.json` and `apple-app-site-association` your domain serves (filled in
with the project's application id and bundle id), the iOS Associated Domains
capability, and the commands that check it all. `moarch doctor` notes the
placeholder domain until you replace it.

With the auth feature, a link survives sign-in. The router's redirect carries
where the user was going as `?from=` through the splash route (a cold start
while the session is restored) and through login, and continues there
afterwards, so a signed-out user who opens a link lands on it after signing in.
Only in-app paths are followed. This is in every project with the auth feature,
deep links or not — a notification tap that opens a route needs it too.

A route a link can open gets only its URL, so everything its screen loads has to
be in the path or the query (`/orders/42`), never in `extra`. `AGENTS.md` says
so when the option is on.

### Extensions

`core/utils/extensions.dart` carries the small helpers every screen reaches for:
`context.theme` / `colorScheme` / `isDarkMode` / `isTablet` / `isKeyboardOpen` /
`unfocus()`, `formKey.isValid` for a whole form's validators, `controller.trimmed` /
`trimmedOrNull` for what a text field submits, string helpers (`initials`, `capitalizeWords`, `truncate`,
`withoutDiacritics`, `searchKey`, `matchesSearch`, `isBlank`, `digitsOnly`),
date and time helpers (`startOfDay`, `endOfMonth`, `isTomorrow`, `yearsSince`,
`format(pattern)`, `timeAgo()`, `TimeOfDay.onDate`), `Duration.formatted`, and
number formatting (`formatCurrency`, `formatDecimal`, `formatCompact`,
`formatPercent`) — alongside the `formattedDateToDatabase` /
`formatedDateTimeToDatabase` pair the API layer uses.

## Design system

`moarch init` sets up the design foundation — tokens (spacing, radius, opacities,
a wired-up type scale, colors) in `core/constants/app_design.dart`, an `AppTheme`
built from them, and a **lean common set** of widgets under `lib/shared/widgets/`: inputs (`AppInput`,
`AppInputFormat`, `AppInputStyle`, `InputTitle`), `AppButton`, `AppLeadingIcon`, the
state screens (`AppAsyncView`, `ErrorView`, `EmptyView`, `AppLoadingData`) and
overlays (`AppToast`, `AppConfirmDialog`, dialog/bottom-sheet helpers).

Three layers, so there is one place to change each thing:

| Layer | Holds | Change it to |
|---|---|---|
| `AppDesign` | Raw values: palette, spacing, radii, opacities, motion | Re-skin the app |
| `AppTheme`, `AppStatusColors`, `AppShadows` | What Material and the kit draw with, per brightness | Change how a role is used |
| A widget's `variant`, `type`, `shape`, `size` | One look, at one call site | Change one place on one screen |

The options are one vocabulary for the whole kit, in
`shared/widgets/app_variants.dart`: `AppVariant` (primary, secondary, tertiary,
danger), `AppShape` (square, rounded, pill) and `AppSize` (small, medium,
large). Everything with corners takes a `shape`: cards, tags, banners, toasts,
sheets, dialogs, tabs, tables, avatars, calendar days.

**Corners are one setting.** `static const AppCorners corners =
AppCorners.rounded;` in `AppDesign` — `square`, `soft` (half) or
`rounded` — drives every radius token, so the theme and every widget (cards,
sheets, dialogs, inputs, buttons, chips, tabs, toasts, pills) follow it, and
icon buttons go square in a square app. True circles (avatars, radios, an
explicit `circle`) stay round. For the one widget that differs, pass
`shape: AppShape.square`.

The palette is laid out by the **60-30-10 rule**:

- **60%** is `surface`, the background.
- **30%** is the `surfaceContainer*` layers, `onSurfaceMuted` and `outline`:
  cards, bars, inputs and secondary text.
- **10%** is `primary`: the main action, selected and focused states, and
  progress. It is the only accent.

`AppVariant.secondary` is a tonal neutral and `.tertiary` an outline,
so a screen never has three competing accents. The colors moarch ships pass
WCAG AA. The comment at the top of `app_design.dart` lists the pairs to
check once you fill in your brand.

`AppInput` is driven by an `AppInputFormat`: one enum that picks the keyboard, the
input formatters that shape the value as it is typed, the autofill hints and the
validation rule together.

```dart
AppInput(label: 'Amount', format: AppInputFormat.money)      // 1,234.50
AppInput(label: 'Card', format: AppInputFormat.creditCard)   // 4111 1111 1111 1111
AppInput(label: 'Expiry', format: AppInputFormat.cardExpiry) // 12/25

AppInputFormat.money.unformat(controller.text)               // '1234.50'
```

### A screen describes its content once

Every generated feature used to hand-roll the same mapping: `.when(...)`, a
`Skeletonizer` over a nullable body, an `ErrorView`, and a `ref.listen` with
`// SHOW UI ERROR` left in it. `AppAsyncView` and `ref.listenAction` are that
mapping, so the view is only the part that differs:

```dart
@override
Widget build(BuildContext context) {
  ref.listenAction<OrdersState>(
    context,
    ordersNotifierProvider,
    errorOf: (state) => state.error,
    successOf: (state) => state.success,
  );

  return Scaffold(
    appBar: AppAppBar(title: 'Orders'),
    body: AppAsyncView<OrdersState>(
      value: ref.watch(ordersNotifierProvider),
      onRetry: () => ref.invalidate(ordersNotifierProvider),
      isEmpty: (state) => state.orders.isEmpty,
      skeleton: (context) => const OrdersSkeleton(),
      builder: _body,
    ),
  );
}
```

`AppAsyncView` draws whichever of the four states the value is in, and **a reload
does not blank the screen**: once there is data, a later loading or error state
leaves it on screen instead of replacing a list mid-read with a spinner. It
builds inline, so the `Scaffold` keeps its app bar throughout. An error that
carries no message of its own shows no detail — a stringified exception tells the
user nothing and leaks how the app is put together.

The skeleton is its own widget, `presentation/widgets/<name>_skeleton.dart`,
which `moarch create feature` writes beside the view. Skeletonizer shimmers the
widget tree it is given, so the skeleton draws **real rows over fake data**: a
list of stand-in models whose text comes from skeletonizer's `BoneMock`, whose
length is the width of the bone drawn over it. Keep its rows in step with
`_body` and the loading state stays the real layout arriving rather than a
spinner interrupting:

```dart
class OrdersSkeleton extends StatelessWidget {
  const OrdersSkeleton({super.key});

  static final _items = List.generate(
    8,
    (_) => OrdersModel.empty().copyWith(name: BoneMock.name),
  );

  @override
  Widget build(BuildContext context) => ListView.separated(
    physics: const NeverScrollableScrollPhysics(),
    itemCount: _items.length,
    separatorBuilder: (context, index) => const Divider(height: 1),
    itemBuilder: (context, index) => OrderTile(_items[index]),
  );
}
```

The value can come from anywhere. A notifier, a `FutureProvider` and a
`StreamProvider` all hand back an `AsyncValue`; for the sources that never became
a provider — a Firestore query, a socket, a one-off fetch — there are two more
constructors that take the source itself:

```dart
AppAsyncView<List<Order>>.stream(
  stream: repository.watchOrders(),
  isEmpty: (orders) => orders.isEmpty,
  builder: (context, orders) => OrderList(orders),
)

AppAsyncView<Order>.future(
  future: repository.fetchOrder(id),
  builder: (context, order) => OrderDetail(order),
)
```

Same four states, same copy, same retry — only where the data comes from
changes. The subscription is the widget's: it starts with the element, is
cancelled with it, and is swapped when a different stream is passed. It holds
the same line on refreshes too, so a stream that errors, or one replaced by
another, keeps what it had already emitted on screen. A `Future` that completes
after the screen moved on is dropped rather than drawn over what came next.

`listenAction` reads the one-shot `error` / `success` fields the generated state
already clears on every `copyWith`, and toasts whichever arrived — one outcome
per action, never both. Pass `onError` / `onSuccess` to navigate or log instead;
that *replaces* the toast, so a screen that pops on success does not also flash a
message on the way out.

Not every result of an action is a message, so the same extension has
`listenChange` for the rest of them — select any value off the state and be
called once when it appears or changes:

```dart
ref.listenChange<OrdersState, String>(
  context,
  ordersNotifierProvider,
  select: (state) => state.createdOrderId,
  onChange: (id) => ref.read(routerProvider).push(AppRoutes.orderOf(id)),
);
```

A null selection means there is nothing to react to, so a request the notifier
has cleared does not fire again — `(state) => state.isDone ? true : null` is how
a plain flag says *now*. The notifier reports what happened; the screen decides
what to do about it, which is what keeps routes, focus and controllers out of
the notifier.

All of it is part of `moarch init`, and `moarch create feature` writes it into a
project that lacks it rather than generating a view that cannot compile.

### Lists that load in pages — page, offset or cursor

A project with Dio gets `lib/core/network/paginated.dart` and
`lib/core/utils/paged_list.dart`, and `moarch create widget paged-list` adds
the infinite-scroll widgets. This is where
[mo_infinite_scroll](https://pub.dev/packages/mo_infinite_scroll) went. The
package kept its pages in its own controller. Here they live in the notifier
or bloc state, like the rest of a screen's data.

The datasource reads the envelope with whichever factory fits the backend, and
`Paginated.next` holds the key of the next page. Nothing above the datasource
reads that key: the repository returns it, the state stores it and the mixin
passes it back. So moving an endpoint from page numbers to cursors only
changes the datasource.

```dart
OrderModel order(Object? e) => OrderModel.fromJson(e! as Map<String, dynamic>);

Paginated.fromPageJson(json, order);    // {page, limit, total, data}
Paginated.fromOffsetJson(json, order);  // {offset, limit, total, data}
Paginated.fromCursorJson(json, order);  // {data, next_cursor}
```

The state holds a `PagedList<T>`. The first page loads like any other screen
data, and `AppAsyncView` / `AppStatusView` draw its skeleton, error and empty
states. A notifier mixes in `PagedNotifierMixin` and a bloc mixes in
`PagedBlocMixin`. Each provides `loadMore()`, which loads one page at a time,
turns a failure into a retry row instead of an error screen, and drops a page
that finishes loading after the list was refreshed.

```dart
AppPagedList<OrderModel>(
  items: state.orders.items,
  hasMore: state.orders.hasMore,
  isLoadingMore: state.orders.isLoadingMore,
  error: state.orders.error,
  onLoadMore: ref.read(ordersNotifierProvider.notifier).loadMore,
  onRefresh: () => ref.refresh(ordersNotifierProvider.future),
  itemBuilder: (context, order) => OrderTile(order: order),
)
```

`AppPagedGrid` takes a `gridDelegate`. `AppPagedSliver` (and
`AppPagedSliver.grid`) goes inside a `CustomScrollView` with other slivers.
All three start loading the next page a few items before the end, and support
pull-to-refresh on vertical lists.

### Phone numbers mask themselves, per country

`moarch create widget phone-input` adds `AppPhoneInput`: a field that punctuates
what is typed the way the selected country writes numbers, with a searchable
country picker built into its prefix.

```dart
AppPhoneInput(
  initialCountry: 'PT',
  onChanged: (number) => _phone = number.e164,   // '+351912345678'
)
```

The field holds only the *national* number — `912 345 678` in Portugal,
`(555) 010 9999` in the US — so the calling code can never be typed twice or
deleted by accident. Changing country re-masks what is already there instead of
clearing it.

It ships a table of **238 countries** (`AppCountry`), each carrying every shape
its numbering plan allows rather than one mask: Hungary takes 8 or 9 digits,
Germany 10 through 13, so the mask widens as the number grows. Validation holds
a number to those exact lengths — Armenia accepts 8 or 10 digits and refuses the
9 in between, which a generic 7-to-15 check would pass. Flags are derived from
the ISO code, so there are no assets to ship.

```dart
AppCountries.byIso('PT')!.format('912345678')  // '912 345 678'
AppCountries.split('+351912345678')            // (Portugal, '912345678')
AppCountries.initial = AppCountries.byIso('PT')!;  // move the default
```

Numbering plans are a good description of how numbers are *written*, not a
replacement for libphonenumber — validate server-side too if you need
carrier-level correctness.

### When the month is the content, not an answer in a form

`AppDateInput` opens the platform picker, which is what a date-shaped *field*
wants. An agenda, a booking screen or a streak wants the grid itself, and that
is `moarch create widget calendar` — a wrapper over
[table_calendar](https://pub.dev/packages/table_calendar) that keeps its sixty
parameters out of your screens.

```dart
AppCalendar(
  selected: _day,
  events: {for (final a in appointments) a.startsAt: 1},   // dots under the day
  onSelected: (day) => setState(() => _day = day),
  onMonthChanged: (first, last) => ref.read(p.notifier).load(first, last),
)
```

Two `DateTime`s in the same day are not equal, which is the usual reason a
marker never appears — so `events` is **re-keyed to the day** each entry falls
on. Pass the instants your data already carries; two appointments at 09:00 and
14:00 count as two dots on one day rather than missing the grid entirely.

Those dots are the accent color. When they mean different things — a status, a
category, which calendar an entry came from — name the day in `eventColors`
instead and it draws one dot per color:

```dart
AppCalendar(
  selected: _day,
  eventColors: {
    for (final a in appointments) a.startsAt: [a.status.color],
  },
  onSelected: (day) => setState(() => _day = day),
)
```

A day named there takes both its dots and how many of them from that list, so
there is no count to keep in sync; `events` still speaks for every day that is
not named — including a day named with an empty list, since `{day: []}` says
nothing rather than blanking a count. Three markers is the cap either way, and
a day with more spends its last one on a `+N` — four events never looks the
same as three.

`onMonthChanged` reports the *month's* own bounds, not the six weeks drawn
around it — the range you actually want to fetch events for. Colors come from
`AppVariant` like the rest of the family, `canChangeFormat` offers the
month/2-week/week toggle (and only then is a vertical swipe live), and leaving
`onSelected` off makes it a read-only display.

### One sheet for "what do you want to do with this?"

`moarch create widget action-sheet` adds `AppActionSheet` — the thing behind a
three-dot button or a long press. Material rows on Android, the iOS grouped
cards everywhere else, off the same split `AppDateInput` uses for its pickers.

```dart
final picked = await AppActionSheet.show<String>(
  context,
  title: 'Order #1042',
  actions: [
    const AppSheetAction(label: 'Edit', icon: Icons.edit_outlined, value: 'edit'),
    const AppSheetAction(label: 'Share', icon: Icons.ios_share, value: 'share'),
    const AppSheetAction.destructive(
      label: 'Delete',
      icon: Icons.delete_outline,
      value: 'delete',
    ),
  ],
);
```

Dismissing resolves to `null`, so a `switch` on the result has one honest "the
user backed out" branch. A row can carry an `onTap` instead of a `value`, and
it runs **after** the sheet has closed — a handler that pushes a route while
the sheet is still closing otherwise fights the navigator for it. Destructive
rows are drawn in the theme's error color and confirm nothing on their own:
pair one with `AppConfirmDialog` when the answer should be deliberate.

Unlike `AppDialogs` and `AppBottomModals` it takes a `BuildContext` rather than
the router's navigator key, so it costs the project no GoRouter.

### Audio you configure rather than wire

`moarch create widget audio-player` adds `AppAudioPlayer` over
[just_audio](https://pub.dev/packages/just_audio). It owns the `AudioPlayer`,
loads the source and disposes both, so a screen never holds a controller.

```dart
AppAudioPlayer(
  source: const AppAudioSource.url('https://example.com/episode.mp3'),
  title: 'Episode 12',
  showSpeed: true,
)
```

**Every part is a switch**, which is what makes one widget serve a podcast
screen and a voice note in a chat bubble:

```dart
AppAudioPlayer(
  source: AppAudioSource.file(recording.path),
  style: AppAudioPlayerStyle.compact,   // one row
  showSkip: false,                      // a 6-second note has nothing to skip
  showSpeed: false,
  showRemaining: true,                  // -0:04 rather than the total
)
```

`showControls`, `showProgress`, `allowScrub`, `showTimes` and `showSpeed` are
independent, and the skip buttons take **durations rather than a fixed 15/30** —
the number is drawn inside the arrow, so any interval works without an icon per
value:

```dart
AppAudioPlayer(
  source: ...,
  skipBackward: const Duration(seconds: 10),
  skipForward: const Duration(seconds: 10),
)
```

Buffered progress rides in the bar's secondary track, a scrub is not dragged
back by the position stream mid-drag, and a finished clip restarts on the next
tap rather than sitting at the end. It plays audio and nothing else — the same
split `just_audio` makes; lock-screen controls are `just_audio_background`'s
job and adding it changes nothing here.

### Children you can drag into a new order

`moarch create widget drag-section` adds `AppDragSection`. It reports the move
and nothing else — the list stays yours, so it can live in a notifier, in
storage, or on a server without the widget holding a second copy of the truth.

```dart
AppDragSection(
  items: [
    for (final card in _cards)
      AppDragItem(id: card.id, child: DashboardCard(card)),
  ],
  onReorder: (from, to) => setState(
    () => _cards = AppDragSection.reorder(_cards, from, to),
  ),
)
```

Each item says how big it is and whether it moves; the section says which way
it runs:

```dart
AppDragSection(
  orientation: Axis.horizontal,
  items: [
    AppDragItem(id: 'a', size: AppDragSize.large, child: ChartCard()),
    AppDragItem(id: 'b', size: AppDragSize.small, child: TotalCard()),
    AppDragItem(id: 'new', draggable: false, child: AddTile()),   // pinned
  ],
  onReorder: _move,
)
```

**A pinned item is a wall, not just an item that cannot be picked up** —
nothing can be dropped past it, so the "add" tile above keeps the last slot
however the rest are shuffled. `AppDragSize.small/medium/large` come from
`AppDragSizes` (retune the whole section at once), or give one item an exact
`extent`.

A long press starts the drag by default, because an immediate listener over the
item's whole surface fights the scroll; `trigger: AppDragTrigger.handle` puts a
grip on the trailing edge instead, for an item that is already tappable.

`onReorder` hands you indices **ready to use** — measured against the list
with the dragged item taken out, and stopped at any pinned item in the way —
and `AppDragSection.reorder` does the remove-and-insert.

### A table that fits a phone

`moarch create widget table` adds `AppTable` — no dependency, and sized for a
screen narrower than the data.

```dart
AppTable(
  columns: const [
    AppTableColumn(label: 'Item', flex: 2),
    AppTableColumn.numeric(label: 'Qty', width: 56),
    AppTableColumn.numeric(label: 'Total'),
  ],
  rows: const [
    AppTableRow(cells: ['Coffee', '2', '€7.00']),
    AppTableRow(cells: ['Pastry', '1', '€2.40']),
  ],
  footer: const AppTableRow(cells: ['Total', '3', '€9.40']),
)
```

Columns are fixed (`width`) or flexible (`flex`), and a flexible one never
squeezes below its `minWidth`. Past the point where the minimums no longer fit,
**the table pans sideways** instead of crushing the columns further.

`AppTableColumn.numeric` right-aligns and switches on tabular figures, so a
column of money reads down cleanly. Rows take `onTap`, `selected` and a colour
of their own; `striped`, `showRowDividers`, `showColumnDividers`, `showBorder`
and `density` decide the rest. Cells are strings by default, or pass `widgets`
for a chip or an avatar.

It deliberately **does not scroll vertically** — a table that owns a vertical
scroll cannot sit in a page that also scrolls without one of them being wrong.
Drop it into `AppSingleScrollView` or a `ListView`.

### One country list, two ways in

`moarch create widget country-picker` adds `AppCountryPicker` over the same
238-country `AppCountry` table `AppPhoneInput` reads. As a field:

```dart
AppCountryPicker(
  label: 'Country',
  selectedIso: _iso,
  required: true,
  onChanged: (country) => setState(() => _iso = country.iso),
)
```

Or as a sheet on its own, from anywhere that is not a form:

```dart
final country = await AppCountryPicker.show(context, selectedIso: _iso);
```

`show` is **the single place the country sheet is configured** — the flag
leading each row, the calling code trailing it, and the ranked search that makes
`PT` find Portugal rather than the first country whose name contains those
letters. `AppPhoneInput` now opens that same sheet for its prefix instead of
carrying its own copy, so the two cannot drift apart.

It hands back the whole `AppCountry` rather than a code, since the caller
usually wants the dial code or the flag too. `display` picks what the closed
field reads as — `🇵🇹 Portugal`, the name alone, `🇵🇹 +351`, or just the flag —
and `countries` narrows the list to the ones you ship to.

### Long lists get a search instead of a menu

A menu stops being usable somewhere around thirty options, so past that an
`AppDropdownInput` opens a `SearchPickerSheet` instead — the same field, the
same callback, a list you can type into. It counts its own options and decides;
`searchable: true` or `false` overrules it for one field, and
`AppInputConfig.searchableThreshold` moves the line for the whole app.

```dart
AppDropdownInput<CategoryModel>(
  label: 'Category',
  items: categories,
  idOf: (c) => c.id,
  labelOf: (c) => c.name,
  required: true,
  selectedId: _categoryId,
  onChanged: (id) => setState(() => _categoryId = id),
  onSelected: (category) => _prefillFrom(category),
  onCleared: () => setState(() => _categoryId = null),
)
```

Either form is a real form field: `required: true` is rejected by
`Form.validate()`, and `validator` replaces the rule.

`AppMultiSelectInput` is the same field in the plural — the same item list,
the same sheet with a checkbox on every row, and a `maxSelected` the sheet
enforces as you tick rather than leaving to the form to refuse afterwards:

```dart
AppMultiSelectInput<TagModel>(
  label: 'Tags',
  items: tags,
  idOf: (t) => t.id,
  labelOf: (t) => t.name,
  selectedIds: _tagIds,
  maxSelected: 3,
  required: true,
  onChanged: (ids) => setState(() => _tagIds = ids),
)
```

It hands back the whole selection in `items` order, and shows it as removable
chips, as labels, or as "3 selected".

### `required` means the form actually refuses

Every input that takes `required` enforces it — the text, phone, dropdown, date
and time fields, and the controls that carry a selection rather than text:

```dart
AppCheckboxLabel(
  label: 'Accept the terms',
  value: _accepted,
  required: true,          // Form.validate() fails until it is ticked
  onChanged: (v) => setState(() => _accepted = v),
)

AppRadioGroup<Plan>(
  values: Plan.values,
  groupValue: _plan,
  labelOf: (p) => p.name,
  required: true,          // ...until one is chosen
  onChanged: (p) => setState(() => _plan = p),
)
```

A checkbox has no border to turn red and no helper line to explain itself, so
these render the message underneath through `SelectionFormField` — which is
exposed, if you want to put a control of your own into a form the same way.

### One file decides how every input looks

`shared/widgets/inputs/app_input_config.dart` is the whole family's answer to
"where does the label go, and what does a field look like by default?" — read by
`AppInput`, the date/time/dropdown/OTP fields, and the checkbox, switch,
segmented, chips, radio, slider, stepper and search widgets alike.

Edit the literal in that file and you are done — no wiring, no `main()`:

```dart
// app_input_config.dart
static AppInputConfig defaults = const AppInputConfig(
  labelMode: AppInputLabelMode.floating,   // above | floating | placeholder | none
  type: AppInputType.outlined,
  shape: AppShape.pill,
  requiredMarker: ' (required)',
  autovalidateMode: AutovalidateMode.onUserInteraction,
);
```

It stays assignable for what a literal can't do — a flavor or white-label build
picking at startup (`AppInputConfig.defaults = ...` before `runApp`).

Any field still overrides it: `AppInput(label: 'Email', labelMode: AppInputLabelMode.above)`.

It also owns the numbers that used to be private constants — border widths, the
resting-border and fill opacities, and the font/icon/padding metrics behind
`small` / `medium` / `large`. Raw sizes stay in `AppDesign`; the config
decides which token each input size picks.

It configures inputs and nothing else: a tab bar or a calendar takes its color
from its own `variant`. What it deliberately does **not** own is color.
`AppInputConfig.variant` starts at `null`, and that null is the rule the whole
kit is painted by:

> **No variant means the theme paints it.** A checkbox with no variant is
> colored by `checkboxTheme`, a card by `cardTheme`, a chip by `chipTheme`, a
> field by `inputDecorationTheme` — so `lib/config/theme/app_theme.dart` is the
> one file that restyles the app. Naming a variant hands that widget's colors
> back to the kit: `AppInput(label: 'Amount', variant: AppVariant.danger)`
> is danger-colored whatever the theme says.

Geometry stays the kit's either way — `AppInputType`, `AppShape` and
`AppSize` decide a field's borders and padding, because a theme has no way
to describe four variants at once. A filled field with no variant takes
`inputDecorationTheme.fillColor` **untinted**, which is the same color `AppCard`
paints, so a field and a card standing next to each other match.

### Read-only is not disabled

Every widget in the kit that holds a value takes `readOnly` alongside its
enabled/`onChanged` switch, and the two say different things:

```dart
AppCheckboxLabel(label: 'Terms', value: true)                    // greyed out
AppCheckboxLabel(label: 'Terms', value: true, readOnly: true)    // normal, inert
```

A disabled control greys itself out because its value is not the user's to set
yet. A read-only one keeps every color at full strength — the value it is
showing is real and worth reading — and simply stops answering, to the pointer
and to the keyboard both. It also keeps validating, so a `required` field the
user cannot reach still fails the form rather than passing quietly.

`readOnly: true` is the whole of what you write. No callback is required, and
none has to be invented: a `Checkbox`, a `Switch` or a `Slider` greys itself out
the moment its callback goes null, so each control hands Material a no-op of its
own — one the read-only gate guarantees is never reached. The picker-backed
fields assert that a field the user *can* pick in was given an `onChanged`, so
the looser signature cannot quietly hide a forgotten one.

Everything else in the kit is one command away, catalogued in the generated
`docs/UI_KIT.md`:

```bash
moarch create widget switch        # AppSwitch (+ any widgets it depends on)
moarch create widget otp           # AppOtpInput
moarch create widget all           # the whole kit + the DesignSystemView preview
moarch create widget --list        # print the catalog in the terminal
```

Widget dependencies are pulled in automatically, and any pub package a widget needs
(`cached_network_image` for avatars/images) is added to `pubspec.yaml`.

The kit covers:

- **inputs** — switch, segmented, choice chips, radio group, slider, date/time,
  date range, dropdown (searchable on request), multi-select, checkbox, OTP,
  rating, file picker, `AppSearchField`, `AppStepper` (quantity −/+),
  `AppPhoneInput` (per-country masking), `AppCalendar` (inline month),
  `AppCountryPicker` (238 countries)
- **overlays** — `AppActionSheet` (platform-shaped), `AppToast`,
  `AppConfirmDialog`, `AppBottomSheetScaffold`, dialog/bottom-sheet helpers
- **buttons & icons** — `AppButton`, `AppTextButton` (the quiet, text-first
  action), `AppLeadingIcon`, `AppIconButton`, `AppFab`
- **layout** — `AppListTile`, `AppCard`, `AppCardTile`, `AppTag`, `AppBadge`,
  `AppSectionHeader`, `AppExpansionTile`, `AppTimeline`, `AppTable`,
  `AppDragSection`, `AppRichText` (a style and a tap handler per span, with the
  recognizers handled for you)
- **feedback** — `AppAsyncView`, `ref.listenAction` / `ref.listenChange`,
  `AppBanner`, `AppProgressBar`, `AppScreenLock`, skeleton list, loading
  overlay, `ErrorView`, `EmptyView`
- **media** — `AppAvatar`, `AppImage`, `AppCarousel`, `AppAudioPlayer`
- **navigation** — `AppAppBar`, `AppBottomNav` (Material 3, classic, pill or
  dot; labels beside, below or nowhere; each of which can float as a stadium,
  rounded or square card), `AppTabs`, `AppDrawer`,
  `AppNavRail` / `AppAdaptiveNav`, `AppStepIndicator`

Every control shares one vocabulary — `variant`, `type`, `shape`, `size` — and
`moarch create widget design-system` (or `all`) generates a screen previewing them
all. It renders with the same `AppTheme` `main.dart` uses — so what you see there
is what ships: edit `lib/config/theme/app_theme.dart` and the preview follows
(with a light/dark toggle in its app bar when the project has both themes). Set
`AppDesign.displayFont` and `AppDesign.bodyFont` to restyle the whole app's
typography from one place: `init` bundles Familjen Grotesk for headings and
Figtree for text (Google Fonts, Open Font License) in `assets/fonts/`, so the
app needs no network to draw them.

### One theme, or two

A project scaffolds with **one brand palette**: `AppDesign` declares a single
set of colors and `AppTheme` has a single `light` getter that `main.dart` hands
to `MaterialApp`. That is the common case, and it keeps the file you actually
edit — the palette — half the size.

Tick **Dark theme + theme mode switch** in the `init` checklist to get the
other half: a `*Dark` counterpart for every color token, an `AppTheme.dark`
built from them, and `darkTheme` wired into `main.dart`. The design-system
preview gets its toggle.

It also brings the user's light / dark / system choice, saved across launches.
`core/services/theme_mode_service.dart` holds it — `themeModeProvider` on
Riverpod, `ThemeModeCubit` on bloc — and `main.dart` watches it for `themeMode`.
A settings screen changes it with
`ref.read(themeModeProvider.notifier).setMode(ThemeMode.dark)` or
`context.read<ThemeModeCubit>().setMode(ThemeMode.dark)`. It is stored through
`PreferencesService` (`core/services/preferences_service.dart`), a small
wrapper over shared_preferences for any non-secret setting. The locator loads
it before `runApp`, so the first frame already has the saved theme, with no
flash of the wrong one. Tokens stay in `TokenStorage`. With one palette there
is nothing to choose between, so there is no switch either.

Success, warning and info have no slot in `ColorScheme`, so they live in
`AppStatusColors` (`config/theme/app_status_colors.dart`), a `ThemeExtension`
that each `ThemeData` registers. A widget reads `context.statusColors.success`
and gets the right value for the current brightness. `AppToast`, `AppTag` and
`AppBanner` read it, which is what makes them follow a dark theme.

`AppShadows` (`config/theme/app_shadows.dart`) does the same for elevation:
`context.shadows.card` under a card or a floating bar, `context.shadows.overlay`
under a toast, both stronger on a dark theme.

`AppDesign` also carries the motion curves: `curveStandard` for movement on
screen, and `curveEnter` / `curveExit` for things arriving and leaving.

Either way it is reversible, and moarch reads the scope off `app_theme.dart`
rather than remembering it, so `moarch update` keeps regenerating what the
project actually is:

```bash
moarch create theme --dark      # add the dark half (and the switch) to a one-theme project
moarch create theme --no-dark   # drop it again
moarch create theme --dark -d   # ...or just print the diff first
```

The palette and everything reading it are generated against each other, so the
switch is all of those files at once. Files moarch wrote and nobody edited are
rewritten silently; if you have edited one, nothing is written and the diffs are
yours to apply (or `--force`).

## Models

A feature has one data type, and it is a **freezed** class: the model. There is
no separate entity — `data/models/<x>_model.dart` is freezed + json_serializable,
the repository hands it to the state layer as it is, and the screens draw it.
Every field is declared once. Run `fvm dart run build_runner build` after
editing one.

There is no domain layer either. A feature is `data/` (datasources, models,
repository) and `presentation/`, and the dependencies point one way:
`presentation → data`. The repository is one concrete class,
`data/repositories/<x>_repository.dart`, with no interface in front of it and
no `_impl` behind it — a test mocks the class itself, which mocktail does as
readily as an interface. The trade is that a change to a payload's shape
reaches the screens that read it, where an entity layer would have absorbed it
in a mapping.

A model shared by several features — an address, a money amount — belongs in
`lib/core/`, not in whichever feature happened to need it first.

Equality is freezed's, which covers every field. The hand-written `==` this
replaced was keyed on `id` alone, and a multi-step create form builds drafts
that all share an empty id — so every draft compared equal, `Bloc.emit`
short-circuited, and the form quietly lost what had been typed into it.
`copyWith` improves too: freezed's can set a nullable field back to `null`,
which `?? this.x` cannot.

`.empty()` is not something freezed writes, so moarch still does.

### From a JSON sample

Hand `create model` a sample of the payload the API actually returns and the
fields are inferred instead of left as TODOs:

```bash
moarch create model orders order --from-json sample.json
```

```dart
// from {"id": 7, "customer_name": "Ana", "total": 12.5,
//       "created_at": "2026-08-01T10:30:00Z", "tags": ["vip"]}
required int id,
@JsonKey(name: 'customer_name') required String customerName,
required double total,
@JsonKey(name: 'created_at') required DateTime createdAt,
required List<String> tags,     // homogeneous lists keep their element type
```

A key that differs from the Dart name is stated once as a `@JsonKey`, and
json_serializable owns both directions. A top-level JSON *list* is sampled at
its first element — the common shape of a list endpoint's response. A `null` in
the sample can only type as `dynamic` (a null says nothing about its type), and
the command calls those fields out so you can tighten them.

On a Firestore project, add `--doc` when the sample is a document:

```bash
moarch create model works fatura --from-json doc-sample.json --doc
```

That adds `fromDoc` and a `String id` — **including one the sample does not
have**, since a document's id is its name rather than a field of its data. An
`id` the sample typed as something other than `String` is retyped, because
`doc.id` always is one. Without `--doc` you get the nested-value shape, for a
map that lives inside someone else's document.

`--doc` marks a Firestore document root on a `--from-json` model. It
adds `fromDoc` and keeps the id out of the body, since `add()` assigns it after
the write. Leave it off for a value object nested inside a document: one can
carry an `id` of its own and still be a plain map. Either way, on a Firestore
project every `DateTime` gets a `@TimestampConverter()`, because a nested map
lives inside a document just the same — so dates stay sortable and queryable
server-side instead of being stored as ISO text.

## App id

`flutter create my_app` names the app `com.example.my_app` (`com.example.myApp`
on iOS), and Google Play refuses `com.example` ids. `moarch package-name`
replaces it with yours:

```bash
moarch package-name com.acme.shop --dry-run   # list what would change
moarch package-name com.acme.shop             # Android and iOS both get com.acme.shop
moarch package-name com.acme.my_shop          # iOS gets com.acme.myShop: Apple ids cannot hold `_`
moarch package-name com.acme.shop --ios-bundle-id com.acme.Shop   # a different id on iOS/macOS
```

It reads the ids the project declares — `applicationId`, `namespace`,
`MainActivity`'s package, the iOS and macOS bundle ids — and replaces every
mention in the project: Gradle, the Xcode project, entitlements, Linux,
the Windows company name and macOS copyright, `flavorizr.yaml` (flavor
suffixes like `.dev` are kept), fastlane, the deep-link docs, your own code.
`MainActivity.kt` and anything else in its package move to the new package's
folder, in every source set, and the old folders are removed.

Build output and `.fvm/` are skipped. `google-services.json`,
`GoogleService-Info.plist` and `firebase_options.dart` are listed but not
rewritten: they describe the app registered in the Firebase console, so add
the new id there and run `flutterfire configure`. Run `fvm flutter clean`
before the next build. `moarch doctor` notes a project still on `com.example`.

A file that is not UTF-8 text stops the rename before anything is written when
the old id is in it: see [Files moarch cannot read](#files-moarch-cannot-read).

## Flavors

`moarch create flavors` sets up `dev` / `staging` / `prod` — or the names you
pass — through [flutter_flavorizr](https://pub.dev/packages/flutter_flavorizr),
configured so the project keeps **one `main.dart`**: yours, untouched.

It writes `flavorizr.yaml` with the app name and the Android/iOS ids read from
the project (non-production flavors get suffixed ids, so the builds install
side by side) and adds the dev dependency. The `instructions` list in that
file is the point: flavorizr runs only the processors that patch the native
side — no `main_<flavor>.dart` entry points, no replaced `main.dart`. It also
writes, per flavor, an `.env.<flavor>` (git-ignored) and an icon setup, and
`lib/config/env/app_flavor.dart`, an `AppFlavor` enum to read in code.

```bash
moarch create flavors
flutter pub get
dart run flutter_flavorizr    # applies the instructions in flavorizr.yaml
moarch env dev                # .env.dev becomes .env, AppEnv is regenerated
flutter run --flavor dev
```

`--flavor` picks the app and `moarch env` the values: they are compiled in, so
switch both. In VS Code, **Run & Debug** does it for you: the `dev` entry
runs `moarch env dev` through `.vscode/tasks.json`, then starts the app with its
flavor. `moarch env` does nothing when that flavor's values are already compiled
in. A `tasks.json` of your own is left alone, and then so are the values.
Run `moarch create flavors` again after editing `flavorizr.yaml`: it reads the
flavors there and adds what is missing.

With Firebase, use one Firebase project with an app per flavor:

```bash
moarch create firebase-apps <firebase-project-id>   # flutterfire configure, once per flavor
```

flutterfire writes the iOS files only on a Mac.

## Releasing

Every project gets `docs/STORE_RELEASE.md`: App Store Connect and Google Play in
the order that works. Three more options in `moarch init`, all off by default:

- **Landing page, privacy policy and terms** writes `site/`, plain HTML, and a
  workflow that publishes it on GitHub Pages. The policy lists what the project's
  code collects. The pages are drafts, not legal advice: the workflow refuses to
  publish while a `[[placeholder]]` is left. Leave it off when a web team makes
  these pages.
- **Store screenshots** writes a [Maestro](https://docs.maestro.dev) flow and
  [Fastlane](https://docs.fastlane.tools) lanes that take the screenshots on your
  emulator or simulator and upload them (`docs/SCREENSHOTS.md`).
- **Code push** writes a [Shorebird](https://docs.shorebird.dev) workflow for
  Android and `docs/CODE_PUSH.md`. It needs a Shorebird account.

## Staying up to date

Generated code goes stale: the templates keep improving, and a project scaffolded
two versions ago still has the old `app_input.dart` and the old
`validation_service.dart`. `moarch update` closes that gap without ever gambling
with your edits.

```bash
moarch update                # the whole project — refresh what's safe, review the rest
moarch update --list         # every name and group update accepts
moarch update --dry-run      # report only, write nothing
moarch update --diff         # show what would change, line by line
moarch update validation     # one file, on its own
moarch update input button   # or several
moarch update core docs      # or whole groups
```

It covers everything the CLI generates, not just widgets — each addressable on
its own:

| group | what's in it |
| --- | --- |
| `widgets` | the whole `lib/shared/widgets/` kit (`input`, `button`, `toast`…) |
| `core` | `extensions`, `logger`, `constants`, `api-constants`, `action-notifier` / `action-bloc`, `exception`, `main` |
| `network` | `dio-client`, `safe-api-call`, `safe-firebase-call` |
| `security` | `validation`, `secure-storage`, `biometric`, `restore-key-store` |
| `services` | `media-service`, `notifications-service`, `permission-service`, `debouncer`… |
| `config` | `theme`, `env`, `router`, `routes`, `firebase-providers`, `injector` |
| `auth` | the generated auth feature, REST or Firebase, notifier or bloc |
| `docs` | `store-doc`, `ui-kit`, `deploy-checklist`, `security-checklist`, `jks-doc`, `workflow-doc`, `firebase-doc` |
| `workflows` | the GitHub Actions workflows |
| `store` | the site pages, the screenshots flow, `fastfile`, `gemfile` |
| `project` | `analysis-options`, `splash`, `launcher-icons`, `fvmrc`, `widget-test`, `vscode-settings`, `vscode-launch` |
| `ios` | `ios-entitlements`, `ios-profile-entitlements`, `xcode-script` |
| `android` | `proguard`, `restore-key-channel` |

Only files your project actually has are ever touched: `update` refreshes what is
there, it never scaffolds what you chose not to generate. Templates that vary
with your setup — `app_logger.dart` with Crashlytics, `main.dart` with the router
and localization, the auth feature against REST or Firebase — are rebuilt against
the project they're being written into.

It sorts every generated file into one of three buckets:

| | |
| --- | --- |
| **up to date** | already matches the current template — nothing to do |
| **can be refreshed** | moarch wrote it, you never touched it, the template has since changed |
| **needs review** | the template changed *and* so did your copy — listed and diffed, never overwritten |

The distinction comes from `.moarch.yaml`, a manifest written at generation time
recording the moarch version, your init selections, and a hash of every file the
CLI wrote. **Commit it.** Without it moarch can't prove a file is untouched, so
it falls back to treating everything as needing review — safe, just less useful.

Nothing in the third bucket is written unless you pass `--force`, which discards
those edits. Run `git diff` after any update before committing.

### Each major version starts afresh

A major release looks after projects scaffolded by that major. On an older one,
`moarch doctor` still runs its general checks, and `create`, `update` and `api`
stop before writing anything, since today's templates would not compile against
yesterday's layout. Keep using the version that wrote the project
(`dart pub global activate moarch 11.7.1`), or move it over by hand with
`CHANGELOG.md` and set `generated_with` in `.moarch.yaml` to the new major.

## Checking a project

`moarch doctor` looks for the things that break a scaffolded project in practice:

- `build_runner` never run, so `config/env/app_env.g.dart` doesn't exist yet
  (the most common first-run failure)
- both localization approaches installed, leaving `MaterialApp` with two
  competing sets of delegates
- a generated widget whose dependency or pub package was never added — a
  broken import either way
- `go_router` and `config/router/` out of sync
- Firebase half-wired: no `Firebase.initializeApp()` in `main.dart`, a missing
  `google-services.json` / `GoogleService-Info.plist`, `firebase_core` or
  `google_sign_in` absent from `pubspec.yaml`, or `Info.plist` still carrying
  the placeholder Google client ids — each of which fails at runtime, on the
  first call, with an error that doesn't name the step that was missed
- a generated service missing its platform declarations — the camera and
  photo permissions `MediaService` requests, the notification receivers, the
  URL launcher's `<queries>` — which denies or throws at runtime instead
- a REST auth feature without zero-tap sign-in, or with a part of it missing:
  the Kotlin class, its Gradle dependencies, its registration in `MainActivity`
  or its use in the auth repository
- the `com.example` id `flutter create` gave the app, which Google Play
  refuses — a note, since it builds; `moarch package-name <id>` replaces it

Each finding says what to do about it, and `moarch doctor --fix` applies the
mechanical ones — generating a missing widget dependency, adding a missing
package, copying `CLIENT_ID` and `REVERSED_CLIENT_ID` out of
`GoogleService-Info.plist` into `Info.plist`, declaring a service's
permissions, adding the guides and agent skills moarch gained since. Anything that's a genuine choice
(which localization package to drop) is reported and left to you.

### Files moarch cannot read

An editor or a script sometimes saves a project file as UTF-16 or Latin-1.
moarch never guesses at one or converts it: it names every such file it met and
says what to do, which is to save it as UTF-8 text (or, for a property list in
Apple's binary format, `plutil -convert xml1 <file>`). Until then:

| command | what it does |
| --- | --- |
| `doctor` | reports the file, skips the checks that need it and runs the rest; `--fix` leaves out the fixes that need it |
| `update` | leaves the file alone, refreshes the others and exits 1. When it is a file the project's options are read from (`pubspec.yaml`, `app_theme.dart`…) and a template needs it, nothing is written |
| `init`, `api generate` | write nothing until every file they build from is readable; `api generate` only warns about a datasource it could not check |
| `create theme` | writes nothing, since its files only compile together |
| `package-name` | renames nothing when the file declares or mentions the old id, or is about to move with `MainActivity`; warns about any other, a Firebase config or a binary property list, and leaves it alone |

A `.moarch.yaml` that is not UTF-8 text is treated like a missing one, and never
overwritten: save it as UTF-8, or delete it to start over.

## Scopes (bloc)

A route you push, a bottom sheet and a dialog are *siblings* of the screen that
opened them in the Navigator, not children, so `context.read<MatterBloc>()`
from inside them finds nothing. A scope carries the screen's blocs across:

```bash
moarch create scope matter matter                         # every bloc the feature declares
moarch create scope matter matter --parent LawfirmScope   # nested: the lawfirm's blocs travel too
moarch create scope orders orders --blocs OrdersBloc,OrderFiltersCubit
```

That writes `features/<feature>/presentation/scopes/<name>_scope.dart`:

```dart
context.showMatterSheet((_) => const NewTodoSheet());   // a sheet that reads the matter's blocs
context.showMatterDialog((_) => const ConfirmDialog());

context.push(AppRoutes.newDocument, extra: MatterScope.of(context));
GoRoute(
  path: AppRoutes.newDocument,
  builder: (context, state) =>
      (state.extra! as MatterScope).provide(child: const NewDocumentPage()),
)
```

`MatterScope.of(context)` collects the blocs, and `provide(child:)` provides the
*same instances* again with `BlocProvider.value`. Every screen shares one state,
and the screen that created the blocs still closes them. With `--parent`, the
outer scope's blocs are provided around this one's.

For **routes** nested under a screen, the command also prints a `ShellRoute`
that provides the blocs above every child route. Prefer it where it fits:
`extra` is not part of the URL, so a deep link or a web refresh opens a route
with no scope, while a shell's providers are always there. Scopes remain the
tool for sheets and dialogs.

Riverpod has no equivalent to generate: providers live above the Navigator, so
a pushed route already reads the same notifier.

## Tests

Tests are generated from the code the project already has, so they come once a
feature has real methods:

```bash
moarch create tests            # every feature
moarch create tests orders     # one feature
moarch create tests --dry-run  # list what would be written
```

**Unit tests.** One file per notifier, bloc or cubit, under
`test/unit/features/<feature>/`, with mocktail mocks for every dependency and a
success and an error test per action:

- A Riverpod notifier that reads its repository out of the locator
  (`OrdersRepository get _repo => getIt<OrdersRepository>();`) gets the mock
  registered in `getIt` in `setUp`, and `getIt.reset()` in `tearDown`.
  Dependencies read through `ref.read(provider)` are overridden on the
  `ProviderContainer` instead.
- A bloc gets `bloc_test`: its constructor takes the mocks, and each
  `on<Event>` becomes a group that adds a real event. A handler going through
  `runAction` has its failure asserted on `state.errorMessage`, which is where
  `runAction` puts it. A handler that only acts from one state
  (`if (current is! OrdersLoaded) return;`) gets that state as its `seed:`.
- Calls `build()` or the constructor makes are stubbed once in `setUp`. The
  error path throws `const ServerException(message: 'test')`, a real
  `AppException`, so no test-only factory lives in production code. Stubbed
  models are `Model.empty()`; the command says so when one lacks the factory,
  and `moarch create empty-factories` adds it.

**Integration tests.** One file per GET endpoint a remote datasource calls,
under `test/integration/features/<feature>/`, against the real API. The path
may be a literal or an `ApiConstants` field. They check the wiring, not the
data: the test fails only when the server cannot be reached (`NetworkException`
from `safeApiCall`), since an error status still proves the endpoint answers.
`test/integration/dio_helper.dart` builds the client from `AppEnv.baseUrl`. It
is written once and never overwritten, which makes it the place for a test
login.

**Re-running** is how the tests follow the code. Every generated file starts
with a `GENERATED BY moarch` line, and a re-run refreshes those. Delete that
line once you edit a file, and it is left alone (`--force` overwrites anyway).
The first run adds `mocktail` (and `bloc_test`) to `dev_dependencies` if they
are missing.

This replaced the `mogen_unit_tests` and `mogen_integration_tests` packages.
Their output is recognised and refreshed, and `moarch doctor --fix` swaps the
two dev dependencies for mocktail. Running inside moarch rather than as a dev
dependency also means the generator no longer puts `analyzer` in your app,
where it used to collide with freezed and riverpod.

## Make it your own

moarch is a helper built first for my own projects and my coworkers' — the
templates are *our* conventions, and the pub.dev package will keep following
them. When your conventions differ, the intended move is not a feature
request: clone it and make the templates yours.

```bash
git clone https://github.com/SuperMoooo/moarch.git
cd moarch
# edit lib/src/templates/** — every generated file is a plain Dart string
dart pub global activate --source path ./
```

Every template lives under `lib/src/templates/`, one function per generated
file, and the catalogs (`lib/src/utils/widget_catalog.dart` and
`scaffold_catalog.dart`) are the lists of what exists — add an entry there and
`init`, `create widget` and `update` all pick it up. Once activated from your
path, `moarch update` in your projects refreshes toward *your* templates: the
manifest machinery doesn't care whose they are.

## License

MIT © André Montoito
