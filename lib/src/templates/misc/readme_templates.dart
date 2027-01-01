import '../config/flavor_templates.dart';
import 'project_docs_templates.dart';

/// The project README `moarch init` writes at the project root, and the
/// guides under `docs/` that grew out of it.
///
/// The README is the front page: what the project is, how to run it the first
/// time, what it is built with and where things are, then a table of every
/// guide in `docs/`. Each topic — the architecture, state management, flavors,
/// building and releasing, code standards — is a guide of its own
/// ([architectureDoc] and the rest), so the front page stays short enough to
/// read and each guide can be refreshed on its own. It is written for someone
/// who has never touched a Clean Architecture Flutter app, so it explains the
/// reasoning and not only the commands.
///
/// Every section is built from what the project actually has — the stack, the
/// packages, the flavors — so nothing here describes a file that was never
/// generated. The two placeholder sections (the owner line and
/// **Contacts & access**) are the exception: they are `[bracketed]` prompts
/// for the team to fill in, since no amount of detection can know them.
class ReadmeTemplates {
  ReadmeTemplates._();

  /// Returns the README for a project.
  ///
  /// `flavors` in [o] is the flavor set read off `flavorizr.yaml`; empty means
  /// the project has not run `moarch create flavors` yet.
  static String projectReadme(DocsOptions o) {
    final bloc = o.bloc;
    return <String>[
      _header(o.projectName, bloc: bloc),
      _overview(bloc: bloc, withRouter: o.withRouter, withDio: o.withDio),
      _gettingStarted(
        flavors: o.flavors,
        withDio: o.withDio,
        withFirebase: o.withFirebase,
        withLocalization: o.withLocalization,
      ),
      _techStack(
        bloc: bloc,
        withDio: o.withDio,
        withRouter: o.withRouter,
        withFirebase: o.withFirebase,
        withFirestore: o.withFirestore,
        withCrashlytics: o.withCrashlytics,
        withSentry: o.withSentry,
        withAnalytics: o.withAnalytics,
        withMixpanel: o.withMixpanel,
        withFirebaseNotifications: o.withFirebaseNotifications,
        withNotifications: o.withNotifications,
        withLocalization: o.withLocalization,
        withEasyLocalization: o.withEasyLocalization,
        withBiometric: o.withBiometric,
        withLlm: o.withLlm,
        withFirebaseAuthFeature: o.withFirebaseAuthFeature,
        withFlavors: o.flavors.isNotEmpty,
        withLocalCache: o.withLocalCache,
        withSync: o.withSync,
      ),
      _structure(
        bloc: bloc,
        withRouter: o.withRouter,
        withAuthFeature: o.withAuthFeature,
        withFirebase: o.withFirebase,
        withFlavors: o.flavors.isNotEmpty,
        withLocalization: o.withAnyLocalization,
      ),
      _guides(o),
      _contacts(withFirebase: o.withFirebase),
      _links(
        bloc: bloc,
        withDio: o.withDio,
        withRouter: o.withRouter,
        withFirebase: o.withFirebase,
        withLocalization: o.withLocalization,
        withEasyLocalization: o.withEasyLocalization,
        withBiometric: o.withBiometric,
      ),
      _footer,
      // Each section ends with its own `---` rule and no trailing blank line;
      // joining on one puts the blank line between the rule and the next
      // heading, which is what keeps the markdown readable in a plain editor.
    ].join('\n');
  }

  /// `docs/ARCHITECTURE.md`: one piece of data from the API to the screen,
  /// the locator, the errors, and adding a feature.
  static String architectureDoc(DocsOptions o) => _asDoc(
    title: 'Architecture',
    purpose: 'How a feature is put together, and how to add one.',
    sections: [
      _architecture(bloc: o.bloc, withDio: o.withDio),
      _addingAFeature(
        bloc: o.bloc,
        withRouter: o.withRouter,
        withLocalCache: o.withLocalCache,
      ),
    ],
  );

  /// `docs/STATE_MANAGEMENT.md`: the project's stack, step by step.
  static String stateManagementDoc(DocsOptions o) => _asDoc(
    title: 'State management — ${o.bloc ? 'Bloc' : 'Riverpod'}',
    purpose: 'How a screen holds its state.',
    sections: [o.bloc ? _blocGuide() : _riverpodGuide()],
  );

  /// `docs/FLAVORS.md`: the setup walkthrough, or the project's flavors.
  static String flavorsDoc(DocsOptions o) => _asDoc(
    title: 'Flavors & environments',
    purpose: 'Several builds of the same app, side by side.',
    sections: [
      _flavorsSection(
        flavors: o.flavors,
        projectName: o.projectName,
        withFirebase: o.withFirebase,
      ),
    ],
  );

  /// `docs/BUILD_AND_RELEASE.md`: the builds, then CI and its secrets.
  static String buildAndReleaseDoc(DocsOptions o) => _asDoc(
    title: 'Build & release',
    purpose: 'Building each platform, and what CI does with it.',
    sections: [
      _building(flavors: o.flavors),
      _cicd(o),
    ],
  );

  /// `docs/CODE_STANDARDS.md`: the conventions the analyzer cannot check.
  static String codeStandardsDoc(DocsOptions o) => _asDoc(
    title: 'Code standards',
    purpose: 'The conventions every change follows.',
    sections: [_standards(bloc: o.bloc, withDarkTheme: o.withDarkTheme)],
  );

  /// A README-style section turned into a guide of its own: the numbered
  /// `## N. Title` line goes, every `###` becomes a `##`, the closing rule
  /// goes, and the guide gets its title and the link back to the README.
  static String _asDoc({
    required String title,
    required String purpose,
    required List<String> sections,
  }) {
    final body = [
      for (final section in sections)
        section
            .replaceFirst(RegExp(r'^\n?## \d+\. [^\n]*\n'), '')
            .replaceAll(RegExp(r'^### ', multiLine: true), '## ')
            .replaceFirst(RegExp(r'\n---\n$'), '\n')
            .trim(),
    ].join('\n\n');
    return '${ProjectDocsTemplates.header(title, purpose)}\n$body\n';
  }

  /// Section 5 — every guide the project has, one line each.
  static String _guides(DocsOptions o) {
    final rows = [
      for (final doc in ProjectDocsTemplates.all)
        if (doc.applies(o)) '| [${doc.title}](${doc.path}) | ${doc.answers} |',
    ];
    return '''
## 5. Guides

Everything past the first run is in `docs/`, one guide per topic. Start with
**Architecture** and **State management**: the rest make sense after them.

| Guide | What it answers |
|---|---|
${rows.join('\n')}

---
''';
  }

  /// The title block and table of contents.
  static String _header(String projectName, {required bool bloc}) =>
      '''
# 📱 $projectName

> **Last updated:** `[month year]`
> **Owner:** `[name]`
> **Primary platform:** Flutter (iOS & Android)
> **Architecture:** Clean Architecture (data + presentation) + ${bloc ? 'flutter_bloc' : 'Riverpod'} + get_it

This is the front page of the project: what it is, how to get it running and
where everything is. Each topic — the architecture, state, networking, the
release process — has a guide of its own in `docs/`, listed in section 5. It
assumes no prior experience with this codebase or with Clean Architecture.

The scaffolding was generated by [moarch](https://pub.dev/packages/moarch);
everything below describes **this** project, not the generator.

---

## Table of Contents

1. [What this project is](#1-what-this-project-is)
2. [Getting started](#2-getting-started)
3. [Tech stack & tools](#3-tech-stack--tools)
4. [Project structure](#4-project-structure)
5. [Guides](#5-guides)
6. [Contacts & access](#6-contacts--access)
7. [Learning & links](#7-learning--links)

---
''';

