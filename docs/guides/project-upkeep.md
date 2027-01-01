# Looking after a project

App id, flavors, updates, checks and generated tests.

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
| `core` | `extensions`, `logger`, `constants`, `api-constants`, `app-texts`, `action-notifier` / `app-status`, `exception`, `main` |
| `network` | `dio-client`, `safe-api-call`, `safe-firebase-call` |
| `security` | `validation`, `secure-storage`, `biometric`, `restore-key-store` |
| `services` | `media-service`, `notifications-service`, `permission-service`, `debouncer`… |
| `config` | `theme`, `env`, `router`, `routes`, `firebase-providers`, `injector` |
| `auth` | the generated auth feature, REST or Firebase, notifier or bloc |
| `docs` | `store-doc`, `ui-kit`, `deploy-checklist`, `security-checklist`, `jks-doc`, `workflow-doc`, `firebase-doc` |
| `workflows` | the GitHub Actions workflows and `dependabot` |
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
(`dart pub global activate moarch 12.3.0`), or move it over by hand with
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
- zero-tap sign-in with a part of it missing:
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
