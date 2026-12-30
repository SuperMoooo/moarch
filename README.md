# moarch

A Dart CLI that scaffolds Flutter apps for Android and iOS: Riverpod or
flutter_bloc, REST or Firebase, a UI kit, CI and the docs to go with them.

[![pub version](https://img.shields.io/pub/v/moarch.svg)](https://pub.dev/packages/moarch)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://opensource.org/licenses/MIT)

It encodes the conventions my projects and my coworkers' share. If they match
yours, use it as it is; if they almost do, [make them yours](#make-it-your-own).

## Install

```bash
dart pub global activate moarch
```

It needs Dart 3.9 or later (Flutter 3.35+). If `moarch` is not found, add the
Pub bin folder to your `PATH`.

## Quick start

```bash
flutter create --platforms=android,ios my_app
cd my_app
moarch package-name com.acme.my_app      # your id in place of com.example.my_app
moarch init                              # asks what you are building, then scaffolds
fvm use                                  # before opening the editor; once per clone
fvm flutter pub get
fvm dart run build_runner build
moarch create feature orders             # data layer, first screen, route, locator
moarch create screen orders create       # another screen in the feature
```

`init` pins an exact Flutter release in `.fvmrc`, and `fvm use` creates the
`.fvm/flutter_sdk` link the editor settings point at. Skip it and the editor
quietly uses another SDK; `moarch doctor` tells you.

## What you get

```text
lib/
  main.dart
  config/      di/ (get_it, one file per layer), env/, router/, theme/
  core/        constants/, errors/, network/, security/, services/, database/, sync/
  features/
    orders/
      data/          datasources/, models/, repositories/
      presentation/  orders_routes.dart, list/, create/, shared/
  shared/      widgets/ (the UI kit), views/
docs/          one guide per topic the project has
```

- **Two layers per feature.** `data/` and `presentation/`, one freezed model
  per type and one concrete repository. No entities, mapping or interfaces.
- **One folder per screen**, holding its view, its state and its notifier or
  bloc.
- **A UI kit** of inputs, buttons, sheets, tables and state screens, drawn from
  the tokens in `AppDesign` and worded by `AppTexts`.
- **Optional parts**: auth (REST or Firebase), offline cache and sync, push,
  update and maintenance gates, feature flags, analytics, deep links,
  localization, on-device AI and [more](docs/guides/services.md).
- **What each part needs** in `AndroidManifest.xml`, `Info.plist` and Gradle,
  declared for you.
- **Documentation and agent rules**: a README, guides under `docs/`, and
  `AGENTS.md` with step-by-step skills for coding agents.
- **CI workflows** for tests, security checks and store builds.

## Start from a kind of app

`moarch init` first asks what you are building, or takes `--preset <slug>`. A
preset ticks the options that kind of app usually wants and locks the few it
cannot do without. Everything else stays yours to change.

| `--preset` | For | Cannot do without |
| --- | --- | --- |
| `fintech` | FinTech / banking | auth, biometrics, update gate, device integrity, screenshot block, session lock |
| `ecommerce` | E-commerce / marketplace | router, deep links |
| `social` | Social / community | auth, media, report & block |
| `health` | Health / fitness | encrypted offline cache, notifications, health data |
| `field` | Field service / delivery | Dio, offline cache, sync, location |
| `content` | News / media / content | router, deep links |
| `local` | Personal utility, no backend | offline cache |
| `ai` | On-device AI assistant | on-device AI |
| `mvp` | MVP on Firebase | Firestore, Firebase Auth |

## Commands

`moarch <command> --help` lists every option.

**Create**

| Command | What it does |
| --- | --- |
| `moarch init` | Scaffolds the project. `--all` takes the defaults, `--state riverpod\|bloc` picks the stack |
| `moarch create feature <name>` | A feature: data layer, first screen, route and registrations |
| `moarch create screen <feature> <screen>` | A screen in its own folder, with its route |
| `moarch create model <feature> <name>` | A freezed model; `--from-json sample.json` reads its fields from a payload |
| `moarch create bloc <feature> <name>` | A bloc for part of a screen (`--screen`) or shared by the feature (bloc) |
| `moarch create scope <feature> <name>` | Carries a screen's blocs into sheets, dialogs and pushed routes (bloc) |
| `moarch create table <feature>` | A drift table read from the feature's model, for offline queries |
| `moarch create widget <name>` | A UI kit widget; `--list` shows them, `all` adds every one |
| `moarch create theme --dark` | Adds the dark theme, or drops it with `--no-dark` |
| `moarch create tests [feature]` | Unit tests for notifiers and blocs, integration tests for GET calls |
| `moarch create flavors` | dev / staging / prod, keeping one `main.dart` |
| `moarch create firebase-apps <project-id>` | One Firebase app per flavor |
| `moarch create empty-factories` | `.empty()` on every model |
| `moarch api generate --from <spec>` | The API client, from an OpenAPI spec |

**Maintain**

| Command | What it does |
| --- | --- |
| `moarch update [name\|group]` | Refreshes generated files. Files you edited are never overwritten without `--force`; `--diff` shows the change |
| `moarch doctor` | Finds common problems; `--fix` applies the mechanical fixes |
| `moarch env [flavor]` | Switches the active `.env.<flavor>` |
| `moarch package-name <id>` | Renames the app id everywhere it appears |
| `moarch release bump <major\|minor\|patch\|build>` | Raises the version and the build number |
| `moarch l10n extract` | Moves hard-coded screen strings into the translation files |

Commit `.moarch.yaml`: it is how `update` tells a file you edited from one you
did not.

## Guides

| Guide | About |
| --- | --- |
| [State management](docs/guides/state-management.md) | Riverpod and bloc, screen folders, `runAction`, the locator, scopes |
| [Backend](docs/guides/backend.md) | Dio, Firebase, auth, the API client, models, input validation |
| [Services and gates](docs/guides/services.md) | Every optional service, on-device AI, deep links, releasing |
| [Offline](docs/guides/offline.md) | The cache, features with no API, tables, sync, encryption |
| [Design system](docs/guides/design-system.md) | Tokens, the theme and each widget worth explaining |
| [Looking after a project](docs/guides/project-upkeep.md) | App id, flavors, updates, `doctor`, major versions, generated tests |

A major release looks after projects scaffolded by that major. In an older one,
keep the version that wrote it (`dart pub global activate moarch 12.3.0`) or
[move it over by hand](docs/guides/project-upkeep.md#each-major-version-starts-afresh).

## Make it your own

When your conventions differ, clone it and edit the templates instead of asking
for a flag:

```bash
git clone https://github.com/SuperMoooo/moarch.git
cd moarch
# edit lib/src/templates/** — every generated file is a plain Dart string
dart pub global activate --source path ./
```

From then on `moarch update` refreshes your projects toward your templates.
`AGENTS.md` explains how the code is laid out.

## License

MIT © André Montoito