  /// Section 1 — the one-screen explanation of what the app is and why the
  /// folders look the way they do.
  static String _overview({
    required bool bloc,
    required bool withRouter,
    required bool withDio,
  }) =>
      '''
## 1. What this project is

A **Flutter** application targeting **iOS** and **Android** from a single Dart
codebase. Everything — screens, business rules, API calls — lives in `lib/`.
The `android/` and `ios/` folders are the native shells Flutter builds into;
you will only open them for signing, permissions and platform configuration.

The code follows a lean **Clean Architecture**, without the domain layer. That
is one idea, applied per feature:

> The screen must not depend on where the data comes from —
> the HTTP client, the database.

So each feature is split into two layers, and the dependency only ever
points one way — the UI knows the data layer, never the reverse:

| Layer | What lives there | May import |
|---|---|---|
| `data` | Models (the one data type a feature has), datasources${withDio ? ' (Dio, secure storage)' : ''} and the **repository** — what the feature can do | `core/`, never Flutter |
| `presentation` | Screens and the ${bloc ? 'blocs' : 'notifiers'} that hold their state | `data` — the models and the repository, never a datasource |

```
presentation ─────► data ─────► the world
     (UI)        (repository)   (API, storage)
```

A ${bloc ? 'bloc' : 'notifier'} asks the **repository** for what it needs and never sees a
datasource, so the screen does not know where the bytes come from${withDio ? ' — swapping REST for\nsomething else touches `data/` only' : ''}. The repository is one concrete class: there
is no `domain/` layer, no interface in front of it and no `_impl` behind it.
A test mocks the class itself, which mocktail does as readily as an
interface.

There is no separate entity either: the **model** is the feature's one data
type, so every field is written once, and the repository hands the screens the
same class the API parsed.

**Why it is worth the extra folders:** a screen that talks to Dio directly
cannot be tested without a network, cannot be reused when the endpoint changes,
and spreads error handling across the UI. A repository between them avoids all
three. `docs/ARCHITECTURE.md` follows one piece of data through every layer.

### Generated, and still refreshable

The scaffold recorded a hash of every file it wrote in `.moarch.yaml`. That
lets the generator tell an untouched file from one you edited:

```bash
moarch update --list   # what is out of date, and what you have edited
moarch update <name>   # refresh a file you never touched
moarch doctor          # check the project for known problems
```

Files you have edited are **never** overwritten without `--force`. Editing
generated code is expected — it is your code from the moment it lands.

---
''';

  /// Section 2 — the first-run walkthrough. Ordered, because step 4 is the one
  /// that turns "it does not compile" into a five-minute problem.
  static String _gettingStarted({
    required List<String> flavors,
    required bool withDio,
    required bool withFirebase,
    required bool withLocalization,
  }) {
    final runFlavor = flavors.isEmpty ? '' : ' --flavor ${flavors.first}';
    return '''
## 2. Getting started

Do this once, in order. Steps 1 and 4 are the two people skip, and then spend
an afternoon on.

### Prerequisites

| You need | Why |
|---|---|
| Git | to clone the repository |
| Homebrew *or* the Dart SDK | only to install FVM, in step 1 |
| Xcode (macOS only) | to build and run on iOS |
| Android Studio | for the Android SDK and an emulator |

### 1. Install FVM, then the pinned Flutter

This project does not run on "whatever Flutter you happen to have". The exact
version is pinned in `.fvmrc`, and **FVM** (Flutter Version Manager) installs
and selects it.

```bash
# macOS / Linux
brew tap leoafarias/fvm && brew install fvm

# any platform, if you already have the Dart SDK
dart pub global activate fvm
```

Then, from the project root:

```bash
fvm install   # downloads the exact version .fvmrc names
fvm use       # links it into .fvm/flutter_sdk
```

From here on **every** Flutter and Dart command is prefixed with `fvm`:

```bash
fvm flutter --version   # this project's Flutter
flutter --version       # whatever is on your PATH — not necessarily the same
```

That prefix is the whole point. A build that works on your machine and fails in
CI is, more often than anything else, two different Flutter versions.
`.vscode/settings.json` already points the Dart extension at
`.fvm/flutter_sdk`, so once `fvm use` has run, F5, hot reload and the analyzer
use the pinned SDK too. `.fvm/` is gitignored, so a fresh clone has to run
`fvm use` once before that path exists.

### 2. Install the dependencies

```bash
fvm flutter pub get
```

### 3. Create your `.env`

Environment values are not committed. `.env.example` is — copy it and fill it
in:

```bash
cp .env.example .env      # Windows: copy .env.example .env
```

${withDio ? '`BASE_URL` is the API this app talks to. Ask the team for the value of the\nenvironment you are working against.\n' : 'Fill in the keys it lists.\n'}
`.env` is gitignored; `.env.example` is not. Never put a real value in the
example file — add a blank key there whenever you add one to `.env`, so the
next person knows it exists at all.

### 4. Run code generation

Three things in this project are generated rather than written:
`lib/config/env/app_env.dart` compiles `.env` in through **envied**, and every
model gets its `.freezed.dart` and `.g.dart` from **freezed** and
**json_serializable**.

```bash
fvm dart run build_runner build
```

Run it again whenever `.env` changes, or whenever you add a field to a model. Until it has run once none of the generated halves exist and the
project will not analyze — which is why `.github/workflows` runs it before
`analyze` and before `test`.

The generated files are gitignored: they are one command away and a
regenerated file is a guaranteed merge conflict.

### 5. Run the app

```bash
fvm flutter devices        # what you can run on
fvm flutter run$runFlavor
```

In VS Code use **Run & Debug** instead — `.vscode/launch.json` already has the
configurations (${flavors.isEmpty ? '`debug`, `profile`, `release`' : 'one per flavor, in debug'}).

### When something goes wrong

| Symptom | Fix |
|---|---|
| `app_env.g.dart` not found, or `_\$XModel` undefined | you skipped step 4 |
| A model's `toJson()` holds an object instead of a map | `build.yaml` is missing or lost its `explicit_to_json` |
| iOS build fails resolving a plugin | plugins come through Swift Package Manager; `fvm flutter clean`, then build again (`cd ios && pod install` only if the project still has a `Podfile`) |
| The analyzer flags things `fvm flutter analyze` does not | run `fvm use`, then reload the window |
| Anything stale or inexplicable | `fvm flutter clean && fvm flutter pub get` |${withFirebase ? '\n| Firebase errors on startup | the console side is not done — see `docs/FIREBASE_SETUP.md` |' : ''}${withLocalization ? '\n| `AppLocalizations` not found | `fvm flutter gen-l10n` |' : ''}
| moarch says a file "is not UTF-8 text" | save it as UTF-8 in your editor and run the command again; moarch never converts it for you |
| A generated file looks wrong | `moarch update --list`, then `moarch update <name>` |

---
''';
  }

