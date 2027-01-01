# Looking after a project

## In short

`moarch init` takes a minute. The project then lives for years, and this page is
about those years.

**An example: a year with the pizza app.**

1. **Before the first release**, `com.example.pizza` is not allowed in the
   stores. `moarch package-name com.acme.pizza` renames it everywhere.
2. **You want a test app beside the real one.** `moarch create flavors` gives you
   three that can sit on the same phone: dev, staging and prod.
3. **moarch improves.** `moarch update` refreshes the files you never touched. The
   ones you changed are only shown to you, never overwritten.
4. **Something is broken and you do not know what.** `moarch doctor` looks for the
   usual causes and says how to fix each one.
5. **You want tests.** `moarch create tests` writes them from your code.

moarch knows which files you changed because it keeps a list in `.moarch.yaml`.
Commit that file.

The rest of this page is the technical part.

## App id

```bash
moarch package-name com.acme.shop --dry-run   # list what would change
moarch package-name com.acme.shop             # Android and iOS both get com.acme.shop
moarch package-name com.acme.my_shop          # iOS gets com.acme.myShop: Apple ids cannot hold `_`
moarch package-name com.acme.shop --ios-bundle-id com.acme.Shop   # a different id on iOS/macOS
```

It reads the ids the project declares and replaces every mention: Gradle, Xcode,
entitlements, `flavorizr.yaml` (suffixes like `.dev` stay), fastlane, the
deep-link guide and your own code. `MainActivity.kt` and its package move to the
new folder.

