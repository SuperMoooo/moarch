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
/// generated. The owner block, the sentence on what the app does and
/// **Contacts & access** are the exception: they are `[bracketed]` prompts for
/// the team to fill in, since no amount of detection can know them.
///
/// The README and every guide open with an **In short**: plain words and an
/// everyday example for someone new, before the technical part.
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
      _inShort(bloc: bloc, withDio: o.withDio),
      _contents,
      _overview(bloc: bloc, withDio: o.withDio),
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
    inShort: _architectureInShort(bloc: o.bloc, withDio: o.withDio),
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
    inShort: o.bloc ? _blocInShort : _riverpodInShort,
    sections: [o.bloc ? _blocGuide() : _riverpodGuide()],
  );

  /// `docs/FLAVORS.md`: the setup walkthrough, or the project's flavors.
  static String flavorsDoc(DocsOptions o) => _asDoc(
    title: 'Flavors & environments',
    purpose: 'Several builds of the same app, side by side.',
    inShort: _flavorsInShort,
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
    inShort: _buildInShort(o),
    sections: [
      _building(flavors: o.flavors),
      _cicd(o),
    ],
  );

  /// `docs/CODE_STANDARDS.md`: the conventions the analyzer cannot check.
  static String codeStandardsDoc(DocsOptions o) => _asDoc(
    title: 'Code standards',
    purpose: 'The conventions every change follows.',
    inShort: _standardsInShort,
    sections: [_standards(bloc: o.bloc, withDarkTheme: o.withDarkTheme)],
  );

  /// A README-style section turned into a guide of its own: the numbered
  /// `## N. Title` line goes, every `###` becomes a `##`, the closing rule
  /// goes, and the guide gets its title, the link back to the README and its
  /// **In short**.
  static String _asDoc({
    required String title,
    required String purpose,
    required String inShort,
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
    return '${ProjectDocsTemplates.header(title, purpose, inShort)}\n$body\n';
  }

  static String _architectureInShort({
    required bool bloc,
    required bool withDio,
  }) {
    final holder = bloc ? 'bloc' : 'notifier';
    return '''
Every feature of the app has the same shape, so once you know one, you know them
all. Each file has one job, and only talks to the next one in the line:

```text
screen → $holder → repository → datasource → ${withDio ? 'server' : 'where the data is kept'}
```

**An example: a list of profiles appears on the screen.**

1. The **screen** draws things. It asks the $holder for the profiles.
2. The **$holder** remembers what the screen shows: loading, the list, or an
   error.
3. The **repository** knows what the app can do with profiles: get them all,
   rename one.
4. The **datasource** knows where they are, and fetches them.

Then the answer travels back up the same line.

Why so many steps? When the server changes, you edit the datasource and the
screens stay as they are. When the design changes, you edit the screen and the
data stays as it is.

You will not write these files by hand: `moarch create feature profile` makes
them, and you fill them in.
''';
  }

  static const _riverpodInShort = '''
"State" is what a screen knows right now: still loading, showing three profiles,
or something went wrong.

Each screen has a helper that holds its state, called a **notifier**. Think of a
scoreboard: the screen looks at it, and redraws whenever the numbers change.

**An example: renaming a profile.**

1. The user taps "Save". The screen tells the notifier: `rename(...)`.
2. The notifier marks itself busy, and the screen shows that.
3. It asks the repository to save the new name.
4. It worked: the state now says "Saved", and the screen shows a small message.
   It failed: same path, with the reason as the message.

Two words to remember:

- **watch**: "tell me whenever it changes". Used while drawing.
- **read**: "just this once". Used when a button is tapped.
''';

  static const _blocInShort = '''
"State" is what a screen knows right now: still loading, showing three profiles,
or something went wrong.

Each screen has a helper that holds its state, called a **bloc**. Think of a
letterbox. The screen posts a note, an **event**: "the user wants to rename this
profile". The bloc does the work and puts up a new **state**. The screen redraws
from it.

**An example: renaming a profile.**

1. The user taps "Save". The screen adds the event `ProfileRenamed`.
2. The bloc asks the repository to save the new name.
3. It worked: the new state says "Saved", and the screen shows a small message.
   It failed: the new state carries the reason, and the screen shows that.

The screen never changes the state itself. It only posts events, so everything
that can happen on a screen is listed in one file: its events.
''';

  static const _flavorsInShort = '''
A flavor is a second copy of the app that lives beside the first one on the same
phone, with its own name and icon.

**An example: testing without breaking anything.**

You want to try deleting every order. In the real app, that would be a disaster.
So you have two apps on your phone:

- **Dev**, which talks to a practice server. Delete what you like.
- **Prod**, the real one your customers have.

Both are built from the same code. Two things differ:

| | Chosen with |
|---|---|
| Which app is built: name, icon, id | `--flavor dev` |
| Which values it uses: the server's address, the keys | `moarch env dev` |

Change both together. Otherwise you can end up with the real app talking to the
practice server.

A small project can start without flavors and add them later.
''';

  static String _buildInShort(DocsOptions o) =>
      '''
While you work, the app runs from your computer. To give it to somebody else, you
build a file they can install.

| You want to | Make | For |
|---|---|---|
| Try it on a few Android phones | an APK | you can send the file |
| Publish on Google Play | an AAB | only Google Play |
| Anything on iPhone | an IPA | TestFlight or the App Store |

**An example: releasing version 1.4.3.**

1. `moarch release bump patch` raises the version. The stores refuse a number
   they have already seen.
2. Build the file, here or ${o.withWorkflows ? 'on GitHub with one click' : 'on a build server'}.
3. It is **signed**: your private key proves that the update comes from you. Lose
   that key and you may not be able to update your app again.
4. Upload it to the store.

The signing key and passwords are secrets. They never go in the repository.
''';

  static const _standardsInShort = '''
When everybody writes code the same way, anybody can open any file and find their
way. These are the few rules a tool cannot check for you.

**An example: you are adding a profile screen.**

1. The file is `profile_view.dart` and the class is `ProfileView`. Everybody
   knows where to look.
2. The header gets a file of its own, `profile_header.dart`, so no file grows
   into a wall of code.
3. The button is `AppButton` from the kit, and not a new one that looks almost
   the same.
4. Saving can fail, so the user sees a clear message. The error is never silently
   ignored.
5. Before you commit, you run the three commands at the end of this page.
''';

  /// Section 5 — every guide the project has, one line each.
  static String _guides(DocsOptions o) {
    final rows = [
      for (final doc in ProjectDocsTemplates.all)
        if (doc.applies(o)) '| [${doc.title}](${doc.path}) | ${doc.answers} |',
    ];
    return '''
## 5. Guides

One guide per topic, each with a short, plain start and the technical part below
it. Begin with **Architecture** and **State management**.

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
''';

  /// The plain-words opening: what the app is and how a tap travels through it.
  static String _inShort({required bool bloc, required bool withDio}) =>
      '''
## In short

**What it does:** `[one sentence: who uses this app, and what for]`

It is one app for Android and iPhone, written once in Dart with Flutter.

The code is sorted by **feature**: profile, orders, login. Each feature works
like a restaurant. The dining room (`presentation/`) is what people see and
touch. The kitchen (`data/`) gets the food. The dining room never cooks; it asks
the kitchen.

**An example: someone opens their profile.**

1. The screen asks its ${bloc ? 'bloc' : 'notifier'}, the waiter, for the profile.
2. The ${bloc ? 'bloc' : 'notifier'} asks the repository, the door of the kitchen.
3. The repository gets it${withDio ? ' from the server' : ' from wherever it is kept'} and hands it back.
4. The screen draws it, or a clear message if something failed.

**New here?** Do [section 2](#2-getting-started) once, in order. Then read
[Architecture](docs/ARCHITECTURE.md).

Everything below is the technical part.

---
''';

  static const _contents = '''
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
  static String _overview({required bool bloc, required bool withDio}) =>
      '''
## 1. What this project is

A **Flutter** app for **iOS** and **Android**. All the code is in `lib/`; you
open `android/` and `ios/` only for signing, permissions and platform settings.

It follows a lean **Clean Architecture**, without the domain layer. Each feature
has two layers, and the screen side may know the data side, never the reverse:

```
presentation ─────► data ─────► the world
     (UI)        (repository)   (API, storage)
```

| Layer | What lives there | May import |
|---|---|---|
| `data` | Models, datasources${withDio ? ' (Dio, secure storage)' : ''} and the **repository**: what the feature can do | `core/`, never Flutter |
| `presentation` | Screens and the ${bloc ? 'blocs' : 'notifiers'} that hold their state | `data`: the models and the repository, never a datasource |

- **The repository is one concrete class**, with no interface in front of it.
  mocktail mocks it as it is.
- **The model is the feature's one data type**: every field is written once, from
  the API to the screen.
- **Why the two folders?** A screen that calls the server itself cannot be tested
  without a network, and breaks when the endpoint changes.

### The files moarch wrote

[moarch](https://pub.dev/packages/moarch) generated the scaffold. It is your
code now: edit it freely. `.moarch.yaml` remembers which files you changed.

```bash
moarch update --list   # what is out of date, and what you have edited
moarch update <name>   # refresh a file you never touched
moarch doctor          # check the project for known problems
```

A file you edited is **never** overwritten without `--force`.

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

Do this once, in order. Steps 1 and 4 are the two people skip and regret.

### Prerequisites

| You need | Why |
|---|---|
| Git | to clone the repository |
| Homebrew *or* the Dart SDK | only to install FVM, in step 1 |
| Xcode (macOS only) | to build and run on iOS |
| Android Studio | for the Android SDK and an emulator |

### 1. Install FVM, then the pinned Flutter

The Flutter version is pinned in `.fvmrc`, and **FVM** (Flutter Version Manager)
installs it.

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

From here on, put `fvm` before **every** Flutter and Dart command. A build that
works for you and fails in CI is most often two different Flutter versions.
VS Code uses the pinned one too, once `fvm use` has run. Each fresh clone needs
it once.

### 2. Install the dependencies

```bash
fvm flutter pub get
```

### 3. Create your `.env`

`.env` holds the values that change per environment. It is never committed; copy
the example and fill it in:

```bash
cp .env.example .env      # Windows: copy .env.example .env
```

${withDio ? '`BASE_URL` is the API this app talks to. Ask the team for the value of the\nenvironment you are working against.\n' : 'Fill in the keys it lists.\n'}
When you add a key to `.env`, add it blank to `.env.example`, so the next person
knows it exists. Never put a real value there.

### 4. Run code generation

Some files are written by a tool: `app_env.g.dart` from `.env`, and the
`.freezed.dart` and `.g.dart` beside every model.

```bash
fvm dart run build_runner build
```

Run it again after changing `.env` or a model. Until the first run the project
does not compile. These files are gitignored, and CI makes its own.

### 5. Run the app

```bash
fvm flutter devices        # what you can run on
fvm flutter run$runFlavor
```

In VS Code use **Run & Debug** instead: the configurations are there (${flavors.isEmpty ? '`debug`, `profile`, `release`' : 'one per flavor, in debug'}).

### When something goes wrong

| Symptom | Fix |
|---|---|
| `app_env.g.dart` not found, or `_\$XModel` undefined | you skipped step 4 |
| A model's `toJson()` holds an object instead of a map | `build.yaml` is missing or lost its `explicit_to_json` |
| iOS build fails resolving a plugin | plugins come through Swift Package Manager; `fvm flutter clean`, then build again (`cd ios && pod install` only if the project still has a `Podfile`) |
| The analyzer flags things `fvm flutter analyze` does not | run `fvm use`, then reload the window |
| Anything stale or inexplicable | `fvm flutter clean && fvm flutter pub get` |${withFirebase ? '\n| Firebase errors on startup | the console side is not done: `docs/FIREBASE_SETUP.md` |' : ''}${withLocalization ? '\n| `AppLocalizations` not found | `fvm flutter gen-l10n` |' : ''}
| moarch says a file "is not UTF-8 text" | save it as UTF-8 in your editor and run the command again |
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
      row('flutter_bloc', 'State management: `docs/STATE_MANAGEMENT.md`.');
      row(
        'equatable',
        'Value equality on states and events. Without it every emit repaints.',
      );
    } else {
      row('flutter_riverpod', 'State management: `docs/STATE_MANAGEMENT.md`.');
    }
    row(
      'get_it',
      'Hands out repositories and services. Registered in `lib/config/di/`, read with `getIt<T>()`.',
    );
    row(
      'envied',
      'Compiles `.env` values into `app_env.dart` instead of shipping the file.',
    );
    row(
      'freezed_annotation',
      'Marks the models. `freezed` (dev) writes `copyWith` and equality.',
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
    }
    if (withLocalCache) {
      row(
        'drift',
        "The offline-first cache, in `lib/core/database/`: `docs/OFFLINE_FIRST.md`.",
      );
    }
    if (withSync) {
      row(
        'workmanager',
        'Sends queued offline writes while the app is closed: `docs/SYNC_SETUP.md`.',
      );
    }
    row(
      'flutter_secure_storage',
      'Keychain / Keystore storage. Tokens go here, never in `SharedPreferences`.',
    );
    if (withRouter) {
      row(
        'go_router',
        'Routing and the auth redirect, in `lib/config/router/`.',
      );
    }
    row('logger', 'Logging, wrapped by `lib/core/utils/app_logger.dart`.');
    row(
      'skeletonizer',
      'Turns a laid-out screen into its own loading skeleton.',
    );
    if (withFirebase) {
      row(
        'firebase_core',
        'Firebase initialisation: `docs/FIREBASE_SETUP.md`.',
      );
    }
    if (withFirebaseAuthFeature) {
      row('firebase_auth', 'Email/password and Google sign-in.');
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
        'Dev dependency. The native flavor configuration: `docs/FLAVORS.md`.',
      );
    }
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
| GitHub Actions | CI and release builds — `.github/workflows/` | [docs](https://docs.github.com/actions) |${withFirebase ? '\n| Firebase | Backend services — see `docs/FIREBASE_SETUP.md` | [console](https://console.firebase.google.com) |' : ''}
| Figma | `[link to the design file]` | — |

### Packages

The ones that shape how the code is written; `pubspec.yaml` has them all.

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

Where does a new file go?

- **Two features need it?** `shared/widgets/` if it draws something, `core/` if
  it does not. Neither holds feature logic.
- **A piece or a whole screen?** Pieces go in `widgets/`, whole screens that
  belong to no feature in `shared/views/`.
- **Another feature's data?** Use that feature's repository, never its
  datasources.

---
''';
  }

  /// Section 5 — one piece of data traced from the API to the screen, which is
  /// the only way the folders stop looking like ceremony.
  static String _architecture({required bool bloc, required bool withDio}) =>
      '''
## 5. How the architecture works

### `data/` — the model, the datasource and the repository

A **model** is the feature's one data type, from the API to the screen:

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

- **You write the field list; the rest is generated.** Freezed writes `copyWith`
  and an equality over every field, json_serializable writes `fromJson` /
  `toJson`. After editing a model, run `fvm dart run build_runner build`.
- **Names are converted**: `createdAt` reads and writes `created_at`. Only a key
  that is not snake_case needs `@JsonKey(name: 'createdAt')`.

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

Anywhere else, `getIt<ProfileRepository>()` hands back that instance.
`registerLazySingleton` builds it once, on first use, and is the default;
`registerFactory` builds a new one every time.

| File | Holds |
| --- | --- |
| `injector.dart` | `getIt`, and `setupInjector()`, which calls the ones below |
| `external_module.dart` | What is not ours: the HTTP client, Firebase, the platform keystore |
| `core_module.dart` | The services under `lib/core/` |
| `data_module.dart` | Datasources and repositories, a block per feature |${bloc ? '\n| `presentation_module.dart` | The blocs |' : ''}

Every registration is lazy, so their order does not matter.${bloc ? '' : '''

A notifier is not here: it lives behind its provider and reads the locator from
there. Riverpod holds the state; get_it holds everything the state is built from.'''}

> ⚠️ `data_module.dart`${bloc ? ' and `presentation_module.dart` each contain a' : ' contains a'}
> `// moarch:registrations` comment. Keep ${bloc ? 'them' : 'it'}: `moarch create feature` writes
> right above.

### Errors: exactly one type reaches the UI

Everything that can fail becomes an `AppException`
(`lib/core/errors/app_exception.dart`)${withDio ? ', by the `safeApiCall` wrapper in\n`lib/core/network/`' : ''}. A widget
only ever sees that one type, with a `message` written for a person.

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

Catch `AppException` wherever you only show its `message`, which is most places.
Catch one kind where it needs a path of its own. They are `NetworkException`,
`ServerException`, `NotFoundException`, `AuthException`, `CancelledException` and
`UnknownException`, and no others:

```dart
try {
  await repository.refresh();
} on NetworkException {
  // offline says nothing about the session — keep it
} on AppException catch (e) {
  // everything else: e.message is safe to show
}
```

**Never leave a `catch` empty, and never show a raw error.**

---
''';

  /// Section 6, Riverpod variant.
  static String _riverpodGuide() => r'''
## 6. State management — Riverpod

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

Never change it in place: build the next one with `copyWith`. Riverpod compares
the two to decide what to redraw.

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

- **`build()` is the first load.** While it runs the provider is loading; if it
  throws, it holds the error. There is no `isLoading` to set or forget.
- **`runAction` is every action after that.** It handles the busy flag and the
  errors. `onDone` gets the state as it is when the call finishes, and what the
  call returned, and gives back the next state.
- **The repository comes out of `getIt`**, not out of another provider.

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

> ⚠️ `ref.watch` belongs in `build`, `ref.read` in callbacks, never the other
> way round: a `read` in `build` gives you a screen that never redraws.

---
''';

  /// Section 6, bloc variant.
  static String _blocGuide() => r'''
## 6. State management — Bloc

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

`moarch create feature` writes this one. A refresh and a retry add
`ProfileStarted` again; add a new event per *action*: a delete, a submit.

### The state

**One class per screen**, with the phase as a field:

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

- **One class, not one per phase**, because the data outlives the phase: the list
  stays on screen while a save runs. Something only one screen needs is a field
  here, not a new `AppStatus`.
- **`errorMessage` and `successMessage` last for one state.** `copyWith` drops
  them unless you pass them again, so a message shows once.
- **A new field goes in three places**: the constructor, `copyWith` and `props`.
  Left out of `props`, two different states look equal and the screen does not
  redraw.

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

- **`runAction` is every handler.** It handles loading and errors. `onDone` gets
  the state as it is when the call finishes, already on `success`, and what the
  call returned. A failure on an empty screen shows the error screen; over data
  already there, only a toast.
- **The repository is a constructor parameter**, so a test can pass a fake.
  `presentation_module.dart` fills it in:
  `getIt.registerFactory<ProfileBloc>(() => ProfileBloc(getIt<ProfileRepository>()))`.
- **`emit` only works while its handler is running.**
- **Import `package:bloc/bloc.dart`** in a bloc, not `flutter_bloc`.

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

Widget _body(BuildContext context, ProfileState state) => ListView(
      children: [for (final item in state.items) Text(item.name)],
    );
```

`AppStatusView` (`shared/widgets/app_status_view.dart`) draws the skeleton, the
failure screen and the empty state, so the view only names its body. The skeleton
is in the screen's `widgets/` folder: the real widgets over fake data from
`BoneMock`, which Skeletonizer shimmers.

> ⚠️ A **refresh** should not set `AppStatus.loading`: the screen would flicker.
> Leave it on `success` and emit the new data when it arrives.

The messages go through the listener half:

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

> ⚠️ `context.watch` belongs in `build`, `context.read` in callbacks, never the
> other way round.

The bloc team's own rules run separately from the analyzer:

```bash
dart pub global activate bloc_tools
bloc lint .
```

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
   bloc's constructor, and wrap the handler's body in `runAction`.'''
        : '''3. **Hold the screen's state.** Add the fields to `profile_list_state.dart`
   (and to `copyWith`), then add methods to the notifier, each wrapped in
   `runAction`.''';

    return '''
## 7. Adding a feature

### Adding a feature

```bash
moarch create feature profile
```

That writes `lib/features/profile/` with the layers you tick, and registers the
repository${bloc ? ' and the bloc' : ''} in `lib/config/di/`. The rest is yours:

1. **Describe the data.** Fields on `profile_model.dart`; `fromJson` / `toJson`
   come with them from json_serializable.
2. **Say what the feature can do.** Methods on `profile_repository.dart`,
   with the actual call in the datasource.
$stateStep
4. **Draw it** with the widgets of the kit (`docs/UI_KIT.md`).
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

`docs/BUILD_AND_RELEASE.md` builds them for release.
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

$intro
### How it is put together

`flavorizr.yaml` declares the flavors, and
[flutter_flavorizr](https://pub.dev/packages/flutter_flavorizr) writes them into
Gradle, the Android manifest and the Xcode project.

**There is only one `main.dart`.** Where behaviour has to differ, read
`AppFlavor.current` (`lib/config/env/app_flavor.dart`). A build made without
`--flavor` counts as ${has ? '`${FlavorTemplates.defaultOf(flavors)}`' : 'production'}.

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

> ⚠️ `--flavor` does not switch the values. `--flavor prod` right after
> `moarch env dev` builds the production app against the dev backend.

- **Edit `.env.$first`, not `.env`**, then start the app again: a hot reload does
  not pick it up. Only `.env.example` is committed.
- **VS Code**: the `$first` entry of Run & Debug switches both. It needs `moarch`
  on your PATH.
- **Android Studio**: set **Build flavor** in the run configuration, and run
  `moarch env $first` yourself.

### An icon per flavor

Put a 1024x1024 PNG at `assets/brand/launcher/<flavor>.png` for each, then:

```bash
fvm dart run flutter_launcher_icons
```

### What catches people out

- **Keep the suffix on the ids** (`com.example.app.dev`). It is what lets the apps
  sit side by side.${withFirebase ? '\n- **Firebase is keyed by application id.** One Firebase project, one app per\n  flavor in it: `moarch create firebase-apps <firebase-project-id>` registers\n  them and puts each config file where its flavor reads it. Run it on a Mac for\n  iOS. Keep `Firebase.initializeApp()` without options: the native file decides\n  which app it is.' : ''}
- **"Could not find product flavor"** means flavorizr has not run yet.
- **CI builds a flavor too.** `moarch update workflows` after adding or
  renaming one: the build workflows then ask which flavor to build. A secret
  named for a flavor (`BASE_URL_${first.toUpperCase()}`, `IOS_PROVISIONING_PROFILE_BASE64_${first.toUpperCase()}`) is used for it,
  and the plain one for the rest.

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
| debug | `fvm flutter run$debugFlag` | day to day, with hot reload |
| profile | `fvm flutter run$flag --profile` | measuring jank; never measure it in debug |
| release | `fvm flutter run$flag --release` | checking real performance and size |

### Android

```bash
fvm flutter build apk$flag --release
# → build/app/outputs/flutter-apk/$apk

fvm flutter build appbundle$flag --release
# → build/app/outputs/bundle/${has ? '${flavor}Release/app-$flavor' : 'release/app'}-release.aab
```

A release build has to be **signed** or it installs nowhere:
`docs/GENERATE_JKS_FILE.md` makes the keystore and adds it to Gradle.

### iOS

Needs a Mac with Xcode, or a GitHub Actions workflow, which needs none.

```bash
fvm flutter build ipa$flag --release
# → build/ios/ipa/*.ipa
```

Upload it with Transporter or Xcode's Organizer. `docs/STEPS_FOR_WORKFLOW.md`
makes the certificate and the provisioning profile, without a Mac too.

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

- `docs/STORE_RELEASE.md`: the first release, in the order that works.
- `docs/CHECKLIST_BEFORE_DEPLOYMENT.md`: everything a release needs.
- `docs/SECURITY_BEFORE_DEPLOYMENT.md`: the security review.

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

### CI/CD

This project has no GitHub Actions workflows. If you add them, the secrets and
the signing material they need are documented in
`docs/STEPS_FOR_WORKFLOW.md` (iOS certificate, provisioning profile, base64
encoding) and `docs/GENERATE_JKS_FILE.md` (the Android keystore).

---
''';
    }
    return '''
## 10. CI/CD & GitHub secrets

### CI/CD

These workflows live in `.github/workflows/`:

| Workflow | File | Runs on | What it does |
|---|---|---|---|
| CI | `unified_workflow.yml` | push to `main`/`develop`, PRs to `main` | format check, analyze, unit and widget tests, then integration tests; a secret scan of the git history and a CVE check of `pubspec.lock` |
| CSA | `csa.yml` | release tags (`v*`) and manual | SBOM and licence report — never on a schedule |
| Build IOS IPA | `build_ipa.yml` | manual | signs and builds the IPA (development, ad hoc or App Store), keeps it and its debug symbols as artifacts, and with an App Store Connect key uploads it to TestFlight |${o.withAndroidWorkflow ? '\n| Build Android App Bundle | `build_aab.yml` | manual | signs and builds the AAB, keeps it and its debug symbols as artifacts, and with a Play service account uploads it to the internal track |' : ''}${o.withCodePush ? '\n| Shorebird (Android) | `shorebird.yml` | manual | a release that can be patched, or a patch for one (`docs/CODE_PUSH.md`) |' : ''}${o.withLandingSite ? '\n| Publish site | `site.yml` | manual | puts `site/` on GitHub Pages (`docs/STORE_RELEASE.md`) |' : ''}

- **Manual** means **Actions → the workflow → Run workflow**.
- **Missing secrets** make a build workflow skip, not fail.
- **Action versions** are pinned; `.github/dependabot.yml` proposes new ones once
  a month.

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

**Why base64?** A GitHub secret holds text, and a `.p12` or a `.jks` is a binary
file. Base64 writes the file as text; the workflow turns it back.

Every one of them, step by step:

- **`docs/STEPS_FOR_WORKFLOW.md`**: the iOS certificate, profile and keys, without
  a Mac.
- **`docs/GENERATE_JKS_FILE.md`**: the Android keystore and its base64.${o.withFirebase ? '\n- **Push notifications**: enable the capability on the App ID **before** you make\n  the provisioning profile, or signing fails.' : ''}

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

- **Split a screen by section, not by widget.** A header, a summary card, a form:
  each becomes a widget class, not a `Widget _buildHeader()` method. A method is
  rebuilt with its parent every time.
- **One section per file**, public, in the screen's `widgets/` folder. Used by a
  second screen, it moves to `presentation/shared/widgets/`; by a second feature,
  to `lib/shared/widgets/`.
- **One `AppButton` or styled `Text` is not a section.** Leave it inline. Extract
  what has a name, its own data, or repeats.
- **`const` wherever it compiles.** A `const` widget is skipped on rebuild.

```dart
const AppButton(label: 'Save');   // ✅
AppButton(label: 'Save');         // ❌ when it could have been const
```

- **Use the kit before Material.** `docs/UI_KIT.md` lists it, and
  `moarch create widget <name>` adds one.${withDarkTheme ? '\n- **Never hard-code a `Color`.** The palette has a dark half; a literal colour\n  does not follow it. Take colours from the theme or from `AppDesign`.' : ''}

### Errors

- Never leave a `catch` empty: log it or handle it.
- Never show a raw error or a stack trace. Show `AppException.message`.
- The datasource turns transport errors into `AppException`, so the UI has one
  type to handle (`docs/ARCHITECTURE.md`).

### Before every commit

```bash
fvm dart format .
fvm flutter analyze
fvm flutter test
```

The rules are in `analysis_options.yaml`.${bloc ? "\n\n`bloc lint .` is separate: the bloc team's ruleset is not part of CI, and\n`docs/STATE_MANAGEMENT.md` has the one-time setup it needs." : ''}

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

In this order, about a day:

1. [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
   (a couple of hours, hands on)
2. [Introduction to widgets](https://docs.flutter.dev/ui/widgets-intro)
3. [Effective Dart](https://dart.dev/effective-dart), the style enforced here
4. ${bloc ? '[Bloc: core concepts](https://bloclibrary.dev/bloc-concepts/)' : '[Riverpod: getting started](https://riverpod.dev/docs/introduction/getting_started)'},
   then `docs/STATE_MANAGEMENT.md`
5. [Flutter Cookbook](https://docs.flutter.dev/cookbook), when you need a recipe

### Reference

- [Flutter documentation](https://docs.flutter.dev) · [API reference](https://api.flutter.dev)
- [Dart documentation](https://dart.dev/guides) · [pub.dev](https://pub.dev)
$stateDocs
${withFirebase ? '- [Firebase for Flutter](https://firebase.google.com/docs/flutter/setup)\n' : ''}${withLocalization || withEasyLocalization ? '- [Internationalizing Flutter apps](https://docs.flutter.dev/ui/accessibility-and-internationalization/internationalization)\n' : ''}- [FVM](https://fvm.app)

---
''';
  }

  /// The closing note. Aimed at whoever inherits the file, since a README that
  /// nobody is told to maintain is a README that stops being true.
  static const _footer = r'''
> 📝 **Keeping this file true.** Fill in the `[bracketed]` parts, and review the
> rest at each major release. `moarch update readme --diff` shows what a refresh
> would change; once you edit this file, it is never overwritten without
> `--force`.
''';
}