  /// Section 3 — the tooling table, then the packages that actually shape how
  /// the code is written. Deliberately curated: `pubspec.yaml` is the full
  /// list, and a README that repeats it goes stale on the next `pub add`.
  static String _techStack({
    required bool bloc,
    required bool withDio,
    required bool withRouter,
    required bool withFirebase,
    required bool withFirestore,
    required bool withCrashlytics,
    bool withSentry = false,
    bool withAnalytics = false,
    bool withMixpanel = false,
    required bool withFirebaseNotifications,
    required bool withNotifications,
    required bool withLocalization,
    required bool withEasyLocalization,
    required bool withBiometric,
    bool withLlm = false,
    required bool withFirebaseAuthFeature,
    required bool withFlavors,
    required bool withLocalCache,
    required bool withSync,
  }) {
    final packages = StringBuffer();
    void row(String name, String what) => packages.writeln(
      '| [`$name`](https://pub.dev/packages/$name) | $what |',
    );

    if (bloc) {
      row('flutter_bloc', 'State management — see `docs/STATE_MANAGEMENT.md`.');
      row('bloc', 'The pure-Dart half, so blocs import no Flutter.');
      row(
        'equatable',
        'Value equality on states and events. Without it every emit repaints.',
      );
    } else {
      row(
        'flutter_riverpod',
        'State management — see `docs/STATE_MANAGEMENT.md`.',
      );
    }
    row(
      'get_it',
      'The service locator. Repositories and services are registered in `lib/config/di/`, one file per layer, and read back with `getIt<T>()`.',
    );
    row(
      'envied',
      'Compiles `.env` values into `app_env.dart` instead of shipping the file.',
    );
    row(
      'freezed_annotation',
      'Marks the models. `freezed` (dev) writes the constructor, `copyWith` and an equality covering every field.',
    );
    row(
      'json_annotation',
      'Marks the models\' JSON. `json_serializable` (dev) writes `fromJson` and `toJson` from the field list.',
    );
    if (withDio) {
      row(
        'dio',
        'The HTTP client. Configured in `lib/core/network/dio_client.dart`.',
      );
      row('dio_smart_retry', 'Retries failed requests on transient errors.');
    }
    if (withLocalCache) {
      row(
        'drift',
        "The offline-first cache — `lib/core/database/`. A feature's repository saves what it fetches there, the screen follows it, and offline it answers from it. `drift_dev` (dev) generates the database.",
      );
    }
    if (withSync) {
      row(
        'workmanager',
        'Sends the queue of offline writes (`lib/core/sync/`) every ~15 minutes while the app is closed — see `docs/SYNC_SETUP.md`.',
      );
    }
    row(
      'flutter_secure_storage',
      'Keychain / Keystore-backed storage — where tokens go, never `SharedPreferences`.',
    );
    if (withRouter) {
      row(
        'go_router',
        'Declarative routing with an auth-aware redirect — `lib/config/router/`.',
      );
    }
    row('connectivity_plus', 'Detects the device being offline.');
    row(
      'logger',
      'Structured logging — wrapped by `lib/core/utils/app_logger.dart`.',
    );
    row(
      'skeletonizer',
      'Turns a laid-out screen into its own loading skeleton.',
    );
    row('intl', 'Date, number and currency formatting.');
    row('permission_handler', 'Runtime permission requests.');
    row('flutter_native_splash', 'Generates the native splash screen.');
    row(
      'flutter_launcher_icons',
      'Dev dependency. Makes the app icon in every size from one image.',
    );
    if (withFirebase) {
      row(
        'firebase_core',
        'Firebase initialisation — see `docs/FIREBASE_SETUP.md`.',
      );
    }
    if (withFirebaseAuthFeature) {
      row('firebase_auth', 'Email/password and Google sign-in.');
      row('google_sign_in', 'The Google half of the sign-in flow.');
    }
    if (withFirestore) row('cloud_firestore', 'The document database.');
    if (withCrashlytics) {
      row(
        'firebase_crashlytics',
        'Crash reporting, wired into the app-wide error handlers.',
      );
    }
    if (withSentry) {
      row(
        'sentry_flutter',
        'Error reporting, tagged with the request ID — `SENTRY_DSN` at build time.',
      );
      if (withDio) {
        row('sentry_dio', 'Each Dio call as a Sentry span.');
      }
    }
    if (withMixpanel) {
      row(
        'mixpanel_flutter',
        'The second analytics provider — `MIXPANEL_TOKEN` at build time.',
      );
    }
    if (withAnalytics) {
      row(
        'firebase_analytics',
        'Events and screen views, behind `AnalyticsService`.',
      );
    }
    if (withFirebaseNotifications) {
      row('firebase_messaging', 'Push notifications (FCM).');
    }
    if (withNotifications) {
      row('flutter_local_notifications', 'Notifications scheduled on-device.');
    }
    if (withBiometric) row('local_auth', 'Face ID / fingerprint unlock.');
    if (withLlm) {
      row(
        'flutter_edge_ai',
        'An on-device language model (Gemma 4, LiteRT-LM), downloaded on '
            'first run.',
      );
    }
    if (withEasyLocalization) {
      row(
        'easy_localization',
        'Translations from JSON in `assets/translations/`.',
      );
    }
    if (withFlavors) {
      row(
        'flutter_flavorizr',
        'Dev dependency. Generates the native flavor configuration — see `docs/FLAVORS.md`.',
      );
    }
    row('build_runner', 'Dev dependency. Runs the code generators.');
    row(
      'mocktail',
      'Dev dependency. The mocks in the tests `moarch create tests` writes.',
    );
    if (bloc) {
      row(
        'bloc_test',
        "Dev dependency. `blocTest` for a bloc's generated tests.",
      );
    }
    row(
      'flutter_lints',
      'Dev dependency. The lint set `analysis_options.yaml` builds on.',
    );
    if (bloc) {
      row(
        'bloc_lint',
        "Dev dependency. The bloc team's own rules — run with `bloc lint .`.",
      );
    }

    return '''
## 3. Tech stack & tools

| Tool | Purpose | Link |
|---|---|---|
| Flutter | The UI framework — one codebase, both platforms | [flutter.dev](https://flutter.dev) |
| Dart | The language | [dart.dev](https://dart.dev) |
| FVM | Pins the Flutter version this project builds with | [fvm.app](https://fvm.app) |
| VS Code / Android Studio | Editor and debugger | — |
| Xcode | iOS builds, signing and simulators (macOS only) | Mac App Store |
| Android Studio | Android SDK, emulator, build tools | — |
| Git | Version control | — |
| GitHub Actions | CI and release builds — `.github/workflows/` | [docs](https://docs.github.com/actions) |${withFirebase ? '\n| Firebase | Backend services — see `docs/FIREBASE_SETUP.md` | [console](https://console.firebase.google.com) |' : ''}
| Figma | `[link to the design file]` | — |

### Packages

Everything comes from [pub.dev](https://pub.dev) and is declared in
`pubspec.yaml` with a version constraint — never an unbounded one, so a
`pub get` cannot walk the project onto a major release nobody asked for.

These are the ones that shape how the code is written; `pubspec.yaml` is the
complete list.

| Package | What it does here |
|---|---|
${packages.toString().trimRight()}

---
''';
  }

  /// Section 4 — the annotated tree. Only folders the project actually has
  /// are listed, so nothing here points at a path that was never generated.
  static String _structure({
    required bool bloc,
    required bool withRouter,
    required bool withAuthFeature,
    required bool withFirebase,
    required bool withFlavors,
    required bool withLocalization,
  }) {
    final feature = withAuthFeature ? 'auth' : 'profile';
    final presentation = bloc
        ? '''│       └── presentation/
│           ├── <screen>/                # one folder per screen
│           │   ├── <x>_bloc.dart        # with its _event and _state
│           │   ├── <x>_page.dart        # the route target: provides the bloc
│           │   ├── <x>_view.dart        # the screen itself
│           │   └── widgets/             # its sections (header, list item…), one per file
│           └── shared/                  # what several of its screens use'''
        : '''│       └── presentation/
│           ├── <screen>/                # one folder per screen
│           │   ├── <x>_notifier.dart    # the AsyncNotifier
│           │   ├── <x>_state.dart       # its immutable state class
│           │   ├── <x>_view.dart        # the screen itself
│           │   └── widgets/             # its sections (header, list item…), one per file
│           └── shared/                  # what several of its screens use''';

    return '''
## 4. Project structure

```
lib/
├── config/                          # How the app is wired together
│   ├── di/                           # get_it registrations, one file per layer
│   ├── env/app_env.dart             # the compiled-in .env values
│   ├── theme/app_theme.dart         # colours, typography, component themes
${withRouter ? '│   ├── router/                      # every path, the GoRouter setup${withAuthFeature ? ', the auth redirect' : ''}\n' : ''}${withFirebase ? '│   ├── firebase/                    # Firebase instances, behind providers\n' : ''}│   └── ...
├── core/                            # Shared by every feature, owned by none
│   ├── constants/                   # App and API constants
│   ├── errors/app_exception.dart    # the one error type the UI ever sees
│   ├── network/                     # HTTP client + the safe call wrappers
│   ├── security/                    # secure storage, validation, biometrics
│   ├── services/                    # notifications, media, permissions, …
│   └── utils/                       # logger, extensions${bloc ? ', AppStatus + runAction, AppBlocObserver' : ', runAction'}
├── features/                        # One folder per feature — the app itself
│   └── $feature/
│       ├── data/
│       │   ├── datasources/             # where the bytes actually come from
│       │   ├── models/                  # the feature's data type, + fromJson / toJson
│       │   └── repositories/            # what the UI calls
$presentation
├── shared/
│   ├── widgets/                     # The UI kit — see docs/UI_KIT.md
│   └── views/                       # Screens that belong to no feature
${withLocalization ? '├── l10n/                            # Translation files\n' : ''}└── main.dart                        # the entry point
```

At the root:

| Path | What it is |
|---|---|
| `pubspec.yaml` | Dependencies and the app version |
| `.fvmrc` | The pinned Flutter version — see section 2 |
| `.env` / `.env.example` | Environment values; the first is gitignored, the second is not |
| `analysis_options.yaml` | The lint contract — see `docs/CODE_STANDARDS.md` |
| `.moarch.yaml` | Hashes of every generated file, so `moarch update` knows what you edited |
| `flutter_native_splash.yaml` | Native splash configuration |
| `flutter_launcher_icons.yaml` | The app icon, made from `assets/brand/launcher/icon.png` |${withFlavors ? '\n| `flavorizr.yaml` | The flavor definitions — see `docs/FLAVORS.md` |' : ''}
| `assets/` | Brand files, fonts, icons and images — see `assets/README.md` |
| `docs/` | The guides — see section 5 |
| `.github/workflows/` | CI and release builds — see `docs/BUILD_AND_RELEASE.md` |
| `android/` `ios/` | The native shells: signing, permissions, platform config |
| `test/` | `unit/` and `integration/` |

Two rules keep those folders meaningful:

- **`core/` holds no feature logic, `shared/widgets/` holds no business logic.**
  If two features need it and it draws pixels, it is a shared widget; if it does
  not, it is in `core/`.
- **A widget composes into a screen; a view *is* one.** `shared/widgets/` holds
  the pieces, `shared/views/` the whole routes that answer to no feature — the
  same line a feature draws between a screen's folder and its `widgets/`.
- **A feature never imports another feature's `data/` layer.** If two features
  need the same data, the repository belongs to whichever owns it, and the other
  depends on that repository.

---
''';
  }