Afterwards, run `fvm flutter clean`. Firebase config files are listed and not
changed: add the new id in the Firebase console and run `flutterfire configure`.
A file it cannot read stops the rename before anything is written: see
[Files moarch cannot read](#files-moarch-cannot-read).

## Flavors

```bash
moarch create flavors         # dev / staging / prod, or the names you pass
flutter pub get
dart run flutter_flavorizr    # applies the instructions in flavorizr.yaml
moarch env dev                # .env.dev becomes .env, AppEnv is regenerated
flutter run --flavor dev
```

- **Two switches.** `--flavor` picks the app and `moarch env` picks the values,
  which are compiled in. Change both; **Run & Debug** in VS Code does it for you.
- **One `main.dart`, yours.** Only the native side is patched, by
  [flutter_flavorizr](https://pub.dev/packages/flutter_flavorizr). Each flavor
  gets an `.env.<flavor>` (git-ignored) and an icon setup, and
  `lib/config/env/app_flavor.dart` lets code read which one is running.
- **After editing `flavorizr.yaml`**, run `moarch create flavors` again: it adds
  what is missing.
- **With Firebase**, `moarch create firebase-apps <firebase-project-id>` makes
  one app per flavor in one project. The iOS files are only written on a Mac.

## Staying up to date

```bash
moarch update                # the whole project: refresh what's safe, review the rest
moarch update --list         # every name and group update accepts
moarch update --dry-run      # report only, write nothing
moarch update --diff         # show what would change, line by line
moarch update input button   # files by name
moarch update core docs      # whole groups
```

Each generated file is one of three:

| | |
| --- | --- |
| **up to date** | matches the current template, nothing to do |
| **can be refreshed** | you never touched it and the template changed: it is rewritten |
| **needs review** | both changed: shown, and written only with `--force`, which discards your edits |

It only refreshes what the project has, and never adds what you left out. Run
`git diff` before committing. Without `.moarch.yaml` moarch cannot tell what you
edited, so everything needs review.

| Group | What's in it |
| --- | --- |
| `widgets` | the whole `lib/shared/widgets/` kit (`input`, `button`, `toast`…) |
| `core` | `extensions`, `logger`, `constants`, `api-constants`, `app-texts`, `action-notifier` / `app-status`, `exception`, `main` |
| `network` | `dio-client`, `safe-api-call`, `safe-firebase-call` |
| `security` | `validation`, `secure-storage`, `biometric`, `restore-key-store` |
| `services` | `media-service`, `notifications-service`, `permission-service`, `debouncer`… |
| `config` | `theme`, `env`, `router`, `routes`, `firebase-providers`, `injector` |
| `auth` | the generated auth feature, REST or Firebase, notifier or bloc |
| `docs` | `store-doc`, `ui-kit`, `deploy-checklist`, `security-checklist`, `jks-doc`, `workflow-doc`, `firebase-doc`… |
| `workflows` | the GitHub Actions workflows and `dependabot` |
| `store` | the site pages, the screenshots flow, `fastfile`, `gemfile` |
| `project` | `analysis-options`, `splash`, `launcher-icons`, `fvmrc`, `widget-test`, `vscode-settings`, `vscode-launch` |
| `ios` | `ios-entitlements`, `ios-profile-entitlements`, `xcode-script` |
| `android` | `proguard`, `restore-key-channel` |

### Each major version starts afresh

A major release looks after projects scaffolded by that major. On an older one,
`moarch doctor` still runs its general checks, and `create`, `update` and `api`
stop before writing anything. You can:

- keep the version that wrote it (`dart pub global activate moarch 12.3.0`), or
- move it over by hand with `CHANGELOG.md`, then set `generated_with` in
  `.moarch.yaml` to the new major.

## Checking a project

`moarch doctor` finds what breaks a project in practice, and says what to do:

| It looks for | What happens otherwise |
| --- | --- |
| `build_runner` never run | `app_env.g.dart` is missing (the usual first-run failure) |
| a widget whose dependency or package is missing | a broken import |
| two localization packages | two competing sets of delegates |
| `go_router` and `config/router/` out of step | the app does not build |
| Firebase half set up: no `initializeApp()`, missing config files, placeholder Google ids | it fails on the first call, without naming the missed step |
| a service without its platform declarations | permission denied at runtime |
| zero-tap sign-in with a part missing | users are not signed in on a new phone |
| the `com.example` id | Google Play refuses the app |

`moarch doctor --fix` applies the mechanical fixes: missing widgets and packages,
Google ids in `Info.plist`, permissions, new guides and agent skills. A real
choice, such as which localization package to drop, is left to you.

### Files moarch cannot read

Editors and scripts sometimes save a file as UTF-16 or Latin-1. moarch names it
and never converts it. Save it as UTF-8 text, or run
`plutil -convert xml1 <file>` for a binary property list. Until then:

| Command | What it does |
| --- | --- |
| `doctor` | reports the file, skips the checks and fixes that need it, and runs the rest |
| `update` | leaves the file alone, refreshes the others and exits 1. Writes nothing when a template needs its options from that file (`pubspec.yaml`, `app_theme.dart`…) |
| `init`, `api generate` | write nothing until every file they build from is readable; `api generate` only warns about a datasource it could not check |
| `create theme` | writes nothing, since its files only compile together |
| `package-name` | renames nothing when the file holds the old id or is about to move with `MainActivity`; only warns about any other |

An unreadable `.moarch.yaml` counts as missing and is never overwritten: save it
as UTF-8, or delete it to start over.

## Tests

```bash
moarch create tests            # every feature
moarch create tests orders     # one feature
moarch create tests --dry-run  # list what would be written
```

They are written from your code, so run it once a feature has real methods.

| | Unit tests | Integration tests |
| --- | --- | --- |
| One file per | notifier, bloc or cubit | GET endpoint a remote datasource calls |
| In | `test/unit/features/<feature>/` | `test/integration/features/<feature>/` |
| Talks to | mocks (mocktail, and `bloc_test` on bloc) | the real API, at `AppEnv.baseUrl` |
| Fails when | an action's success or error ends in the wrong state | the server cannot be reached. An error status still passes |

- **Riverpod** mocks are registered in `getIt`, or overridden on the
  `ProviderContainer` for what is read through `ref.read`.
- **Bloc** tests add real events, and expect failures on `state.errorMessage`.
- **Stubbed models** are `Model.empty()`; `moarch create empty-factories` adds it
  where it is missing.
- **A test login** goes in `test/integration/dio_helper.dart`, which is written
  once and never overwritten.
- **Run it again** when the code changes. Files that start with
  `GENERATED BY moarch` are refreshed; delete that line to keep your edits
  (`--force` overwrites anyway).

Coming from `mogen_unit_tests` or `mogen_integration_tests`? Their output is
recognised, and `moarch doctor --fix` swaps the two packages for mocktail.