  /// Section 5 — one piece of data traced from the API to the screen, which is
  /// the only way the folders stop looking like ceremony.
  static String _architecture({required bool bloc, required bool withDio}) =>
      '''
## 5. How the architecture works

Follow one piece of data from the server to the screen. This is a `profile`
feature; every feature in `lib/features/` has the same shape.

### `data/` — the model, the datasource and the repository

A **model** is the feature's one data type — what the screens draw, and the
payload as it comes over the wire:

```dart
// lib/features/profile/data/models/profile_model.dart
@freezed
abstract class ProfileModel with _\$ProfileModel {
  const ProfileModel._();

  const factory ProfileModel({
    required String id,
    required String name,
  }) = _ProfileModel;

  factory ProfileModel.fromJson(Map<String, dynamic> json) =>
      _\$ProfileModelFromJson(json);
}
```

Freezed writes the constructor, `copyWith`, `==` and `hashCode` from that field
list, so equality covers **every** field — which is what the state layer runs
on. json_serializable writes `fromJson` / `toJson` from the same list, and
`build.yaml` renames every field to snake_case: `createdAt` reads and writes
`created_at` with no annotation. Only a key that is not snake_case needs saying
once, with `@JsonKey(name: 'createdAt')`.

There is no second class to keep in step. A field you add here is in the parsed
payload and on the screen, with no mapping in between. The other half of the
class is code-generated: after editing a model run

```bash
fvm dart run build_runner build
```

A **datasource** is where the bytes come from${withDio ? ' — an HTTP call through the shared\nDio client' : ''}. The **repository** is what the
feature can do: the one class the ${bloc ? 'bloc' : 'notifier'} calls, deciding which datasource
answers and handing back models:

```dart
// lib/features/profile/data/repositories/profile_repository.dart
class ProfileRepository {
  const ProfileRepository(this._remote);

  final ProfileRemoteDataSource _remote;

  /// Every profile, as the API lists them.
  Future<List<ProfileModel>> fetchAll() => _remote.fetchAll();
}
```

Nothing under `data/` imports Flutter, so these files can be tested with a
plain `dart test`.

### The wiring: `lib/config/di/`

The locator builds the repository with its datasources. It uses **get_it**:

```dart
getIt.registerLazySingleton<ProfileRepository>(
  () => ProfileRepository(getIt<ProfileRemoteDataSource>()),
);
```

Anywhere else in the app, `getIt<ProfileRepository>()` hands back that
instance — and the caller never builds a datasource itself.

- `registerLazySingleton` — built on first use, one instance for the app's life.
  The default for repositories and services.
- `registerFactory` — a new instance every call.

The registrations are one file per layer, so none of them grows with the app:

| file | holds |
| --- | --- |
| `injector.dart` | `getIt`, and `setupInjector()` calling the registrars below. Nothing else. |
| `external_module.dart` | The instances that are not ours: the HTTP client, the Firebase handles, the platform keystore. |
| `core_module.dart` | The services under `lib/core` — permissions, media, notifications. |
| `data_module.dart` | Datasources and repositories, one block per feature. |${bloc ? '\n| `presentation_module.dart` | The blocs. |' : ''}

`setupInjector()` calls them in that order, but the order is a readability
choice: every registration is lazy, so a layer may depend on one registered
after it.${bloc ? '' : '''

There is no presentation module: a notifier needs the `Ref` Riverpod owns, so
it lives behind its provider and reads what it depends on out of the locator.
Riverpod holds the state; get_it holds everything the state is built from.'''}

> ⚠️ `data_module.dart`${bloc ? ' and `presentation_module.dart` each contain a' : ' contains a'}
> `// moarch:registrations` comment. `moarch create feature` inserts new
> registrations directly above ${bloc ? 'them' : 'it'}. Keep the line${bloc ? 's' : ''} where ${bloc ? 'they are' : 'it is'} or the
> tooling has nothing to anchor to.

### Errors: exactly one type reaches the UI

Everything that can fail is funnelled into `AppException`
(`lib/core/errors/app_exception.dart`)${withDio ? ', by the `safeApiCall` wrapper in\n`lib/core/network/`' : ''}. A widget never sees a
`DioException`, a `FirebaseException` or a `SocketException` — it sees an
`AppException` with a `message` written for a person.

```dart
// ✅ the data layer translates, the UI displays
try {
  final profiles = await repository.fetchAll();
  // …
} on AppException catch (e) {
  // e.message is safe to show
}

// ❌ never
try {
  // …
} catch (_) {}                       // a swallowed error is a bug you cannot find
catch (e) { showDialog(text: '\$e'); }  // stack traces are not user-facing
```

`AppException` is sealed, so the kinds below it — `NetworkException`,
`ServerException`, `NotFoundException`, `AuthException`, `CancelledException`,
`UnknownException` — are the whole list, and a `switch` over one is checked for
completeness. Catch the base class wherever all you do is show `message`, which
is most places. Catch a subclass where one failure needs a path of its own:

```dart
try {
  await repository.refresh();
} on NetworkException {
  // offline says nothing about the session — keep it
} on AppException catch (e) {
  // everything else: e.message is safe to show
}
```

Two rules follow from that, and `docs/CODE_STANDARDS.md` repeats them
because they are the ones most often broken:

1. **Never leave a `catch` empty.** Log it or handle it.
2. **Never show a raw error.** Show `AppException.message`.

---
''';

  /// Section 6, Riverpod variant.
  static String _riverpodGuide() => r'''
## 6. State management — Riverpod

Screens do not hold their own state. Each screen has a **notifier** that owns
one immutable **state** object, and the screen watches it.

### The state

An immutable class beside the screen, in
`presentation/list/profile_list_state.dart`:

```dart
class ProfileState implements ActionState<ProfileState> {
  const ProfileState({
    this.items = const [],
    this.isLoadingAction = false,
    this.success,
    this.error,
  });

  final List<ProfileModel> items;
  final bool isLoadingAction;
  final String? success;
  final String? error;

  ProfileState copyWith({...}) => ...;

  @override
  ProfileState copyWithLoading({required bool isLoading}) =>
      copyWith(isLoadingAction: isLoading);

  @override
  ProfileState copyWithError(String message) => copyWith(error: message);
}
```

Immutable means you never change it in place — you build the next one with
`copyWith`. Riverpod compares the old state with the new one to decide what
rebuilds; mutating in place leaves it nothing to compare.

### The notifier

`presentation/list/profile_list_notifier.dart`:

```dart
final profileNotifierProvider =
    AsyncNotifierProvider.autoDispose<ProfileNotifier, ProfileState>(
      ProfileNotifier.new,
    );

class ProfileNotifier extends AsyncNotifier<ProfileState>
    with ActionNotifierMixin<ProfileState> {
  ProfileRepository get _repo => getIt<ProfileRepository>();

  @override
  FutureOr<ProfileState> build() async {
    final items = await _repo.fetchAll();
    return ProfileState(items: items);
  }

  Future<void> rename({required String id, required String name}) => runAction(
    () => _repo.rename(id: id, name: name),
    onDone: (current, _) => current.copyWith(success: 'Saved'),
  );
}
```

Three things worth noticing:

- **`build()` is the initial load, and it is the loading state.** While its
  future runs the provider is `AsyncLoading`; if it throws, `AsyncError`. There
  is no `isLoading` boolean to set or forget.
- **`runAction` is every action after that.** It comes from
  `ActionNotifierMixin` (`lib/core/utils/action_notifier.dart`) and handles the
  loading flag, `AppException` and unknown errors for you. `onDone` gets the
  state once the call is done, with whatever changed on it meanwhile, and what
  the call returned; it returns the state that should follow.
- **The repository comes out of `getIt`, not out of another provider.**
  `injector.dart` owns the data layer; the notifier is the seam between it and
  Riverpod.

### Reading it in a widget

```dart
class ProfileView extends ConsumerWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileNotifierProvider);

    return state.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Text('Something went wrong'),
      data: (profile) => ListView(
        children: [for (final item in profile.items) Text(item.name)],
      ),
    );
  }
}
```

| You want to | Use |
|---|---|
| rebuild when the state changes | `ref.watch(provider)` |
| call a method from a callback | `ref.read(provider.notifier).rename(...)` |
| react without rebuilding (snackbar, navigation) | `ref.listen(provider, ...)` |
| force a reload | `ref.invalidate(provider)` |

> ⚠️ `ref.watch` belongs in `build`, `ref.read` in callbacks — never the other
> way round. Watching inside a callback reads a value that will not update;
> reading inside `build` gives you a screen that never rebuilds.

`ProviderScope` wraps the whole app in `main.dart`. That is what makes every
provider reachable — if a provider throws "no ProviderScope found", something
was mounted above it.

---
''';

  /// Section 6, bloc variant.
  static String _blocGuide() => r'''
## 6. State management — Bloc

Screens do not hold their own state. Each screen has a **bloc**: it receives
**events** and emits **states**. The screen sends events and rebuilds on states.
Nothing else moves between them.

### The events

A sealed family beside the screen, in
`presentation/list/profile_list_event.dart`:

```dart
sealed class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => const [];
}

final class ProfileStarted extends ProfileEvent {
  const ProfileStarted();
}
```

One event is what `moarch create feature` generates. A refresh and a retry are
the same load, so they dispatch `ProfileStarted` again rather than each getting
an event of their own. Add one per *action* the screen takes — a delete, a
submit — not one per way of asking for the same thing.

### The state

**One class per screen**, with the phase as a field. What it carries beyond
the status is your screen's business:

```dart
// core/utils/app_status.dart — shared by every screen
enum AppStatus { initial, loading, success, failure }

class ProfileState extends Equatable implements StatusState<ProfileState> {
  const ProfileState({
    this.status = AppStatus.initial,
    this.errorMessage,
    this.successMessage,
    this.items = const [],           // ← you add this
  });

  final AppStatus status;
  final String? errorMessage;
  final String? successMessage;
  final List<ProfileModel> items;

  ProfileState copyWith({...}) => ...;

  @override
  ProfileState withStatus(AppStatus status, {String? errorMessage}) =>
      copyWith(status: status, errorMessage: errorMessage);

  @override
  List<Object?> get props => [status, errorMessage, successMessage, items];
}
```

One class rather than a sealed state per phase, because the data outlives the
phase. A screen that keeps its list on screen while a save runs leaves the
status on `success` and emits the new data when it lands — with a state class
per phase, that list has to be declared on every phase that can show it, and
the view ends up with a `_body` per shape. Here every status hands the view the
same `ProfileState`.

The status itself is shared (`core/utils/app_status.dart`) rather than declared
per feature, because `AppStatusView` below switches over it — a widget cannot
switch over a type it does not know. A phase that belongs to one screen alone
is a field on that screen's state, not a value on the enum.

`errorMessage` and `successMessage` are **one-shot**: `copyWith` drops them
unless they are passed again, so the state that sets one is the only state that
carries it and a toast fires once instead of on every rebuild. An action that
fails without blanking the screen is
`copyWith(errorMessage: e.message)` with the status left on `success`.

**Equatable is not decoration here.** Bloc drops an `emit` whose state equals
the current one, and `BlocBuilder` rebuilds on the same test. A field left out
of `props` makes two different states compare equal, and the second emit is
dropped — so a new field has to reach three places: the constructor,
`copyWith` and `props`.

### The bloc

```dart
class ProfileBloc extends Bloc<ProfileEvent, ProfileState>
    with ActionBlocMixin<ProfileEvent, ProfileState> {
  ProfileBloc(this._repo) : super(const ProfileState()) {
    on<ProfileStarted>(_onStarted);
    on<ProfileRenamed>(_onRenamed);
  }

  final ProfileRepository _repo;

  Future<void> _onStarted(
    ProfileStarted event,
    Emitter<ProfileState> emit,
  ) =>
      runAction(
        emit,
        () => _repo.fetchAll(),
        onDone: (current, items) => current.copyWith(items: items),
      );

  Future<void> _onRenamed(
    ProfileRenamed event,
    Emitter<ProfileState> emit,
  ) =>
      runAction(
        emit,
        () => _repo.rename(id: event.id, name: event.name),
        onDone: (current, _) => current.copyWith(successMessage: 'Saved'),
      );
}
```

- **`runAction` is every handler.** It comes from `ActionBlocMixin`
  (`lib/core/utils/app_status.dart`) and handles loading, `AppException` and
  unknown errors for you. `onDone` gets the state once the call is done,
  already on `success`, and what the call returned; it returns the state that
  should follow. Where the screen already is decides
  what a failure looks like: with nothing on screen yet it emits `loading`
  first and lands on `failure` (the error screen); over data already on screen
  it emits no `loading` and keeps `success`, setting only `errorMessage` — a
  toast, not a blank screen.
- The repository is a constructor parameter, so a test hands it a fake. The
  locator is what fills it in, in `presentation_module.dart`:
  `getIt.registerFactory<ProfileBloc>(() => ProfileBloc(getIt<ProfileRepository>()))`.
- `emit` is only valid inside a handler, and only while it is still running.
  Emitting after an `await` that outlived the handler throws.
- Blocs import `package:bloc/bloc.dart`, not `flutter_bloc` — they stay pure
  Dart, which is what the `avoid_flutter_imports` rule keeps true.

### Using it in a widget

The **page** provides the bloc; the **view** draws it:

```dart
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => getIt<ProfileBloc>()..add(const ProfileStarted()),
        child: const ProfileView(),
      );
}
```

```dart
BlocBuilder<ProfileBloc, ProfileState>(
  builder: (context, state) => AppStatusView(
    status: state.status,
    message: state.errorMessage,
    onRetry: () => context.read<ProfileBloc>().add(const ProfileStarted()),
    isEmpty: state.items.isEmpty,
    skeleton: (context) => const ProfileSkeleton(),
    builder: (context) => _body(context, state),
  ),
)

// Handed the whole state, whatever the status — so a phase that draws over
// data already loaded needs nothing extra here.
Widget _body(BuildContext context, ProfileState state) => ListView(
      children: [for (final item in state.items) Text(item.name)],
    );
```

`AppStatusView` (`shared/widgets/app_status_view.dart`) owns the three shells
every screen has — the skeleton, the failure screen and the empty state — so
the view names only its body. Written out by hand that is the same `switch`
in every feature you will ever scaffold:

```dart
// what AppStatusView does for you
switch (state.status) {
  AppStatus.initial || AppStatus.loading =>
    Skeletonizer(child: const ProfileSkeleton()),
  AppStatus.failure => ErrorView(message: state.errorMessage, onRetry: ...),
  AppStatus.success when state.items.isEmpty => const EmptyView(),
  AppStatus.success => _body(context, state),
}
```

The skeleton is in the screen's `widgets/` folder, written with the screen: real widgets over fake data, since Skeletonizer
shimmers whatever it is handed. `BoneMock` (`BoneMock.name`,
`BoneMock.words(3)`, `BoneMock.date`…) gives fake strings whose length sets
each bone's width.

> ⚠️ A **refresh** should not set `AppStatus.loading` — that trades the body
> for a skeleton and the screen flickers. Leave it on `success` and emit the
> new data when it arrives; the old data is still on the state to draw.

The one-shot messages go through the listener half:

```dart
BlocConsumer<ProfileBloc, ProfileState>(
  listenWhen: (previous, current) =>
      previous.errorMessage != current.errorMessage ||
      previous.successMessage != current.successMessage,
  listener: (context, state) {
    final error = state.errorMessage;
    if (error != null) AppToast.error(context, error);

    final success = state.successMessage;
    if (success != null) AppToast.success(context, success);
  },
  builder: ...,
)
```

| You want to | Use |
|---|---|
| rebuild on new state | `BlocBuilder` |
| side effect only (snackbar, navigation) | `BlocListener` |
| both at once | `BlocConsumer` |
| send an event | `context.read<ProfileBloc>().add(const ProfileStarted())` |
| read the current state without rebuilding | `context.read<ProfileBloc>().state` |

> ⚠️ `context.watch` belongs in `build`, `context.read` in callbacks — never
> the other way round.

On top of the analyzer, the bloc team's own rules run separately:

```bash
dart pub global activate bloc_tools
bloc lint .
```

They cover file naming, Flutter imports inside a bloc, and public fields on a
state. The ruleset is in `analysis_options.yaml`.

---
''';

  /// Section 7 — the generators, and the five steps that are still yours.
  static String _addingAFeature({
    required bool bloc,
    required bool withRouter,
    required bool withLocalCache,
  }) {
    final stateStep = bloc
        ? '''3. **Hold the screen's state.** Add the fields to `profile_list_state.dart`
   (and to `copyWith` and `props`), add an event to
   `profile_list_event.dart`, register it with `on<ProfileSomething>(...)` in the
   bloc's constructor, and wrap the handler's body in `runAction` so loading
   and errors are handled for you.'''
        : '''3. **Hold the screen's state.** Add the fields to `profile_list_state.dart`
   (and to `copyWith`), then add methods to the notifier — wrap each one in
   `runAction` so loading and errors are handled for you.''';

    return '''
## 7. Adding a feature

The layers are regular enough to generate. From the project root:

```bash
moarch create feature profile
```

That scaffolds `lib/features/profile/` with the layers you tick, registers the
repository in `data_module.dart` above the `// moarch:registrations` anchor${bloc ? '\n(and the bloc in `presentation_module.dart`, above its own)' : ''}, and
generates the presentation layer in this project's stack:
${bloc ? 'the bloc, its sealed event and state families, and the page that provides\nit to the widget tree.' : 'the notifier and the immutable state class it owns.'}

Then the part that is yours:

1. **Describe the data.** Fields on `profile_model.dart`; `fromJson` / `toJson`
   come with them from json_serializable.
2. **Say what the feature can do.** Methods on `profile_repository.dart`,
   with the actual call in the datasource.
$stateStep
4. **Draw it.** Build the view out of `lib/shared/widgets/` rather than raw
   Material widgets — the kit is catalogued in `docs/UI_KIT.md`.
5. **Add the other screens.** `moarch create screen profile edit` writes
   `presentation/edit/` with its own ${bloc ? 'bloc' : 'notifier'} and state${withRouter ? ', and routes it' : ''}. What
   several screens use goes in `presentation/shared/`.
${withRouter ? '6. **Route with parameters.** Each screen already has its `AppRoutes` constant\n   and its `GoRoute`; one that needs an id is in `docs/ROUTING.md`.\n' : ''}
### The other generators

| Command | What it does |
|---|---|
| `moarch create feature <name>` | A whole feature, layers selectable |
| `moarch create screen <feature> <name>` | Another screen: its view, state and ${bloc ? 'bloc' : 'notifier'}, registered and routed |
| `moarch create model <feature> <name>` | A model inside an existing feature (`--from-json` infers its fields from a sample) |${bloc ? '\n| `moarch create bloc <feature> <name>` | A bloc several screens share, in `presentation/shared/` |\n| `moarch create scope <feature> <name>` | Carries a screen\'s blocs to the routes, sheets and dialogs it opens |' : ''}
| `moarch create widget <name>` | A widget from the kit (`docs/UI_KIT.md`) |
| `moarch create empty-factories [feature]` | Injects `.empty()` factories into every model |
| `moarch create tests [feature]` | Unit tests for every state holder, integration tests for every GET endpoint |
| `moarch create theme` | Switches the project between one theme and light + dark |
| `moarch create flavors [names…]` | See `docs/FLAVORS.md` |
| `moarch env [flavor]` | Which `.env.<flavor>` is active, or switches it |
| `moarch package-name <id>` | Sets the app id on every platform in place of `com.example.*`, and moves `MainActivity` to it |${withLocalCache ? '\n| `moarch create table <feature>` | Gives a feature its own drift table, read from its model (`docs/OFFLINE_FIRST.md`) |' : ''}
| `moarch update --list` | Which generated files are out of date, and which you have edited |
| `moarch doctor` | Checks the project for known problems (`--fix` applies what it can) |

### Tests

Once the feature has real methods, `moarch create tests profile` writes its
tests from the code. `docs/TESTING.md` covers what to test and how.

---
''';
  }

  /// Section 8 — flavors. The project usually has none at `init` time, so this
  /// is either the setup path or the per-flavor commands, never both.
  static String _flavorsSection({
    required List<String> flavors,
    required String projectName,
    required bool withFirebase,
  }) {
    final has = flavors.isNotEmpty;
    final list = flavors.map((f) => '`$f`').join(', ');
    final first = has ? flavors.first : 'dev';

    final intro = has
        ? '''This project's flavors are $list, declared in `flavorizr.yaml`. Run one with:

```bash
fvm flutter run --flavor $first
```

Building a particular flavor is in `docs/BUILD_AND_RELEASE.md`.
'''
        : '''This project does **not** have flavors yet. Add them the day it needs more
than one environment installed at a time:

```bash
moarch create flavors dev staging prod
```

It writes `flavorizr.yaml`, an `.env.<flavor>` for each and the files below, and
ends with the commands to run next. Review the app names and ids in
`flavorizr.yaml` before running them. Until then `fvm flutter run` builds the
single app, with the values in `.env`.
''';

    return '''
## 8. Flavors & environments

A **flavor** is the same codebase built as a different app: its own display
name, its own application id / bundle id, its own backend. That is what lets a
`dev` and a `prod` build of $projectName sit on one device at the same time
instead of overwriting each other.

$intro
### How it is put together

[**flutter_flavorizr**](https://pub.dev/packages/flutter_flavorizr) owns the
native side. `flavorizr.yaml` declares the flavors; `dart run flutter_flavorizr`
writes them into:

- `android/app/build.gradle(.kts)` — the `productFlavors` block
- `android/app/src/main/AndroidManifest.xml`
- the iOS xcconfigs, `Info.plist`, and the Xcode build configurations and
  schemes

**There is only one `main.dart`.** No `main_dev.dart` / `main_prod.dart`: the
`instructions` list in `flavorizr.yaml` runs the native processors only and
never touches the entry point. Read the current flavor with
`AppFlavor.current` (`lib/config/env/app_flavor.dart`), an enum, wherever
behaviour has to differ. A build made without `--flavor` counts as
${has ? '`${FlavorTemplates.defaultOf(flavors)}`' : 'production'}.

To add or rename a flavor, edit `flavorizr.yaml`, then:

```bash
moarch create flavors           # reads flavorizr.yaml, adds what is missing
fvm dart run flutter_flavorizr
```

### Each flavor's values

`.env.<flavor>` holds a flavor's `BASE_URL` and keys; `.env` is the one the
build compiles in. Switch with:

```bash
moarch env                 # which one is active
moarch env $first             # .env.$first → .env, then regenerates AppEnv${has ? '\nfvm flutter run --flavor $first' : ''}
```

`--flavor` does not switch the values: running `--flavor prod` right after
`moarch env dev` builds the production app against the dev backend. None of
these files is committed, only `.env.example`.

**Debugging from the editor.** In VS Code the `$first` entry does both: it
runs the `moarch: env $first` task of `.vscode/tasks.json`, then starts the app
with `--flavor $first`. The task takes a moment only when a value changed. It
needs `moarch` on your PATH. Change a value in `.env.$first`, not in `.env`, and
start the session again: a hot reload does not pick it up. In Android Studio, set
**Build flavor** in the run configuration and run `moarch env $first` before you
switch flavor.

### An icon per flavor

`moarch create flavors` writes a `flutter_launcher_icons-<flavor>.yaml` for
each flavor. Put a 1024x1024 PNG at `assets/brand/launcher/<flavor>.png` for each, then:

```bash
fvm dart run flutter_launcher_icons
```

Android picks each icon up from the flavor's own source set, and iOS from its
`AppIcon-<flavor>` set, which `flavorizr.yaml` points each scheme at.

### What catches people out

- **Suffixed ids.** Every non-production flavor gets its id suffixed
  (`com.example.app.dev`). That suffix is exactly what makes side-by-side
  installs possible — do not "tidy" it away.${withFirebase ? '\n- **Firebase is keyed by application id.** One Firebase project, one app per\n  flavor in it: `moarch create firebase-apps <firebase-project-id>` registers\n  them and puts each config file where its flavor reads it. Run it on a Mac for\n  iOS. Keep `Firebase.initializeApp()` without options: the native file decides\n  which app it is.' : ''}
- **`.vscode/launch.json`** gets its flavored entries from `moarch create
  flavors`. They fail with "Could not find product flavor" / "does not define
  custom schemes" until flavorizr has actually run. After it has, a run without
  a flavor is the one that fails, so the plain entries are gone.
- **CI builds a flavor too.** `moarch update workflows` after adding or
  renaming one: the build workflows then ask which flavor to build. A secret
  named for a flavor (`BASE_URL_${first.toUpperCase()}`, `IOS_PROVISIONING_PROFILE_BASE64_${first.toUpperCase()}`) is used for it,
  and the plain one for the rest.
- **Flavors are not `.env`.** Flavors change *which app* is built; `.env`
  changes *the values it is built with*. That is why there is one per flavor.

---
''';
  }

  /// Section 9 — the build commands and where the artefacts land.
  static String _building({required List<String> flavors}) {
    final has = flavors.isNotEmpty;
    final flavor = has ? flavors.last : 'prod';
    final flag = has ? ' --flavor $flavor' : '';
    final debugFlag = has ? ' --flavor ${flavors.first}' : '';
    final apk = has ? 'app-$flavor-release.apk' : 'app-release.apk';
    return '''
## 9. Building the app

| Mode | Command | When |
|---|---|---|
| debug | `fvm flutter run$debugFlag` | day to day — this is the one with hot reload |
| profile | `fvm flutter run$flag --profile` | measuring jank; never measure it in debug |
| release | `fvm flutter run$flag --release` | checking real performance and size |

### Android

```bash
fvm flutter build apk$flag --release
# → build/app/outputs/flutter-apk/$apk

fvm flutter build appbundle$flag --release
# → build/app/outputs/bundle/${has ? '${flavor}Release/app-$flavor' : 'release/app'}-release.aab
```

The **APK** is for sideloading and QA; the **AAB** is what Google Play accepts.
${has ? 'With flavors the artefact name carries the flavor, which is how you tell two\nbuilds apart on a shared drive.\n' : ''}
A release build has to be **signed** or it installs nowhere. Generating the
keystore and wiring it into Gradle is `docs/GENERATE_JKS_FILE.md`.

### iOS

Needs a Mac with Xcode — or the GitHub Actions workflow below, which is there
precisely so that a Mac is not required.

```bash
fvm flutter build ipa$flag --release
# → build/ios/ipa/*.ipa
```

Distribute it with Transporter or Xcode's Organizer. Producing the signing
certificate and the provisioning profile — including without a Mac — is
`docs/STEPS_FOR_WORKFLOW.md`.

### Version and build number

`version:` in `pubspec.yaml` is both: `1.4.2+37` is version `1.4.2`, build
`37` (Android's `versionCode`, iOS's `CFBundleVersion`). Both stores refuse a
build number they have seen, so raise it before every upload:

```bash
moarch release bump patch --changelog   # 1.4.2+37 → 1.4.3+38, CHANGELOG entry
moarch release bump build               # 1.4.2+37 → 1.4.2+38, a rebuild
```

`major`, `minor` and `patch` raise the build number too.

### Before shipping

The first release has an order that works: `docs/STORE_RELEASE.md`. Then two
checklists, both written to be worked through rather than read:

- `docs/CHECKLIST_BEFORE_DEPLOYMENT.md` — everything a release needs.
- `docs/SECURITY_BEFORE_DEPLOYMENT.md` — the security review, mapped to the
  OWASP Mobile Top 10.

---
''';
  }

  /// Section 10 — the workflows and the secrets they read. The base64 recipes
  /// themselves stay in `docs/STEPS_FOR_WORKFLOW.md`; duplicating them here
  /// would guarantee the two copies drift.
  static String _cicd(DocsOptions o) {
    if (!o.withWorkflows) {
      return '''
## 10. CI/CD & GitHub secrets

This project has no GitHub Actions workflows. If you add them, the secrets and
the signing material they need are documented in
`docs/STEPS_FOR_WORKFLOW.md` (iOS certificate, provisioning profile, base64
encoding) and `docs/GENERATE_JKS_FILE.md` (the Android keystore).

---
''';
    }
    return '''
## 10. CI/CD & GitHub secrets

These workflows live in `.github/workflows/`:

| Workflow | File | Runs on | What it does |
|---|---|---|---|
| CI | `unified_workflow.yml` | push to `main`/`develop`, PRs to `main` | format check, analyze, unit and widget tests, then integration tests; a secret scan of the git history and a CVE check of `pubspec.lock` |
| CSA | `csa.yml` | release tags (`v*`) and manual | SBOM and licence report — never on a schedule |
| Build IOS IPA | `build_ipa.yml` | manual | signs and builds the IPA (development, ad hoc or App Store), keeps it and its debug symbols as artifacts, and with an App Store Connect key uploads it to TestFlight |${o.withAndroidWorkflow ? '\n| Build Android App Bundle | `build_aab.yml` | manual | signs and builds the AAB, keeps it and its debug symbols as artifacts, and with a Play service account uploads it to the internal track |' : ''}${o.withCodePush ? '\n| Shorebird (Android) | `shorebird.yml` | manual | a release that can be patched, or a patch for one (`docs/CODE_PUSH.md`) |' : ''}${o.withLandingSite ? '\n| Publish site | `site.yml` | manual | puts `site/` on GitHub Pages (`docs/STORE_RELEASE.md`) |' : ''}

Each action is pinned to a commit; `.github/dependabot.yml` proposes the next
versions once a month.

"Manual" means **Actions → the workflow → Run workflow**. The build workflows
check for their secrets first, on a cheap Linux runner, and **skip cleanly**
when they are missing — so a fresh clone or a fork stays green until signing
is set up. A newer push cancels the CI run still going for the same branch.

${o.withAndroidWorkflow ? '''
The Android build needs the signing config in `android/app/build.gradle.kts`
(`docs/GENERATE_JKS_FILE.md`) and says so when it is missing. Google Play takes
uploads from it once a first bundle was uploaded by hand.
''' : '''
There is no Android workflow here: build with
`fvm flutter build appbundle --release` on your machine, or add it with
`moarch doctor --fix`.
'''}
### The secrets

Repository → **Settings → Secrets and variables → Actions**.

| Secret | Used by | Value |
|---|---|---|
| `BASE_URL` | all workflows | the API base URL compiled into the build |
| `IOS_P12_BASE64` | `build_ipa` | base64 of your `.p12` (certificate + private key) |
| `IOS_P12_PASSWORD` | `build_ipa` | the password you set when exporting the `.p12` |
| `IOS_PROVISIONING_PROFILE_BASE64` | `build_ipa` | base64 of your `.mobileprovision` |
| `IOS_TEAM_ID` | `build_ipa` | your Apple Developer Team ID |
| `APP_STORE_CONNECT_KEY_ID` | `build_ipa`, TestFlight only | the App Store Connect API key's id |
| `APP_STORE_CONNECT_ISSUER_ID` | `build_ipa`, TestFlight only | its issuer id |
| `APP_STORE_CONNECT_KEY_BASE64` | `build_ipa`, TestFlight only | base64 of its `AuthKey_<id>.p8` |${_buildSecrets(o)}

**Why base64?** A GitHub secret holds text, and a `.p12`, a `.mobileprovision`
and a `.jks` are binary files. Base64 is how a binary becomes a secret: the
workflow decodes it back into a file on the runner, imports it into a temporary
keychain, and that keychain dies with the job.

### Where the step-by-step lives

- **`docs/STEPS_FOR_WORKFLOW.md`** — every secret in the table, produced from
  scratch. The iOS half walks through generating the private key, the signing
  request, converting Apple's `.cer`, bundling the `.p12` and creating the
  provisioning profile **with OpenSSL, so no Mac is needed**, and ends with the
  exact PowerShell one-liners that base64 the `.p12` and the
  `.mobileprovision`.
- **`docs/GENERATE_JKS_FILE.md`** — the Android release keystore and its
  base64.${o.withFirebase ? '\n- Push notifications add one ordering trap: the Push Notifications capability\n  has to be enabled on the App ID **before** the provisioning profile is\n  generated, or codesigning fails on a missing `aps-environment` entitlement.\n  `docs/STEPS_FOR_WORKFLOW.md` covers it.' : ''}

> 🔐 The `.p12`, the `.mobileprovision` and the `.jks` are **never** committed.
> They belong in the password manager and in GitHub secrets, nowhere else.

---
''';
  }

  static String _buildSecrets(DocsOptions o) {
    final builds = o.withAndroidWorkflow
        ? '`build_ipa`, `build_aab`'
        : '`build_ipa`';
    return [
      if (o.withAndroidWorkflow) ...[
        '| `ANDROID_KEYSTORE_BASE64` | `build_aab` | base64 of your `.jks` |',
        '| `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS` | `build_aab` | the values in `android/key.properties` |',
        '| `PLAY_SERVICE_ACCOUNT_JSON` | `build_aab`, Google Play only | the service account\'s JSON key |',
      ],
      if (o.withSentry) ...[
        '| `SENTRY_DSN` | $builds | where the app reports errors; without it the build reports nothing |',
        '| `SENTRY_AUTH_TOKEN`, `SENTRY_ORG`, `SENTRY_PROJECT` | $builds, symbols only | uploads the build\'s debug symbols |',
      ],
      if (o.withMixpanel)
        '| `MIXPANEL_TOKEN` | $builds | the Mixpanel project; without it events only reach Firebase |',
      if (o.withCodePush)
        '| `SHOREBIRD_TOKEN` | `shorebird` | the API key of a Shorebird service account |',
    ].map((row) => '\n$row').join();
  }

  /// Section 11 — the conventions the analyzer cannot check for you.
  static String _standards({required bool bloc, required bool withDarkTheme}) =>
      '''
## 11. Code standards

### Naming

| Element | Convention | Example |
|---|---|---|
| Files and folders | `snake_case` | `profile_view.dart` |
| Classes, enums, extensions | `PascalCase` | `Profile${bloc ? 'Bloc' : 'Notifier'}` |
| Variables and methods | `camelCase` | `fetchProfile()` |
| Private members | leading `_` | `_repo`, `_onSaved` |
| Constants | `camelCase` | `defaultPadding` |

### Widgets

- **Split a screen by section, not by widget.** When a `build` method grows a
  section — a header, a summary card, a list item, a form, a footer — extract
  it as a widget class, not as a `Widget _buildHeader()` method. A class gets
  its own `const` constructor and its own rebuild boundary; a method is
  rebuilt with its parent every time.
- **One section per file.** The class is public and lives in the screen's
  `widgets/` folder (`profile_header.dart` → `ProfileHeader`), never as a
  private `_ProfileHeader` at the bottom of the view. A widget a second screen
  needs moves to `presentation/shared/widgets/`, one a second feature needs to
  `lib/shared/widgets/`.
- **A single kit widget is not a section.** One `AppInput`, one `AppButton`
  or a styled `Text` stays inline where it is used: a feature widget that
  only wraps it moves a line to another file and gains nothing. Extract a
  part when it has a name, its own data, or repeats (a list item).
- **`const` wherever it compiles.** A `const` widget is skipped entirely on
  rebuild.

```dart
const AppButton(label: 'Save');   // ✅
AppButton(label: 'Save');         // ❌ when it could have been const
```

- **Reach for `lib/shared/widgets/` before Material.** The kit is catalogued in
  `docs/UI_KIT.md`, and `moarch create widget <name>` adds one on demand.${withDarkTheme ? '\n- **Never hard-code a `Color`.** The palette has a dark half; a literal colour\n  does not follow it. Take colours from the theme or from `AppDesign`.' : ''}

### Errors

- Never leave a `catch` empty — log it or handle it. A swallowed exception is a
  bug nobody can find.
- Never show a raw error or a stack trace in the UI. Catch `AppException` and
  show its `message`.
- Translate at the boundary: the datasource turns transport errors into
  `AppException`, so the UI has one type to handle. `docs/ARCHITECTURE.md`
  has the pattern.

### Before every commit

```bash
fvm dart format .
fvm flutter analyze
fvm flutter test
```

The CI workflow checks formatting, runs the analyzer and runs the tests, and
fails the build on any of them — so running all three locally only ever saves a
round trip. The rules themselves are in `analysis_options.yaml`.${bloc ? "\n\n`bloc lint .` is separate: the bloc team's ruleset is not part of CI, and\n`docs/STATE_MANAGEMENT.md` has the one-time setup it needs." : ''}

---
''';

  /// Section 12 — the part no detection can fill in. Deliberately shipped as
  /// `[bracketed]` prompts: a blank table gets skipped, a bracketed one gets
  /// noticed.
  static String _contacts({required bool withFirebase}) =>
      '''
## 6. Contacts & access

> 🔐 **Passwords and tokens must never be stored in this file.** It is in the
> repository; the repository is not a vault.

### Accounts

| Service | Account / email | Where the password lives |
|---|---|---|
| Git repository | `[username]` | `[password manager]` |
| Google Play Console | `[email]` | `[password manager]` |
| Apple Developer / App Store Connect | `[email / Apple ID]` | `[password manager]` |${withFirebase ? '\n| Firebase | `[email]` | `[password manager]` |' : ''}

### Certificates & keys

| Item | Where it lives |
|---|---|
| Android keystore (`.jks`) | `[password manager / secure storage]` |
| Keystore passwords and alias | `[password manager]` |
| iOS certificate (`.p12`) and its password | `[password manager]` |
| Provisioning profiles (`.mobileprovision`) | `[password manager]` |
| API keys | `[.env, and GitHub secrets for CI]` |

> ⚠️ **Never commit** keystores, certificates, provisioning profiles, `.env` or
> API keys. `.gitignore` covers the usual ones; it cannot cover a file you
> renamed.

### People

| Role | Name | Contact |
|---|---|---|
| Mobile developer | `[name]` | `[email]` |
| Backend / API | `[name]` | `[email]` |
| Design | `[name]` | `[email]` |
| Product owner / manager | `[name]` | `[email]` |

---
''';

  /// Section 13 — where every other document is, and the reading order for
  /// someone new to Flutter.
  static String _links({
    required bool bloc,
    required bool withDio,
    required bool withRouter,
    required bool withFirebase,
    required bool withLocalization,
    required bool withEasyLocalization,
    required bool withBiometric,
  }) {
    final stateDocs = bloc
        ? '- [Bloc library](https://bloclibrary.dev) — concepts, testing, the naming conventions this project follows'
        : '- [Riverpod](https://riverpod.dev) — providers, `AsyncValue`, and when to watch vs. read';

    return '''
## 7. Learning & links

### If Flutter is new to you

Read these in order — a day, and the rest of this file will read easily:

1. [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
   — a couple of hours, hands on.
2. [Introduction to widgets](https://docs.flutter.dev/ui/widgets-intro) — why
   everything is a widget, and what stateless vs. stateful means.
3. [Effective Dart](https://dart.dev/effective-dart) — the style the analyzer
   enforces here.
4. ${bloc ? '[Bloc: core concepts](https://bloclibrary.dev/bloc-concepts/)' : '[Riverpod: getting started](https://riverpod.dev/docs/introduction/getting_started)'}
   — then re-read `docs/STATE_MANAGEMENT.md`.
5. [Flutter Cookbook](https://docs.flutter.dev/cookbook) — the recipe you need,
   when you need it.

### Reference

- [Flutter documentation](https://docs.flutter.dev) · [API reference](https://api.flutter.dev)
- [Dart documentation](https://dart.dev/guides) · [pub.dev](https://pub.dev)
$stateDocs
- [get_it](https://pub.dev/packages/get_it) — the service locator behind `config/di/`${withDio ? '\n- [Dio](https://pub.dev/packages/dio) — the HTTP client' : ''}${withRouter ? '\n- [go_router](https://pub.dev/packages/go_router) — routing and redirects' : ''}${withFirebase ? '\n- [Firebase for Flutter](https://firebase.google.com/docs/flutter/setup)' : ''}${withLocalization || withEasyLocalization ? '\n- [Internationalizing Flutter apps](https://docs.flutter.dev/ui/accessibility-and-internationalization/internationalization)' : ''}${withBiometric ? '\n- [local_auth](https://pub.dev/packages/local_auth) — biometric authentication' : ''}
- [FVM](https://fvm.app) — the Flutter version manager
- [flutter_flavorizr](https://pub.dev/packages/flutter_flavorizr) — flavors
- [moarch](https://pub.dev/packages/moarch) — the generator this scaffold came from

---
''';
  }

  /// The closing note. Aimed at whoever inherits the file, since a README that
  /// nobody is told to maintain is a README that stops being true.
  static const _footer = r'''
> 📝 **Keeping this file true**
>
> Update it whenever the stack, the structure or the release process changes —
> reviewing it at each major release, or once a quarter, is enough to keep it
> from quietly going stale. The `[bracketed]` placeholders above are the parts
> only your team can fill in.
>
> The generated sections can be refreshed with `moarch update readme --diff` to
> see what changed first. Once you have edited this file it is yours: the
> generator will not overwrite it without `--force`.
''';
}
