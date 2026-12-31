# Changelog

All notable changes to this package are documented in this file, newest first.

## 13.0.1

### Fixed

- **Android builds with the health service.** The `health` plugin needs
  `minSdk` 26, above Flutter's default of 24, and `init` did not raise it, so
  the build failed in the manifest merger. `init` now sets the floor. In a
  project that already has the service, run `moarch doctor --fix`, which also
  checks the 30 the on-device LLM needs.

## 13.0.0

A folder per screen, auth that is finished rather than stubbed, and every word
the app says in one file.

**Breaking**

- **Each screen has its folder.** `presentation/<screen>/` holds the view, its
  state and its notifier or bloc, and `presentation/shared/` what several
  screens use. The `views/`, `pages/`, `states/`, `notifiers/` and `blocs/`
  folders are gone. `create feature` names its first screen `list` unless
  `--screen` says otherwise, so `OrdersNotifier` is `OrdersListNotifier`.
- **The router is in parts.** Every path is in `config/router/app_routes.dart`,
  each feature lists its routes in `presentation/<feature>_routes.dart`,
  `app_router.dart` joins them, and who may open what is the function in
  `auth_redirect.dart`.
- **`runAction` hands `onDone` the current state.** It is now
  `onDone: (current, result) => ...`, so a change made while the action ran is
  kept. Bloc has it too, in `ActionBlocMixin`.
- **`AuthState` on bloc is `AuthInitial`, `AuthAuthenticated` or
  `AuthUnauthenticated`.** Loading and errors belong to each auth screen's own
  bloc.
- **Projects from 12.x stay on 12.3.0** (`dart pub global activate moarch
  12.3.0`), or move over by hand with this list and then set
  `generated_with: '13.0.0'` in `.moarch.yaml`.

### Added

- **`moarch create screen <feature> <screen>`** adds a screen with its state,
  its notifier or bloc, its path and its route. `create bloc --screen` puts a
  bloc in one of them.
- **Finished auth screens**: sign in, register, reset password and verify email,
  each with its own state, validation, busy state and errors, on REST and
  Firebase.
- **`AppTexts`** (`core/constants/app_texts.dart`) holds what the widgets, the
  validators and the errors say. A localized project gets English and
  Portuguese, following the app's language; another language is one more class.
- **Tests come with the project**: the Dio client, the auth redirect and the
  auth repository.
- **`create table --manual-migration`**, for records that exist only on the
  device. See below.

### Changed

- **The light palette is usable from the start**: black on white with neutral
  greys. It was black on black, so a new app was a blank screen until the
  colors were filled in.
- **A failed load is not retried behind the user's back.** Riverpod's automatic
  retry is off, and Dio retries only `GET` and `HEAD`.
- Generated tests follow private helper methods and getters, seed only required
  parameters, and check a success message only where it is always set.
- The package's README is short; the reference is in `docs/guides/`.

### Fixed

- **Auth.** A failed action on bloc no longer lets an unverified user through,
  a cancelled Google or Apple sign-in no longer repeats an old error, a reload
  or an account deletion no longer signs a signed-out user back in, and a
  session ends only when the server refuses it, not when it is down.
- **`create table`** plans every edit before the first write and undoes all of
  them if one fails. Where the records exist only on the device it writes
  nothing and prints the migration, instead of leaving them behind.
- **`package-name`** leaves a channel's name alone when the iOS id differs, skips
  only real build folders, refuses ids it cannot rename safely, and does not
  follow links out of the project.
- **`Info.plist`** arrays written as `<array/>` are filled instead of repeated,
  and packages are looked up in the pubspec section that matters.
- **`release bump`** writes the changelog first and undoes it if the version
  cannot be written; `l10n extract` undoes its edits on a failure too.
- **On Windows**, a `dart.bat` or `flutter.bat` lying in a project is no longer
  run in place of the real one.

## 12.3.0

What an app needs between "it builds" and "it is in both stores", and workflows
that do what they say.

### Added

- **An Android release workflow.** `build_aab.yml` runs by hand: a signed,
  obfuscated app bundle, its symbols, and an upload to Google Play's internal
  track. `docs/STEPS_FOR_WORKFLOW.md` has its secrets.
- **`docs/STORE_RELEASE.md`**: App Store Connect and Google Play in the order that
  works, with what gets apps rejected.
- **`AppInfo`**: the support email, the privacy and terms addresses and the store
  ids in one file. The "App info from the backend" option lets the backend
  override them; the built-in values stay the fallback.
- **Landing page, privacy policy and terms** (option, off by default): `site/` and
  a workflow that publishes it on GitHub Pages. They are drafts, not legal advice,
  and are not published while a placeholder is left.
- **Store screenshots** (option): a Maestro flow and Fastlane lanes, run on your
  machine.
- **Code push** (option): a Shorebird workflow for Android and a guide.
- **Mixpanel** (option), beside Firebase Analytics behind the same
  `AnalyticsService`.
- **The update gate also suggests.** `latest_version` shows a card the user can
  dismiss once per version; `min_version` still blocks.
- **The review prompt picks its moment.** `ReviewService.recordSuccess()` asks
  after 5 successes and 7 days, at most every 120 days.
- **`moarch env <flavor>`** makes `.env.<flavor>` the active values.
  **`moarch create firebase-apps <project>`** registers an app per flavor in one
  Firebase project.
- **Debugging a flavor in VS Code uses that flavor's values.** `moarch create
  flavors` writes `.vscode/tasks.json`, and each entry in `launch.json` runs
  `moarch env` for its flavor first: about a second when nothing changed.
- With Sentry, each navigation is a breadcrumb.
- **The iOS workflow builds a flavor**, with that flavor's own secrets when they
  exist (`BASE_URL_DEV`).
- Every workflow asks GitHub for no more access than it uses.

### Changed

- **Analytics wait for the user's consent.** Nothing is collected before a yes, in
  Firebase or Mixpanel. A new project asks once; put `AnalyticsConsentSwitch` in
  your settings screen.

### Fixed

- **`--flavor` works on iOS.** `flavorizr.yaml` never asked for the Xcode
  configurations and schemes. `moarch doctor --fix` adds the two instructions;
  then run `dart run flutter_flavorizr`.
- **Reading the flavor no longer throws.** The docs sent you to `F.appFlavor`, which
  nothing set. `AppFlavor.current` replaces it.
- `.env.<flavor>` files are git-ignored, iOS has an icon set per flavor, and
  `launch.json` follows the flavors you have: one debug entry each, `dev`,
  `staging` and `prod`. Entries that cannot run are gone: flavored ones before
  there are flavors, plain ones after. Profile and release builds of a flavor
  run from the command line.
- `doctor` accepts Firebase config files kept per flavor.
- The guides give the real path of a flavored app bundle.
- **iOS builds from CI report to Sentry.** `build_ipa.yml` never passed the DSN,
  so an app built there sent nothing. Add a `SENTRY_DSN` secret. The workflow
  warns when it is missing.
- **Obfuscated traces are readable in Sentry.** With `SENTRY_AUTH_TOKEN`,
  `SENTRY_ORG` and `SENTRY_PROJECT`, the iOS build uploads its symbols. So
  does the Android build. The security checklist has the commands for
  Crashlytics.
- **The secret scan can fail.** A scanner that crashed counted as "no secrets".
  It is now gitleaks, which reads the whole git history, so the first run may
  find an old secret: replace that secret, then list the finding in
  `.gitleaksignore`.
- **The CVE check works in private repositories and on every push.** OSV-Scanner
  reads `pubspec.lock`. The dependency review it replaces needs a GitHub
  Advanced Security licence in a private repository.
- **CI runs every test outside `test/integration/`**, not only `test/unit/`.
- **The supply-chain report runs on Node 24**, which its SBOM tool now requires.
- The security checklist no longer ticks a weekly run and a scan that did not
  exist.

### Existing projects

- With flavors, run `moarch create flavors` again: it adds the debug tasks, the
  `.env.<flavor>` files and the icon sets, and keeps what you have.
- `moarch doctor --fix` offers the Android workflow, `AppInfo`, the analytics
  consent and the new guide, and says what to run next.
- Run `moarch update workflows` and `moarch update docs`. Files you edited are left
  alone.
- Some files only compile together. Update them in one go:
  `moarch update analytics-service di-core main` for analytics (then
  `moarch doctor --fix`, for its platform entries), and
  `moarch update review-service di-core` for the review prompt.

## 12.2.0

From April 2027 Google Play requires an app with sign-in to open signed in after
the user moves to a new Android phone
([the requirement](https://support.google.com/googleplay/android-developer/answer/17492799)).
The REST auth feature now does it. Flutter's stable native interop gets a guide.

### Added

- **Zero-tap sign-in on a new Android phone**, a `moarch init` option for the
  REST auth feature, on by default. Untick it for a permanently private app,
  which Google exempts. It keeps an Android restore key in step with the
  session: made at sign-in, used on the first launch of the next phone, deleted
  at sign-out. A failure is logged and never stops a normal sign-in.
- **Your backend needs four endpoints for it** (`/auth/restore-key/options`,
  `/auth/restore-key`, `/auth/restore/options`, `/auth/restore`). `docs/AUTH.md`
  has their payloads, what the server must check and how to test a transfer.
  Until they exist the app works as before.
- **`docs/NATIVE.md` and the `moarch-native-code` skill**: calling Kotlin, Swift
  or a platform SDK with Pigeon, JNIgen or FFIgen, with a full example of each
  and where the code goes in the project.

### Existing projects

- `moarch doctor` offers a REST project zero-tap sign-in, and `--fix` adds the
  new files, the Gradle dependencies and the `MainActivity` registration. Then
  run `moarch update api-constants` and
  `moarch update auth auth-doc di-core di-data dio-client`. An auth repository
  you edited is left alone: `docs/AUTH.md` lists the lines to add, and `doctor`
  warns until it has them.
- `moarch doctor --fix` also adds the native guide and the skill.

### Docs

- `docs/AUTH.md` of a Firebase Auth project explains the same rule. Google plans
  to build it into Firebase Authentication in the first quarter of 2027, so
  there is nothing to write, only an upgrade before April. The release checklist
  has a line for it.
- The device integrity option says that `app_device_integrity` still needs
  CocoaPods on iOS, whose registry is now read-only.

## 12.1.0

An editor or a script sometimes saves a project file as UTF-16 or Latin-1.
moarch now names every such file it needs and says what to do, instead of
stopping halfway or guessing. It never converts one.

### Changed

- **`moarch doctor` keeps going.** It reports the file, skips the checks that
  need it and runs the rest. `--fix` leaves out only the fixes that need it, and
  a locked `.env.example` no longer stops the others.
- **`moarch update` refreshes the other files** and leaves the unreadable one
  alone, even with `--force`. It now exits 1 when it left one, so a script that
  relied on 0 notices. If a template needs an option from that file
  (`pubspec.yaml`, `app_theme.dart`…), nothing is written.
- **`moarch create theme`, `init` and `api generate` check first.** They name
  every file they cannot read before writing anything. `init` used to fail
  halfway on a Latin-1 `.gitignore` or `README.md` and leave a `main.dart` that
  did not compile.
- **`moarch package-name` renames everything or nothing.** It stops when an
  unreadable file declares or mentions the old id, and warns about any other.
  It now also stops on a file another program has locked, which it used to skip
  without a word.
- **UTF-16 without a byte-order mark counts as unreadable.** moarch used to read
  it as text in which nothing matched, and so guessed the project's options.

### Fixed

- A `.moarch.yaml` that is not UTF-8 text is reported as that, not as a merge
  conflict or a missing file.

### Docs

- The README has a section on files moarch cannot read. The generated README and
  the `moarch-update-scaffold` skill explain the message; an existing project
  gets them with `moarch update readme` and `moarch update ai`.

## 12.0.1

### Fixed

- **`AppCalendar` no longer crashes.** The month arrows of `table_calendar`
  need the framework's own Material, which an app on `material_ui` does not
  have, so the calendar threw as soon as it was shown. `AppCalendar` now draws
  its own header. An existing project gets it with `moarch update calendar`.
- **Generated files are formatted whatever you tick.** Several files (the
  session lock, the feature flags, the auth repositories, a feature's screen)
  came out unformatted with some combinations of options.
- **And whatever you name a feature.** `create feature`, `bloc`, `model`,
  `scope` and `table`, and the routes, endpoints and registrations they add,
  came out unformatted when a name was very short or long, so the project's CI
  failed on `dart format`.

- **`create table` moves the right registration.** It missed one the formatter
  had wrapped (a long feature name), and `create table item` could move
  `order_item`'s instead. Either way the project stopped compiling.

### Changed

- **The generated code is easier to read.** Variables have full names
  (`stackTrace`, `colorScheme`, `isSelected`) in place of `st`, `cs` and `sel`,
  and the long functions in the theme, the UI kit, `main.dart` and the
  design-system preview are split into small named ones. No public widget
  parameter changed.
- `AppDesign.fontSize13` is gone, because only the old calendar header read
  it. If your own code uses it, keep the constant when you refresh
  `app_design.dart`.
- To take the new versions of files you have not edited, run
  `moarch update all`. Edited files are left as they are.

## 12.0.0

**Breaking**

- **Each major version starts afresh.** moarch now looks after projects
  scaffolded by the running major. On an older project `moarch doctor` runs
  only its general checks, and `create`, `update` and `api` stop before writing
  anything. Keep using the version that wrote it
  (`dart pub global activate moarch 11.7.1`), or move it over by hand with the
  list below and set `generated_with: '12.0.0'` in `.moarch.yaml`.
- **`AppConstants` is `AppDesign`**, in `core/constants/app_design.dart`.
  Rename the class and the file with your editor.
- **One set of options for the whole kit.** `AppVariant`, `AppShape` and
  `AppSize` (`shared/widgets/app_variants.dart`) replace `AppButtonVariant`,
  `AppInputVariant`, `AppIconButtonVariant`, `AppLeadingIconVariant` and the
  shape and size enums beside them. The values keep their names.
- **`AppInputConfig` configures inputs only.** Its `variant` no longer tints
  the tabs, the bottom bar, the calendar and the other widgets that are not
  inputs: they take their own `variant`. `AppAccent.of(context, variant)`
  gives any widget its color.
- **Push notifications register by Firebase Installation ID.** Firebase
  replaced registration tokens, so the notifications service calls
  `register()` and listens to `onRegistered` in place of `getToken()` and
  `onTokenRefresh`. The value your backend stores is now an installation ID:
  send to it with `fid` / `fids` in the Admin SDK. `init` and `doctor --fix`
  add the Android and iOS flags it needs. See
  [Firebase's migration guide](https://firebase.google.com/docs/cloud-messaging/migrate/tokens-to-fids).
- `AppAvatar(roundedSquare: true)` is `AppAvatar(shape: AppShape.rounded)`,
  and `AppImageShape` is `square`, `rounded` and `circle`.

### Added

- **Every widget with corners takes a `shape`.** New on cards, list and
  expansion tiles, tags, banners, toasts, sheets, dialogs, tabs, drawers,
  rails, steps, progress bars, timelines, carousels, tables, calendar days,
  avatars, segmented controls, choice chips and the OTP field. The checkbox
  and the file picker now draw the shape they are given, and the signature pad
  takes a `variant`, `type` and `shape`.
- **Missing `variant`, `type` and `size` options**: a `variant` on cards,
  tiles and badges, `type` (tonal, filled, outlined) on tags and banners, and a
  `size` on radios, segmented controls, choice chips and the OTP field.
- **`AppShadows`**, a theme extension: `context.shadows.card` and
  `context.shadows.overlay`, stronger on a dark theme. The kit reads its
  shadows there.
- **Shared opacities** in `AppDesign`: `disabledOpacity`, `tonalOpacity` and
  `borderOpacity`.
- **One layout for `assets/`.** `init` creates `brand/`, `icons/`, `images/`
  and `fonts/`, lists the bundled ones in `pubspec.yaml`, and writes
  `assets/README.md` (what goes where, naming, 2x and 3x files) and
  `AppAssets`, the constants for their paths. The launcher icon sources moved
  from `assets/icon/` to `assets/brand/launcher/`, which is not bundled.
- `AppImage` draws a themed icon when a picture is missing, instead of looking
  for a placeholder file no project had.
- **Two fonts, ready to use.** `init` bundles Familjen Grotesk for headings and
  Figtree for text (Google Fonts, Open Font License) in `assets/fonts/`,
  declares them in `pubspec.yaml` and wires them into `AppTheme` through
  `AppDesign.displayFont` and `AppDesign.bodyFont`, which replace
  `AppDesign.fontFamily`.
- `AppActionSheet` takes a `shape`.
- **Commands check before they write, and say what is wrong.**
  - `create`, `update` and `api` refuse a folder that is not a project,
    instead of building half of one there.
  - `create feature`, `create bloc` and `create scope` refuse a name whose
    classes the project or Flutter already has, and name the file.
  - `create feature --tag` refuses a project with no API client.
  - `create flavors` refuses repeated names, two production flavors, and names
    Android or Dart keep (`test`, `debug`, `main`, `default`...).
  - `create table` refuses a field named like a member of drift's `Table`
    (`text`, `tableName`, `primaryKey`...).
  - `create theme` with no terminal asks for `--yes`.
  - A file that is not UTF-8, invalid YAML, a missing program or a question
    with no terminal gets one sentence that says what to do.
- The design-system screen shows each `AppShape` across the kit, and
  `docs/THEME.md` explains which layer owns which value.

### Fixed

- **Firebase Auth with Crashlytics compiles.** `AppException` read a variable
  that did not exist when both options were on.
- Every widget `moarch create widget` writes passes `dart format`, so the
  generated CI no longer fails after adding one.
- A verification e-mail that could not be sent is logged instead of ignored.
- `create table` and `.empty()` factories read every field of a model whose
  fields carry doc comments with commas or apostrophes.
- `.empty()` gives an enum its first value, and `Duration` and `Uri` a value
  that exists.
- `moarch api generate` refuses a spec nested more than 1,000 levels deep every
  time, instead of only when the parser runs out of stack.
- `create flavors` no longer records files it removed after a failure.
- `BiometricService` no longer passes the iOS `cancelButton` that local_auth
  deprecated, which failed `flutter analyze` in a new project.

### Changed

- Every package floor is at its latest release, except `geolocator`, whose
  newest version conflicts with `connectivity_plus`. New projects pin Flutter
  3.50.4.

### Removed

- The compatibility code for projects from before 12.0.0: moved files, the
  single-file locator, the `domain/` folder, and the values written in place of
  missing design tokens. `doctor` no longer offers what earlier releases added.

## 11.7.1

### Changed

- **Generated code carries almost no comments.** Comments that repeated the
  code or explained a design are gone; what is left is one line each, for a
  fact the code cannot say (a platform quirk, a workaround, an anchor such as
  `// moarch:routes`). Doc comments (`///`) on public classes and members are
  one sentence. Nothing a generated project does has changed. Run
  `moarch update all` to refresh the files you have not edited.
- **The agent guide teaches the same rule.** `AGENTS.md` ("Comments near
  zero") and the `moarch-make-readable` skill now tell agents to delete a
  comment that restates the code, turn one that explains it into a name, move
  a design note to `docs/`, and keep only the one-line facts above. Refresh
  them with `moarch update ai`.

## 11.7.0

### Added

- **`moarch api generate`: the API client from the backend's OpenAPI spec.**
  Download the spec from the backend (FastAPI serves it at `/openapi.json`),
  then `moarch api generate --from <path>` copies it to `api/` and builds
  `lib/core/api/` with swagger_parser and then build_runner. You get one
  client class per tag of the spec, one method per endpoint, and every
  payload as a freezed API model with the spec's own JSON keys. `Api` is
  registered over the app's Dio, so the calls keep its interceptors. Run it
  again (with no `--from`) whenever the backend changes. It refuses a
  project without Dio, and a `.fvmrc` older than Flutter 3.47.
- **The first run sets the project up.** It writes `swagger_parser.yaml`,
  adds swagger_parser as a dev dependency, registers `Api` in
  `data_module.dart`, and gives `build.yaml` an `api` target, so the app's
  `field_rename: snake` no longer renames keys the spec writes in camelCase.
  Where nobody has edited them, it also refreshes `analysis_options.yaml`
  (`lib/core/api/` excluded, like `*.g.dart`), `docs/NETWORKING.md` (a new
  "API client" section), `AGENTS.md` (the client's rules),
  `.claude/settings.json` (edits to `lib/core/api/` denied) and the CI
  workflow (a `dart run swagger_parser --check` step), and adds a
  `moarch-api` skill. An edited file is left alone, and the command prints
  the `moarch update <name> --diff` that shows the change.
- **`moarch create feature <name> [--tag <tag>]` on the API client.** The
  remote datasource gets one method per endpoint of the tag, each the
  client's own call inside `safeApiCall`. The repository's `fetchAll()`
  loads the tag's list endpoint. The feature uses the API models and has no
  `data/models/`. With no matching tag it writes the Dio datasource and
  lists the tags that exist. Offline-first features keep the Dio datasource.
- **Endpoints a feature does not call yet.** A later `api generate` never
  touches a feature. Instead it lists, per datasource, the endpoints in its
  tag that the datasource does not call.
- `moarch create tests` names the datasources on the API client, which get
  no integration tests: it reads Dio calls only.
- `add-endpoint` sends an agent to the API client before Dio in a project
  that has one.

### Fixed

- **A fresh project passes `dart format --set-exit-if-changed`.** About 30
  generated files per stack were not in the shape `dart format` writes (long
  argument lists, missing trailing commas, import groups, stray blank lines),
  so the generated CI failed on its first push. The templates are now
  formatted, and the ones assembled from options (`main.dart`, the router,
  `AppException`, the DI modules, a feature's registrations, notifier and
  bloc) are formatted as they are generated, so the result does not depend
  on a feature's name length. A test scaffolds both stacks and runs the real
  `dart format` on them.
- **`swagger_parser.yaml` names methods after the verb and path.**
  `use_path_for_method_names` is on (`getOrders`, `getOrdersByOrderId`), so
  the client's names read the same whatever operation IDs the backend sends.
- **`app_dialogs.dart` parses again.** `moarch init`, `create widget dialogs`
  and `create widget confirm-dialog` wrote it with an extra closing brace, so
  a new project did not compile. `moarch update dialogs` replaces a copy you
  have not edited.
- **`moarch create` refuses a name it cannot use.** `feature`, `model`,
  `bloc`, `scope`, `table`, `empty-factories` and `tests` now stop on a name
  that is not letters, digits and underscores starting with a letter, is a
  Dart reserved word (`class`, `default`) or becomes one in the generated
  code (`class_`, and `await` or `yield` in async code), or is a Windows
  device name (`nul`, `con`). Before, `moarch create feature ../../x` wrote
  files outside the project and `create feature class` wrote `ApiConstants`,
  the router and the locator in a form that does not parse.
- **`moarch create feature` refuses a name the project already uses.** A
  name whose classes clash with Flutter's or Riverpod's (`list` gives
  `ListView`, `form` gives `FormState`, in any spelling such as `list_` or
  `form__field`) stopped the project compiling. A name `AppRoutes` already
  routes to another screen (`home`, `splash`, and `login` or `register` with
  auth) printed a route that led to `init`'s screen instead of the new one.
  A name `ApiConstants` already declares for another path (`auth_account`
  is `/auth/me`) pointed the new datasource at that path. A name whose
  constant would clash with a member `AppRoutes` or `ApiConstants` already
  has (`hash_code`, `to_string`, `feature_detail_of`) stopped the project
  compiling.
- **`moarch create feature` no longer crashes on a project file that is not
  UTF-8** (a `.moarch.yaml`, `pubspec.yaml` or `app_routes.dart` saved as
  UTF-16). It names the file and writes nothing, and a failed run puts back
  the files it patched byte for byte.
- **`moarch api generate --from` takes only a file, and keeps the saved spec
  when the file is not one.** moarch makes no network requests: an address
  (`https://…`) is refused before anything is read, with the `curl` line
  that downloads the spec. The file is checked before anything is written,
  so a Swagger UI page saved by mistake no longer replaces `api/openapi.json`
  or deletes the other format's copy. A spec that cannot be read as UTF-8,
  or is nested too deeply to read, is reported instead of crashing. A spec
  is saved as `openapi.json` only when it is strict JSON, the way
  swagger_parser reads that extension; one only YAML accepts (a trailing
  comma) is saved as `openapi.yaml`. A spec that cannot be saved (a
  read-only file) is reported as such and leaves no `.part` file behind. An
  old spec in the other format that cannot be deleted is a warning: the
  config still points at the new spec. A commented-out `schema_path:` line in
  `swagger_parser.yaml` is left alone, and the real key is repointed.
- **`moarch l10n extract` no longer writes code that does not compile.**
  Labels such as "Continue", "New" and "Default" get a key that is not a Dart
  reserved word (`continueLabel`); a sentence split over adjacent string
  literals is reported whole instead of being rewritten in two; a string in
  a `State` field initializer (`static` ones too), a constructor or
  `initState` is reported, because `context` cannot be read there; a
  parameter such as `Widget Function(BuildContext) builder` is no longer
  taken for the context; and with easy_localization a new key never reuses
  the name of a nested group.
- **`moarch create model --from-json` handles any JSON key.** `default`,
  `@odata.etag`, `$type` and keys with a quote or a backslash now give a
  model that parses, with the key escaped in `@JsonKey(name: ...)`. Two keys
  that give the same field name (`_id` and `id`) both keep a field: the
  second is numbered (`id2`).
- **`moarch init` run again keeps `.moarch.yaml`'s records.** It no longer
  replaces the manifest with one that has only the files it just wrote, so
  `moarch update` still knows which files are untouched.
- **A `.moarch.yaml` that cannot be read (a merge conflict left in it) is said
  so**, by `update` and `doctor`, and no command replaces it: one that writes
  files says they went unrecorded until it is repaired, and `create tests`
  keeps every existing test meanwhile. A path with an apostrophe no longer
  makes the manifest unreadable.
- **`moarch update` in CI asks for `--yes`** instead of crashing with "No
  terminal attached" when there is something to refresh.
- **`moarch create feature` rolls back what it patched.** A run that fails
  part-way puts `ApiConstants`, the locator, the routes and `.moarch.yaml`
  back as they were, so the project still compiles.
- **`moarch init` only replaces the stock `README.md` and `lib/main.dart`.**
  It recognises the README of every `flutter create` from 3.29 to 3.50.
  A README the team added a section to, or a `main.dart` that does more than
  `runApp`, is kept even while it still has the template's own text.
- **`moarch doctor --fix` keeps every fix to `Info.plist`.** A later fix no
  longer writes back the file as it was when the diagnosis ran, which undid
  the earlier one. Its failure message now says which files were not
  restored.
- **`moarch package-name` rollback.** A rename that only changes case no
  longer deletes `MainActivity.kt` when a later step fails on a
  case-insensitive disk.
- **`moarch create tests` leaves a test you edited alone** when the project
  has a `.moarch.yaml`, even if the header line is still in place. Tests
  written before runs recorded them still rely on the header.
- **`compileSdk` and `minSdk` lines with a trailing comment** are patched
  without breaking the parenthesis.
- **Generated tests for record and generic parameters parse.** A record gets
  a value per field, and a type parameter gets an untyped `null`.

## 11.6.1

### Fixed

- **The agent skills agree with `AGENTS.md` on splitting a screen.** The
  `moarch-review` checklist and `moarch-make-readable` asked for private
  widget classes; they now ask, like `AGENTS.md` and `moarch-build-screen`,
  for public section classes, one per file, in `presentation/widgets/`. An
  existing project gets the fix with `moarch update ai`.

## 11.6.0

### Added

- **A request ID on every Dio call.** `lib/core/network/request_id.dart`'s
  `RequestIdInterceptor`, first in the chain, sets `X-Request-ID` once, so a
  call's retries share it; moarch-py logs the request under it and returns
  it. `AppException.requestId` holds the ID of the call that failed (the
  server's answer, or the one the app sent), and the error's log line shows
  it. `docs/NETWORKING.md` explains it. A Dio project from before this gets
  the file from `moarch doctor --fix`, then `moarch update dio-client exception`.
- **Error reporting (Sentry)**, a Backend / networking option on both stacks:
  `sentry_flutter` started in `main.dart` from `SENTRY_DSN` (a
  `--dart-define`, release builds only), both error handlers and every
  `AppException` reporting to it (a Dio failure tagged with its
  `request_id`), `AppLogger` records as breadcrumbs, and with Dio
  `sentry_dio` for spans and trace headers. A project that adds the packages
  later gets it with `moarch update main exception logger dio-client`.

## 11.5.0

### Added

- **Sign in with Google for the REST auth feature**, a checklist option beside
  Sign in with Apple, on both stacks: `google_sign_in` gets the ID token and
  `POST /auth/google` `{id_token}` trades it for a session (the endpoint
  moarch-py serves). `kGoogleServerClientId` and `kGoogleIosClientId` hold the
  client ids, and `Info.plist` gets `GIDClientID` and the URL scheme. A project
  that adds `google_sign_in` gets it with `moarch update auth`.
- **`AppException.code`**: the API's own name for a failure, read with its
  message from `{"error": {"code", "message"}}` (moarch-py) or a flat
  `{"message", "code"}`. 401, 403 and 423 (a locked account) now arrive as
  an `AuthException`, so the auth flow handles them.

### Changed

- `AppException.fromDioError` used to read only a top-level `message`, so a
  moarch-py backend's messages never reached the screen. `moarch update exception`
  refreshes `app_exception.dart` in an existing project.

## 11.4.0

### Changed

- **Strict typing in new projects.** The generated `analysis_options.yaml`
  adds `strict-casts` and `strict-inference` next to `strict-raw-types`, and
  the `avoid_dynamic_calls`, `always_declare_return_types`,
  `type_annotate_public_apis` and `strict_top_level_inference` lint rules, so
  `dynamic` cannot slip into the app unnoticed. Every template passes them.
  Existing projects: `moarch update analysis-options` brings it in (expect
  analyzer findings in code written before; fix them or the CI step fails).
- The design-system preview passes `<void>` to `showDialog` and
  `showModalBottomSheet`, which `strict-inference` requires.
- moarch's own code is held to the same rules.

### Fixed

- `AppException.fromDioError` reads `message` only from a JSON object
  body. An HTML error page (a proxy's 502) used to make it throw and return
  `UnknownException`, losing the status code; it now becomes a
  `ServerException` with Dio's message and the status code.
- `moarch create widget all` no longer writes an `OnboardingGate` that cannot
  compile in a project without `PreferencesService` (any project made without
  the onboarding or dark theme option): `all` leaves it out and says how to
  add it. `moarch create widget onboarding-gate` now writes
  `preferences_service.dart` and adds `shared_preferences` when they are
  missing, and prints the line that registers the service.
- `moarch create tests` no longer writes `import '…/stream<list<…>>.dart'`
  for a repository method returning a `Stream` (the offline cache's
  `watchAll()`). A Stream is stubbed with `Stream.empty()`, which needs no
  import, and a type that cannot be a file name is never guessed into one.
- The offline-first repository awaits the cached read inside its `try`
  (`return await _local.readAll()`), so an error from it reaches the
  `catch` (`unawaited_return_in_try_block`).

## 11.3.0

### Added

- **Presets.** `moarch init` first asks what you are building: *Let me
  decide* (the usual defaults) or one of nine kinds of app (FinTech,
  e-commerce, social, health, field service, content, personal utility, AI
  assistant, MVP on Firebase). A preset pre-ticks both checklists for that
  kind of app and locks the options it cannot do without (a FinTech app keeps
  biometrics, the auth feature and the update gate). Every option stays
  visible and the rest can be toggled. `--preset <slug>` skips the question;
  it cannot be combined with `--all`. Nothing records the preset: later
  commands detect options from disk as before.
- **Two skills for understanding the code.** `moarch-make-readable` renames
  confusing variables, functions and classes, splits functions that do
  several things and comments the parts a reader would stop at, without
  changing behaviour (and keeps a model's JSON keys when a field is
  renamed). `moarch-explain` answers how something works by tracing it
  through the project's files, explains each Flutter and Dart concept on the
  way with a link to its docs, and ends with something to try and a question
  to check the idea. The generated `AGENTS.md` now asks for clear names and
  why-comments, and for a plain-words recap of every change: what changed,
  what now happens when the app runs, and the concepts it uses. Existing
  projects: `moarch doctor --fix` offers the two skills, and `moarch update
  agents` refreshes `AGENTS.md`.
- **Security and product features.** Two new `init` checklists. *Security*
  adds device integrity (root/jailbreak checks and Play Integrity / App
  Attest verified by the backend), a screenshot and screen-recording block,
  a session lock after time away, and certificate pinning for the Dio
  client. *Product features* adds onboarding pages, report and block
  (Firestore or REST), a share sheet, the store review prompt, location, a
  barcode/QR scanner, Apple Health and Health Connect, in-app purchases
  verified by the backend, a WebSocket, on-device voice and on-device search
  (with on-device AI), and a signature pad in the UI kit. Each one declares
  its permissions, usage descriptions and entitlements, and has a row in
  `docs/SERVICES.md`. The presets tick the ones their kind of app needs: the
  FinTech preset now requires integrity, the screenshot block and the
  session lock, and the social one requires report and block. The services
  are one table, `ServiceOptions`, which `init`, `update` and `doctor` read.
- **On-device AI (Gemma 4 via LiteRT-LM).** A new *Backend / networking*
  option writes `core/services/llm_service.dart`: an `LlmService` running
  Gemma 4 E2B on the device through `flutter_edge_ai` and
  `flutter_edge_ai_litertlm` (flutter_gemma's successor). The model is
  downloaded on first run (~2.6 GB, a pinned catalog build) in an Android
  foreground service. `init` declares that service and its permissions in
  `AndroidManifest.xml` and raises `minSdk` to 30. It is registered in the
  core module, listed in `docs/SERVICES.md`, refreshed by `moarch update
  llm-service`, and `doctor --fix` checks its manifest entries. The `ai`
  preset starts from it.

### Fixed

- `moarch create feature` in a project with no backend (neither `dio` nor
  `cloud_firestore`, and no offline cache) no longer writes a Dio remote
  datasource that does not compile. The remote datasource is not offered
  there, and `--all` skips it. The feature gets the local datasource, the
  repository and the screen.
- `flutter analyze` no longer warns about an unused `injector.dart` import in
  `config/di/data_module.dart` in a project without the auth feature. The import stays for `moarch create feature`,
  marked as such. Existing projects: `moarch update di-data`, while the file
  is still the generated one.

## 11.2.0

### Changed

- **Flutter 3.50.0.** The generated `.fvmrc` pins 3.50.0 (Dart 3.14), the
  stable that follows 3.47 — 3.48 and 3.49 were beta only. The package
  floors stay as they are: material_ui 1.11 and cupertino_ui 1.1.6 are the
  newest releases and run on it. `compileSdk` is still floored at 37, since
  3.50 still defaults to 36. Existing projects: `moarch update fvmrc` (an
  unedited `.fvmrc`), or `fvm use 3.50.0`.

### Fixed

- A project with flutter_localizations analyzes clean on 3.50. gen-l10n
  still lists flutter_localizations' Material and Cupertino delegates in
  `AppLocalizations.localizationsDelegates`. 3.50 deprecates those
  delegates, and the generated `type=lint` ignore does not cover
  `deprecated_member_use`, so `flutter analyze` failed on
  `lib/l10n/app_localizations.dart`. `l10n.yaml` now gives gen-l10n a
  `header` that ignores that one diagnostic in its output. `main.dart`
  already registers material_ui's delegates and never reads that list.
  Existing projects: `moarch doctor --fix` adds the header to `l10n.yaml`
  once `.fvmrc` pins 3.50, then run `fvm flutter gen-l10n`.
- `init` on a Flutter 3.50 project no longer leaves `material_ui` at
  `^1.1.0`. `flutter create` writes that entry itself since 3.50, and `init`
  kept any constraint it found. It now raises a caret constraint that is
  inside moarch's range but below its floor; every other command still
  leaves existing constraints alone.
- `docs/GENERATE_JKS_FILE.md` no longer tells you to apply
  `id("kotlin-android")`. `flutter create` has not written it since 3.47:
  on AGP 9 the Flutter Gradle plugin applies Kotlin itself, and 3.50 warns
  that an app applying it "will cause build failures in future versions of
  Flutter". Existing projects: `moarch update jks-doc`, and drop the line
  from `android/app/build.gradle.kts` if you copied it.

## 11.1.0

### Added

- **`moarch package-name <id>`** (alias `bundle-id`) replaces the
  `com.example.<name>` id `flutter create` writes, which Google Play refuses.
  It reads the ids the project declares (`applicationId`, `namespace`,
  `MainActivity`'s package, the iOS and macOS bundle ids) and rewrites every
  mention: Gradle, the Xcode project, entitlements, Linux, the Windows company
  name and macOS copyright, `flavorizr.yaml` (flavor suffixes kept), fastlane,
  the deep-link docs and the app's own code. `MainActivity` and the rest of
  its package move to the new package's folder in every source set. The iOS
  id defaults to the same one with snake_case segments in camelCase
  (`my_shop` → `myShop`); `--ios-bundle-id` sets another, `--dry-run` lists
  the changes. Build output and `.fvm/` are skipped, and Firebase configs are
  reported rather than rewritten — register the new id and run
  `flutterfire configure`. Files `.moarch.yaml` vouched for stay recorded as
  untouched.
- `moarch doctor` notes a project whose app id is still `com.example.*`
  (informational: it builds, and doctor still exits 0).
- The generated README lists `moarch package-name`, and
  `docs/CHECKLIST_BEFORE_DEPLOYMENT.md` points to it from the `applicationId`
  item. Existing projects: `moarch update readme deploy-checklist`.

## 11.0.0

### Breaking

- **Material and Cupertino are packages.** Every generated file imports
  `package:material_ui/material_ui.dart` and
  `package:cupertino_ui/cupertino_ui.dart` instead of the framework copies,
  which Flutter froze in 3.44 and deprecates in 3.50. `init` adds both
  packages, `main.dart` takes the localization delegates from material_ui
  (`GlobalMaterialLocalizations.delegates`, with easy_localization's own
  delegate beside them). No `MaterialUiCompatibilityBridge`: it is deprecated,
  and the dependencies still on `flutter/material.dart` (table_calendar,
  sign_in_with_apple) read nothing from the theme that matters.

  Existing projects: `moarch update all` refreshes every file moarch wrote;
  for the rest run `dart fix --apply --code=migrate_design_widgets`, then
  `flutter pub add material_ui cupertino_ui`. Both need Flutter 3.47, the
  `.fvmrc` pin.
- **Dependency majors.** go_router 18, cached_network_image 4 (both on
  material_ui), skeletonizer 3, file_picker 13, permission_handler 13,
  flutter_local_notifications 23 and the Firebase line (firebase_core 5,
  firebase_auth 7, cloud_firestore 7, firebase_messaging 17,
  firebase_crashlytics 6, firebase_analytics 13: Firebase iOS SDK 13,
  Android BoM 35, minSdk 24). The generated code needed no change for them.
  permission_handler 13 and flutter_local_notifications 23 compile against
  API 37, so `init` now writes
  `compileSdk = maxOf(flutter.compileSdkVersion, 37)` and `doctor --fix`
  does the same for an existing project.
- **No `ios/Podfile` is written any more.** Since Flutter 3.44 plugins come
  through Swift Package Manager and a new project has no Podfile; writing one
  switched the project back to CocoaPods. An existing Podfile is still
  narrowed to the camera and photo groups; under SwiftPM permission_handler
  compiles the groups whose usage description is in `Info.plist`, which
  `init` writes.

### Fixed

- **`create theme` dropped offline sync from `main.dart`.** It rendered
  main.dart from its own parameter list, which lacked `withSync` and the
  status listener, so switching the theme on a project with sync silently
  removed `SyncService.start()` and `SyncStatusListener`. Every file the
  switch rewrites now comes from its catalog entry, the same call `update`
  makes, and a test scaffolds both stacks and checks `init` and the catalog
  agree.
- **iOS notifications under the UIScene lifecycle.** The
  `UNUserNotificationCenter` delegate `init` adds to `AppDelegate.swift`
  landed next to plugin registration, which the 3.41+ template runs after
  launch — too late for the notification that opened the app. It goes into
  `didFinishLaunchingWithOptions` now. `doctor` also moves a project that
  `init` patched before UIScene onto it (`UIApplicationSceneManifest` in
  `Info.plist`, plugins registered from `didInitializeImplicitFlutterEngine`),
  which the Flutter CLI's own migration refuses for a non-stock AppDelegate;
  Xcode 27 does not launch an app without it.
- **FCM's `remote-notification` background mode** was skipped when
  `Info.plist` already had a `UIBackgroundModes` array; it is added to the
  array now, and `doctor` checks for it.
- `create feature` with a local datasource no longer writes a
  `connectivity_service.dart` nothing used or registered.
- `release bump --changelog` added a duplicate entry to a CRLF changelog.
- `doctor` on a fresh clone said to run `init` for the missing `.env`; it now
  points at `.env.example` and `--fix` copies it.

### Changed

- The iOS workflow pins Xcode (`maxim-lobanov/setup-xcode`, latest stable):
  App Store Connect refuses uploads not built with Xcode 26 since April 2026.
- The generated workflows use the current action majors: checkout v7,
  upload-artifact v7, download-artifact v8, setup-node v7,
  dependency-review-action v5 (`moarch update workflows`).
- `.moarch.yaml` keeps `generated_with`, the version `init` scaffolded with,
  apart from `version`, which every save restamps — so `doctor`'s offers to
  older projects survive an `update`.
- Packages the widget kit, `doctor --fix` and `create flavors` add are
  constrained through the version table instead of `any`.
- `doctor` reads the project once per run; `ScaffoldContext` caches what it
  reads, which makes `update` on a large project noticeably faster.
- `DartSource.addImports` places an import after prefixed, combinated and
  double-quoted imports too.
- The deployment checklist asks for `ITSAppUsesNonExemptEncryption`.

## 10.4.0

### Added

- **Features with no API.** In a project with the cache, `moarch create
  feature` with the local datasource and no remote one now writes a working
  feature. Its repository reads and writes `LocalCache` alone (`fetchAll`,
  `watchAll`, `create`, `update`, `delete`), and on Riverpod the notifier and
  view follow `watchAll()` like a cached feature. Before, it got a stub
  repository whose `fetchAll()` threw `UnimplementedError`.
- **Offline apps.** The offline-first cache no longer needs Dio in `init`.
  With neither Dio nor Firestore, the project is an offline app:
  `create feature` starts with the remote datasource unticked. Offline sync
  still needs Dio and is skipped without it.

### Fixed

- **A schema upgrade could wipe records that exist only on the device.**
  `AppDatabase.onUpgrade` drops and recreates every table, which is right for
  a copy of the API but wrong for a local-only feature. When the project has
  one (`ScaffoldContext.keepsLocalRecords`), `onUpgrade` now creates only the
  new tables and drops nothing; changed tables are migrated with `drift_dev
  make-migrations`. `init` writes it that way for an offline app.
  `create feature` switches an untouched `app_database.dart` over when it
  writes the first local-only feature, and warns when the file was edited.

  Existing projects: if a feature already has a local datasource and no
  remote one, run `moarch update app-database`. Its stub repository is the
  team's file and is left alone; replace it by hand with the shape in
  `docs/OFFLINE_FIRST.md` → "Features with no API" (`moarch update
  offline-doc` brings that section).

## 10.3.0

### Fixed

- **Editing or deleting a record created offline lost the change.** The write
  was queued under the record's temporary negative id (`PUT /orders/-1712…`),
  the server answered 404 and it was dropped — and a delete let the record
  come back with the POST. Each queued write now records the record it
  changes (`enqueue(…, recordId:)`); when a create is answered, the server's
  id (`SyncService.createdIdOf`, the response's `id` by default) replaces the
  temporary one in the path and body of every write queued for it, and a
  create the server refuses takes them with it.
- **A refresh hid changes that were not sent yet.** `fetchAll` replaced the
  cache with the server's list while writes were still queued for it (a 5xx
  backing off), so the change vanished until the sync. While a collection has
  unsent writes, `fetchAll` now answers from the cache, and the refetch after
  the sync brings the server's list.

  Existing projects: `moarch update sync-queue sync-service app-database`,
  then pass `recordId:` in each synced repository's `create` / `update` /
  `delete` and add the `_sync.hasPending` check to its `fetchAll` (a feature
  created from now on has both). The queue's two new columns are added to an
  existing database when it opens; nothing is dropped.

### Added

- **An `Idempotency-Key` on every queued write**, the same across its
  retries, so an API that honours it applies a write once even when its
  answer was lost.
- **Sync status on screen.** `lib/shared/widgets/sync_status.dart` has
  `SyncStatusListener`, mounted around the app in `main.dart`, which shows a
  toast for each write the server refused, and `SyncStatusBanner`, the count
  of changes waiting with a "Sync now". A sync project from before this gets
  them from `moarch doctor --fix`, then `moarch update main`.
- **Encrypted local database**, a new `init` option beside the cache: the
  drift database is encrypted with SQLite3MultipleCiphers (selected through
  `hooks.user_defines.sqlite3.source` in `pubspec.yaml`) and a random key
  kept in the Keychain / Keystore (`lib/core/database/database_key.dart`).
  `doctor` flags a project whose pubspec lost the cipher build. New projects
  only: a database already written in the clear is replaced on first open.
- **Firebase Analytics**, a new `init` option: `AnalyticsService`
  (`lib/core/services/analytics_service.dart`), an interface with a Firebase
  implementation, registered in `core_module.dart`, and an
  `AnalyticsRouteObserver` in the router that logs every screen view.
- **Feature flags**, a new `init` option: typed switches with defaults in
  `lib/core/services/feature_flags.dart`, read from where the gates read
  theirs — the `config/flags` document with Firestore, `GET /config/flags`
  with Dio — through `featureFlagsProvider` or `FeatureFlagsCubit`.
- **App icons.** Every project gets `flutter_launcher_icons.yaml` (and the
  dev dependency): one 1024px `assets/icon/icon.png`, then
  `fvm dart run flutter_launcher_icons`. `moarch create flavors` writes one
  `flutter_launcher_icons-<flavor>.yaml` per flavor; `docs/FLAVORS.md` says
  how iOS picks each flavor's icon.

### Changed

- **`.fvmrc` pins an exact Flutter release** (`3.47.9`) instead of the
  `stable` channel. A channel is whatever commit each machine installed it
  at, while CI resolved the newest stable, so two checkouts could build on
  two SDKs. To move to a newer Flutter, edit the version in `.fvmrc` and run
  `fvm install` then `fvm use`. An existing project keeps its `.fvmrc` until
  `moarch update fvmrc`.

## 10.2.0

### Breaking

- **No Android build workflow.** `init` no longer writes
  `.github/workflows/build_apk.yml`: an Android release needs no Mac, so it is
  cheaper built locally (`fvm flutter build appbundle --release`, signed with
  the keystore from `GENERATE_JKS_FILE.md`). A project that has the file keeps
  it — `update` no longer manages it, so delete it by hand, with the four
  `ANDROID_*` / `KEYSTORE_*` secrets.
- **Every shape enum of the kit starts with `square`** (`AppButtonShape`,
  `AppInputShape`, `AppTextButtonShape`, `AppIconButtonShape`,
  `AppLeadingIconShape`). An exhaustive `switch` of your own over one needs
  the new case. `AppIconButton.shape` (and the app bar's `backShape`, the
  sheet's `dismissShape`, the search field's `clearShape`) is now nullable:
  unset means a circle, or a square in a square app.

### Added

- **Sign in with Apple.** The Firebase auth feature always has it, through
  FirebaseAuth's `AppleAuthProvider` — App Store review requires it in an app
  that offers Google sign-in — and deleting the account revokes the Apple
  grant, which review also requires. The REST auth feature gets it from the
  new **Sign in with Apple** checklist option: `sign_in_with_apple` returns
  the identity token and `POST /auth/apple` trades it for a session; the
  backend verifies it. `Runner.entitlements` declares the capability, and
  `docs/AUTH.md` / `docs/FIREBASE_SETUP.md` have the Apple-side steps.
- **Password reset and email verification** in both auth features: a
  forgot-password screen (a Firebase link, or a REST code to
  `/auth/password/forgot` then `/auth/password/reset`), and a verify-email
  screen the router holds a signed-in user on until the address is verified
  (Firebase sends the email at sign-up; REST reads `email_verified` off
  `GET /auth/me`, true when the API sends none). Existing projects:
  `moarch doctor --fix` writes the two screens and their `AppRoutes` paths,
  then `moarch update router auth`.
- **`moarch release bump <major|minor|patch|build>`** raises `version:` in
  `pubspec.yaml`, always with a higher build number, as both stores require.
  `--changelog` adds a `## x.y.z` entry to `CHANGELOG.md`.
- **`moarch l10n extract`** moves hard-coded strings in screens
  (`Text(...)`, `title:`, `label:`, `hintText:`…) into every translation
  file — `.arb` or easy_localization JSON — and rewrites each to read its key,
  removing a `const` that would no longer compile. What it cannot move safely
  (an interpolation, braces, no `BuildContext`) is listed instead. `--dry-run`
  previews it; the UI kit is never touched.
- **One corner setting.** `AppConstants.corners` (`square`, `soft`,
  `rounded`) scales every radius token, so the theme and the whole kit follow
  it — a square app is one line. True circles stay round. Existing projects:
  add the block from `moarch update constants --diff` to `app_constants.dart`;
  until then the widgets read their corners as rounded.

### Changed

- **The iOS workflow compiles once.** `flutter build ios --config-only`
  configures the project and `xcodebuild archive` is the only build, which
  roughly halves the macOS minutes. It now asks for an export method
  (development, ad hoc or App Store), obfuscates the Dart code and keeps the
  debug symbols as an artifact, and with an App Store Connect API key in the
  secrets uploads the IPA to TestFlight. The build number is `pubspec.yaml`'s
  — raise it with `moarch release bump`. `moarch update workflow-ios`.
- **CI does each check once.** The separate SAST job is gone (its analyze and
  format check ran again what the unit job runs), along with its report step;
  formatting is checked in the unit job, a newer push cancels the stale run,
  and every job has a timeout. `moarch update workflow-ci`.
- **No workflow runs on a schedule.** The supply-chain report runs on release
  tags and by hand, so an untouched repository no longer fails on its own and
  emails you weekly. `moarch update workflow-scan`.
- **Screens are split by section, not by widget.** The agent guide, the
  build-screen skill and `docs/CODE_STANDARDS.md` now say to extract a
  screen's large parts — header, summary, list item, form, footer — and keep a
  single `AppInput` or `AppButton` inline, never one file per text field.
  `moarch update agents ai docs`.
- Firebase projects with Firebase Auth no longer import `firebase_core` beside
  `firebase_auth` in `app_exception.dart` and `safe_firebase_call.dart`; the
  `unnecessary_import` it caused failed `flutter analyze`.
  `moarch update exception safe-firebase-call`.
- `analysis_options.yaml` excludes the platform folders itself. Flutter
  3.47's `pub get` appended them otherwise, and `moarch update` then reported
  the file as edited in every new project. `moarch update analysis-options`.

### Offline-first, guides and codegen

- **`moarch create table <feature>`: a drift table per feature, read from its
  model.** In an offline-first project, once a feature's freezed model has its
  fields, the command writes `data/tables/<feature>_table.dart` with one
  column per field and `@UseRowClass`, so drift returns the model itself and
  there is still one data type per feature. Primitives and `DateTime` get
  their own column type, an enum is stored by name, a nested model or a `List`
  / `Map<String, …>` is stored as JSON; a field nothing fits is reported and
  nothing is written. It registers the table in `AppDatabase`, bumps
  `schemaVersion`, moves the feature's local datasource and its locator
  registration from `LocalCache` onto the table, and keeps the API's order in
  a `listOrder` column. Offline, the datasource can now filter, sort and
  search in SQL. Run it again after changing the model: the table and the
  datasource's row mapping follow, and the queries you added stay. A file you
  edited is never rewritten; the change is printed instead.
- **Migrations.** `AppDatabase` now rebuilds every table that copies the API
  on an upgrade (the cache and each feature table), skipping the sync queue,
  and `LocalCache.clearAll()` empties every table on sign-out. `build.yaml`
  configures drift's `make-migrations`, so
  `fvm dart run drift_dev make-migrations` saves each schema version and
  writes the upgrade tests. Existing projects: `moarch update app-database
  local-cache build-yaml`.
- **Online means the API answers.** With Dio, `ConnectivityService` no
  longer trusts a network interface alone: it sends a `HEAD` to `BASE_URL`
  (3-second timeout), and any response counts. Wifi behind a captive portal
  now reads as offline. Firestore-only projects keep the interface check.
  Existing projects: `moarch update connectivity`.
- **The README is a front page, and every topic has a guide.** The generated
  `README.md` keeps what the project is, getting started, the tech stack and
  the folder tree, and links a guide per topic in `docs/`, each written only
  when the project has it: `ARCHITECTURE.md`, `STATE_MANAGEMENT.md`,
  `NETWORKING.md`, `AUTH.md`, `ROUTING.md`, `THEME.md`, `LOCALIZATION.md`,
  `NOTIFICATIONS.md`, `SERVICES.md`, `TESTING.md`, `FLAVORS.md`,
  `BUILD_AND_RELEASE.md` and `CODE_STANDARDS.md`. `OFFLINE_FIRST.md` covers
  feature tables, migrations and the API check. Existing projects:
  `moarch doctor --fix` writes the guides, then `moarch update readme` moves
  the topics out of the README.
- **freezed 4 in new projects.** Flutter 3.47 (Dart 3.13), what `.fvmrc`'s
  `stable` resolves to since August 2026, unblocks it: new projects get
  freezed `^4.0.1`, build_runner `^2.15.2`, json_serializable `^6.15.2` and
  drift `^2.35.3`. The model shape is unchanged. Existing projects keep their
  pubspec.
- The agent guide and skills describe feature tables and `make-migrations`.

## 10.1.1

- **An empty screen can be pulled to refresh.** `AppStatusView` (bloc) and
  `AppAsyncView` (Riverpod) take an `onRefresh`, which they hand to
  `EmptyView`: with it set, the empty state sits in an always-scrollable view
  under a `RefreshIndicator.adaptive`, so a pull works even though nothing
  fills the screen. Without it nothing changes. Existing projects get it with
  `moarch update empty-view status-view` (bloc) or
  `moarch update empty-view async-view` (Riverpod).

## 10.1.0

- **The Claude Code mod is gone.** `init` no longer writes
  `.claude/skills/moarch-mod/` or the `.claude/skills/*/.claude-plugin/types/`
  line in `.gitignore`, the `claude-mod-*` slugs are no longer in the catalog,
  and `doctor` no longer offers the mod. Its guard on `*.g.dart` and
  `*.freezed.dart` repeated the deny in `.claude/settings.json`, which stays.
  The anchor rules stay in `AGENTS.md`. The rest (the `/moarch` pane, the
  `build_runner pending` status, the haiku runner) was extra, and all of it
  depended on an early-access Claude Code API that can change without notice.
  A project that already has the mod keeps it: `update` leaves it alone, and
  the folder can be deleted by hand.

## 10.0.0

**Breaking: there is no domain layer.** A feature is `data/` and
`presentation/`:

```text
lib/features/<feature>/
  data/
    datasources/   <x>_remote_datasource.dart, <x>_local_datasource.dart
    models/        <x>_model.dart
    repositories/  <x>_repository.dart
  presentation/
```

- **Models are in `data/models/`**, back where they were before 8.0.0. They
  are still freezed + json_serializable, and still the only data type a
  feature has.
- **The repository is one concrete class**,
  `data/repositories/<x>_repository.dart`. The `domain/` interface and the
  `<x>_repository_impl.dart` behind it are gone. The doc comments that were
  on the interface are now on the methods. The state holder and get_it name
  `XRepository` as before (`registerLazySingleton<XRepository>(() =>
  XRepository(...))`), so a test still mocks it with
  `class MockXRepository extends Mock implements XRepository`.
- `init` writes the auth feature this way, on both backends and both stacks,
  and so do `create feature`, `create model` and `create bloc`. The
  `create feature` checklist item is now just **Repository**.
- The generated `AGENTS.md`, skills, README and `docs/OFFLINE_FIRST.md`
  describe the two-layer layout. `moarch-review` flags a `domain/` folder or a
  repository interface.
- `create tests` imports the repository from `data/repositories/`.

Existing projects keep working. Your own features stay as they are, and the
commands that read them (`create empty-factories`, `create tests`, `create
feature` on an existing feature, `doctor`) still find models and repositories
under `domain/`. To move the auth feature over:

```bash
moarch update auth di-external di-data di-presentation   # `injector` instead, on a pre-9.0.0 locator
```

`update` moves the three auth models from `domain/models/` to `data/models/`,
and `auth_repository_impl.dart` to `auth_repository.dart`. It leaves
`lib/features/auth/domain/repositories/auth_repository.dart` behind, so delete
`lib/features/auth/domain/` once the update is done. Then run
`moarch update ai readme` for the new guide. A file you have edited is
listed, not moved: its diff (`--diff`) is what to apply by hand.

## 9.11.1

`PermissionService` tells a screen whether a permission can still be asked.

- **Three states instead of a bool.** `status(permission)` and
  `request(permission)` return a `DevicePermissionStatus`: `granted`
  (including limited photos and provisional notifications), `denied`
  (asking again shows the prompt) or `blocked` (permanently denied or
  restricted, so only the system settings can grant it).
- **It no longer opens the settings on its own.** Before, `request` jumped to
  the settings page for a permanently denied permission and read the status
  back straight away, before the user could return, so it always answered
  `false`. A `blocked` result now goes back to the screen, which can explain
  and call `openSettings()`.
- `restricted` and `provisional` are mapped the same way everywhere. Before,
  `request` returned `false` for both.
- `MediaService` checks `status.isGranted`, and its doc says how to tell a
  refusal from a cancel.

Existing projects: `moarch update permission-service media-service`, both
together. `request` now takes the permission positionally and returns a
`DevicePermissionStatus`, so your own calls to it change from
`await request(permission: p)` to `(await request(p)).isGranted`.

## 9.11.0

The bottom bar catches up with the floating bars modern apps use.

- **`AppBottomNavStyle.tonal`.** Every icon has its label under it. The
  selected one sits on a soft stadium a step off the card's color, and the
  accent tints its icon and label. Pair it with `floating: true` and a
  `borderColor` for the floating card with a hairline border.
- **Labels fold away on scroll.** `AppAdaptiveNav(collapseBottomNavLabelsOnScroll:
  true)` hides the labels and lowers the bar to its icons while the body
  scrolls down. They come back when it scrolls up, reaches the top, or
  changes tab. Only vertical scrolling counts, so a sideways carousel does
  not trigger it. A bar placed by hand gets the same through
  `AppBottomNav.labelsCollapsed`.
- **A floating bar fades the content under it.** Content scrolling under the
  card's margin and the system's gesture area fades into the surface
  instead of showing through. Taps in the margin still reach the content.
- **A hugging bar no longer overflows.** With `AppBottomNavWidth.hug` and
  enough long labels, labels now ellipsize. Before, they ran off the
  screen.
- The design-system preview shows the tonal floating bar, open and
  collapsed.

Existing projects: `moarch update bottom-nav` (and `design-system` for the
preview).

## 9.10.1

Fixes from rendering the UI kit in light, dark, 2× text and right-to-left.

- **Disabled states look disabled.**
  - A disabled `AppInput`, date, time, date range, multi-select, country or
    file field now greys its value too, not only its border.
  - The theme greys a disabled checkbox and switch. Before, they looked
    live.
  - A disabled ghost or outlined `AppIconButton`, and a disabled plain or
    underlined `AppTextButton`, no longer sit on a grey box. Fading
    `Colors.transparent` by setting its alpha painted it black.
  - A disabled `AppFab` drops its shadow, which showed through it. A
    loading one keeps its color, as `AppButton` does.
  - A field with `enabled: false` no longer needs a callback. The
    dropdown, multi-select, country picker and file picker asserted
    without one.
- **Labels that were unreadable.**
  - A selected `AppChoiceChip`, and the selected item in `AppDrawer`. Both
    fell back to `onSecondary`, the surface color, on a tint of `primary`.
    They now use `onSurface`.
  - White text on a light color: the avatar's initial, the timeline's node
    icon, the step indicator's number and a custom-colored icon or text
    button now pick black or white by contrast. Flutter's brightness
    estimate put white on oranges and teals.
- **Surfaces that disappeared into the scaffold.**
  - Inputs, OTP cells and `AppSegmented` are now filled with
    `surfaceContainerHighest`, not `surfaceContainerLowest`. Lowest is often
    the surface color itself, which left a field at rest with no visible
    edge.
  - Light cards use `surfaceContainerLow`, as dark cards already did.
  - `AppSkeletonList` draws neutral bones. Its placeholder avatars were
    painted in `primary`.
- **Layout.**
  - A floating label stays inside a filled field. It used to sit on the
    box's top edge, half outside it. Focus still draws the full outline.
  - `EmptyView` and `ErrorView` scroll instead of overflowing when large
    text meets a short screen, and center a wrapped title.
  - `AppExpansionTile` starts its expanded content under the title instead
    of centering it.
  - `AppCalendar`'s event dots sit under the day instead of on the edge of
    the selected day's circle, where its fill swallowed them.
  - `AppStepIndicator`'s numbered steps share the row equally, so a caption
    has the whole share to wrap in. A one-word caption too wide for it is
    scaled down instead of broken mid-word, and the numbers fit their
    circles at large text sizes.
  - `AppAudioPlayer`'s progress bar, times and transport stay left to right
    in right-to-left locales, as Material specifies for media. A remaining
    time read `0:00-`. The skip numbers fit inside their arrows, and forward
    is now the backward arrow mirrored.
- **Smaller changes.**
  - `AppDateInput` and `AppTimeInput` show a calendar and a clock icon, like
    `AppDateRangeInput` does. A `suffixIcon` still replaces them.
  - `AppConfirmDialog`'s Cancel is neutral for every variant. On a danger
    dialog it was as red as Delete.

Existing projects: `moarch update theme input-style input date-input
time-input date-range-input dropdown multi-select file-input country-picker
icon-button text-button fab card avatar timeline step-indicator
skeleton-list empty-view error-view expansion-tile confirm-dialog drawer
calendar audio-player`.

## 9.10.0

Agents in a generated project can now run the app themselves, and a new skill
covers Flutter's widget previewer.

- **The Dart MCP server.** `.mcp.json` (new) and `.gemini/settings.json` start
  it through FVM (`fvm dart mcp-server`), so Claude Code and Gemini CLI can
  launch the app, hot reload it, and read its runtime errors, log and widget
  tree.
  - `AGENTS.md` gets a "Running the app" section: hot reload and read the
    errors after a UI change, and hot restart when an initial state or a
    registration changed. Running the app adds to analyze and test; it
    never replaces them.
  - `moarch-fix-bug` reproduces device-only bugs itself when the server is
    connected, instead of always handing the user the steps.
  - `moarch-build-screen` gets a "See it run" section.
  - On Windows, if `fvm` is the `.bat` that `dart pub global activate fvm`
    installs, the server may not start. Wrap the command in your local
    config: `"command": "cmd", "args": ["/c", "fvm", "dart", "mcp-server"]`.
- **`moarch-preview-widget`, a new skill.** It writes `@Preview` functions in
  the app's theme (light and dark when the app has both) through an
  `AppPreview` annotation the project owns. It also says what the web-based
  previewer cannot render: `dart:io` (the kit's date and time inputs, action
  sheet and file picker field), get_it, and the state holder above a view.
- **`moarch-build-screen` on layout.** A table of the four layout errors, each
  with its cause and fix, and a note that `RenderBox was not laid out` is
  only a knock-on error. A new rule: lay out by the space a widget gets, not
  by device or orientation, and cap list and form widths on wide windows.

Existing projects with the agent guide: `moarch doctor --fix` writes
`.mcp.json` and offers the new skill. Then run `moarch update
gemini-settings agents skill-build-screen skill-fix-bug` to bring in the rest.
If a project already has its own `.mcp.json`, `doctor` prints the entry to add
by hand and leaves the file alone.

## 9.9.0

The generated design system now follows the 60-30-10 color rule and passes
WCAG AA contrast in the colors it ships.

- **`primary` is now the only accent.**
  - `AppButtonVariant.secondary` is a tonal neutral fill.
  - `.tertiary` is a neutral outline, whatever `type` is passed.
  - On `AppIconButton`, `AppTextButton` and the inputs, `secondary` and
    `tertiary` now paint `onSurface` and `onSurfaceVariant`.
  - The theme no longer colors input icons, unchecked checkboxes, the
    time picker's idle fields or `EmptyView`'s illustration with the accent.
  - A focused input now gets a 1.5px `primary` border, replacing the 0.5px
    neutral one.
  - `secondary` and `tertiary` stay in the palette for charts and
    illustrations.
- **New color roles in `AppConstants`.**
  - `onPrimary`, `onSecondary` and `onTertiary` set what reads on each
    accent. They default to `surface`, the old behavior, so set them when
    your accent is a light color.
  - `onSurfaceMuted` is the secondary text tone: hints, captions, subtitles
    and unselected tabs. Before, `onSurfaceVariant` was never set, so
    secondary text came out the same color as body text.
  - Each role has a `*Dark` counterpart.
  - The palette's comment now lays out the 60-30-10 split and the contrast
    pairs to check when you fill it in.
- **Contrast fixes.**
  - The light `success`, `warning` and `info` colors are deeper, so they pass
    4.5:1 as text on white and on `AppTag`'s and `AppBanner`'s tint.
  - The theme's `outline` is drawn at 3:1.
  - `AppAvatar` and `AppTimeline` now pick black or white text for the color
    behind it.
  - The light FAB no longer uses a hard-coded white icon.
  - `AppLoadingActionOverlay` shows its spinner and message on a card over
    the theme's scrim.
- **One type scale.**
  - `AppButton`, `AppTextButton`, `AppHeading` and `AppAppBar` take their
    sizes from `TextTheme` roles.
  - The iOS-only sizes `fontSize15`, `fontSize17`, `fontSize20` and
    `fontSize34` are gone from new projects' `AppConstants`. Nothing
    generated reads them any more.
- **Text scaling follows the system up to 2×**, up from 1.3×. `AppButton`
  now has a minimum height instead of a fixed one, so it grows with its
  label.
- **Layout.**
  - Stock `FilledButton`, `ElevatedButton`, `OutlinedButton` and `TextButton`
    now have `AppButton`'s shape.
  - The app bar sits on `surface` in both themes. Dark dialogs and light
    dialogs now sit on the same tier as cards.
  - Dividers are visible again. `AppDrawer`'s divider drew nothing before.
- **Icons default to 24, up from 16.** This is Material's default size, and
  it reaches every `Icon` that doesn't set its own size: list-row icons,
  badges and the calendar's chevrons. Controls with their own size (inputs,
  buttons, the FAB) are unchanged. `AppDragSection`'s handle is now neutral
  unless the list sets a variant.
- **Touch targets.** A standalone `AppCheckbox` and `AppBanner`'s action keep
  a 48dp tap target. `AppCheckbox(dense: true)` opts out for a box inside a
  row that is itself the target.
- **Hard-coded values** for spacing, durations and colors in the dialogs,
  toast, screen lock and state views now use `AppConstants` tokens and theme
  colors.
- **`AppDialogs.showAppDialog`'s `barrierColor`** is now nullable and
  defaults to the theme's scrim.
- **The design-system preview** groups its color chips by 60-30-10. In a
  project with one theme, it no longer trips two `prefer_const` lints.
- **The agent guide** (`AGENTS.md` and the build-screen skill) says to take
  type sizes from `textTheme` and to keep `primary` for one action per
  screen.

**Existing projects:**

- `moarch update widgets` refreshes the kit.
- `moarch update theme main` refreshes the theme and the text-scale cap.
- If your `app_constants.dart` was edited, the refreshed theme falls back to
  the colors it used before (`surface` on the accent, `onSurface` for muted
  text). Add the four roles by hand to get the new ones. The comment at the
  top of a fresh `app_constants.dart` shows where they go.

## 9.8.1

- **`AppDropdownInput` and `AppMultiSelectInput` no longer crash when given
  only `onSelected`.** A field the user can pick in needs `onChanged` or
  `onSelected` now. Before, a field with `onSelected` and no `onChanged` failed
  an assert in debug builds. Existing projects get the fix from
  `moarch update dropdown` and `moarch update multi-select`.

## 9.8.0

- **The AI agent guide now includes a Claude Code mod**, in
  `.claude/skills/moarch-mod/`. A mod is a plugin of function hooks, and
  Claude Code loads this one from the skills folder once you trust the
  workspace. Other agents keep reading `AGENTS.md` and the skills.
  - It refuses edits to `*.g.dart` and `*.freezed.dart` and names the source
    to edit instead. It also refuses an edit that removes a `// moarch:routes`,
    `// moarch:registrations` or `// moarch:endpoints` anchor.
  - After a change to a file with a generated `part`, the status line shows
    `build_runner pending` until build_runner runs.
  - `/moarch` opens a pane with the stack, the features, the files that
    differ from `.moarch.yaml` (the ones `moarch update` skips) and the
    session cost.
  - It adds a `moarch-mod:runner` subagent on haiku that runs analyze, test,
    build_runner and moarch commands and reports only what failed.
  - `claude plugin test .claude/skills/moarch-mod` runs its tests. Existing
    projects with the skills get it from `moarch doctor --fix`, and
    `moarch update ai` refreshes it. `init` also adds
    `.claude/skills/*/.claude-plugin/types/` to `.gitignore`: Claude Code
    writes the API types there each time it loads a mod.

## 9.7.3

- **`docs/GENERATE_JKS_FILE.md` fixes the command for the certificate
  fingerprints.** The `keytool` call in "Get the certificate SHA
  fingerprints" now passes the keystore before `-list -v`. Run `moarch
  update jks-doc` to refresh it.

## 9.7.2

- **Breaking — `AppOtpInput` no longer depends on `mo_2fa_code`.** The code
  field is now part of the generated `app_otp_input.dart`. Its cells take
  their decoration from `AppInputStyle.decoration`, the same as every other
  input, so a field with no variant follows the theme instead of the
  package's primary color. Pass `charset:` (`AppOtpCharset.numeric` by
  default, also `alphanumeric` and `any`) to accept more than digits. The
  controller is now `AppOtpController`: replace `Mo2FACodeController` in
  any screen that uses one. Once nothing else imports `mo_2fa_code`, you can
  remove it from `pubspec.yaml`.

## 9.7.1

- **`moarch create tests` finds the state holders of a feature with a folder
  per screen.** Notifiers, blocs and cubits under `presentation/list/`,
  `presentation/create/` and similar folders were skipped. Now the whole
  feature is scanned (except `data/` and `domain/`). A file counts if it sits
  in a `notifiers/`, `blocs/`, `cubit/` or `logic/` folder at any depth, or
  if its name ends in `_notifier`, `_bloc`, `_cubit` or `_event`. States are
  found in any `states/` folder or by a `_state` suffix, and their imports
  now resolve wherever they sit under `presentation/`.

## 9.7.0

- **Breaking — `Paginated<T>` handles page, offset and cursor APIs.** The
  `page` / `limit` / `pageCount` / `nextPage` fields are replaced by `next`,
  the key of the next page (null on the last one), and `total` is now
  nullable. `Paginated.fromJson` is replaced by `fromPageJson`,
  `fromOffsetJson` and `fromCursorJson`. Without a `total`, a short page ends
  the list. `append` is removed (it is now `PagedList.append`). No generated
  code used the old fields. If your code does, `moarch update paginated` will
  not overwrite a file you edited, so move it over yourself.
- **mo_infinite_scroll is now part of the UI kit.** `moarch create widget
  paged-list` adds `lib/shared/widgets/lists/app_paged_list.dart`, which holds
  `AppPagedList`, `AppPagedGrid` and `AppPagedSliver` (plus
  `AppPagedSliver.grid`). They load the next page a few items before the end,
  show a loading row or a retry row at the end of the list, support
  pull-to-refresh on vertical lists, and accept separators. Unlike the
  package, they hold no state. You pass in the items and the loading and
  error fields, plus an `onLoadMore` callback. The design-system preview
  includes a demo feed of paged rows.
- **`lib/core/utils/paged_list.dart`** is written alongside `paginated.dart`
  in Dio projects. It contains `PagedList<T>`, the value a state holds for a
  list that loads in pages, and a "load more" mixin for each stack:
  `PagedNotifierMixin` on `AsyncNotifier` and `PagedBlocMixin` on `Bloc`.
  Both load one page at a time, turn a failed page into a retry row (the
  items already loaded stay), and drop a page that finishes loading after
  the list was refreshed. The bloc mixin does not need `bloc_concurrency`.
  Refresh it with `moarch update paging`. Projects scaffolded earlier get it
  from `moarch doctor --fix`.
- **The agent guide covers paging.** In Dio projects, `AGENTS.md` and the
  `moarch-build-screen` skill now say that a paged list keeps a `PagedList`
  in its state, loads further pages through the stack's mixin, passes the
  `next` key back without reading it, and is drawn with the paged widgets.
  Refresh them with `moarch update ai`.

## 9.6.0

- **Offline-first cache, a new `init` option.** Tick *Offline-first cache
  (drift)* under *Backend / networking* and the project gets
  `lib/core/database/app_database.dart` (a drift database with one table of
  records as JSON, keyed by feature) and `lib/core/database/local_cache.dart`
  (`readAll`, `watchAll`, `replaceAll`, `clear`, `clearAll`). `AppDatabase` is
  registered in `external_module.dart`, `LocalCache` in `core_module.dart`, and
  `drift`, `drift_flutter` and `drift_dev` are added to the pubspec. It needs
  Dio, and it replaces the offline screen when both are ticked.
- **`moarch create feature` caches into it.** In a project with the cache, the
  local datasource is ticked by default and written against `LocalCache`. The
  repository's `fetchAll()` saves the API's list to the cache and answers from
  it on a `NetworkException`, and the new `watchAll()` follows the cache. On
  Riverpod the notifier loads through `fetchAll()`, follows `watchAll()` and
  gets a `refresh()`. A bloc keeps loading through `fetchAll()`. Firestore
  features are never cached, since Firestore keeps its own offline copy.
- **Offline sync, a second new `init` option.** Tick *Offline sync (outbox +
  background)* with the cache and writes stop needing a connection:
  - `create feature` gives a cached feature `create` / `update` / `delete`.
    Each changes the cache at once (a created record gets a temporary
    negative id) and queues the `SyncRequest` the remote datasource describes
    (method, path, body) in a new `PendingWrites` table.
  - `lib/core/sync/sync_service.dart` sends the queue in order: at start-up,
    after each write, on reconnect and on resume. A 2xx leaves the queue;
    offline or a 401 stops and keeps it; any other 4xx is dropped and
    reported on `SyncService.rejected`; a 5xx is retried after 10s, 20s, 40s
    and 80s, then dropped. Every collection a sync touched is refetched, so
    the server's answer wins. The pending count is `pendingSyncCountProvider`
    on Riverpod and `PendingSyncCubit` on bloc.
  - `lib/core/sync/background_sync.dart` sends it every ~15 minutes while the
    app is closed, through `workmanager` (added to the pubspec). `init`
    declares `UIBackgroundModes` (`fetch`) and
    `BGTaskSchedulerPermittedIdentifiers` in `Info.plist`, merged into an
    existing array rather than beside it. `doctor` checks them;
    `AppDelegate.swift` needs no change. `docs/SYNC_SETUP.md` has the rules and
    how to trigger a background run on Android and iOS.
  - `LocalCache.clearAll()`, which sign-in and sign-out already call, empties
    the queue too. `LocalCache` gains `put` and `remove` for single records.
- **`docs/OFFLINE_FIRST.md`** is generated with the cache: a step-by-step
  explanation of the tables, the read path, and (with sync) the write path,
  the queue's rules, the background task and a full timeline, for the
  project's stack. `AGENTS.md` points agents at it. Refresh with `moarch
  update offline-doc`.
- **A schema upgrade rebuilds only the cache table**, never a table holding
  data the API does not have. `moarch update app-database` brings it to cache
  projects.
- **The auth feature empties the cache.** With the cache, `AuthRepositoryImpl`
  takes `LocalCache` and clears it on logout and account deletion. The REST
  variant also clears it at every sign-in, which covers a session that expired
  while the app was away. `data_module.dart` passes it in.
- **A module with one registration is a plain call, not a cascade.**
  `getIt..registerX(...)` with a single section tripped
  `avoid_single_cascade_in_expression_statements`, so `flutter analyze`
  failed out of the box on, for example, a bloc project with auth and no
  localization (`presentation_module.dart`) or a core module holding only
  `PermissionService`. `moarch update di-presentation di-core` fixes existing
  projects.
- The generated README, `AGENTS.md` (a new *Offline-first* section) and the
  `moarch-add-feature` / `moarch-add-endpoint` skills describe the cache when
  the project has it.
- Existing projects: nothing changes unless they have
  `lib/core/database/local_cache.dart`. Both options are init-only; `moarch
  update app-database local-cache` refreshes the cache files, and `moarch
  update sync-queue sync-service background-sync sync-setup` the sync ones.

## 9.5.0

- **`moarch create feature` writes a loading skeleton.** A feature with a
  state holder and a view now gets `presentation/widgets/<name>_skeleton.dart`:
  a `ListView.separated` over a list of fake models, with a note on the
  `BoneMock` values (`BoneMock.name`, `BoneMock.words(3)`, `BoneMock.date`…)
  that size its bones. The view passes it to `skeleton:` on both stacks.
- **Feature states no longer carry `placeholder`.** The skeleton file holds the
  fake data now, so a new state field only has to reach the constructor,
  `copyWith` and (bloc) `props`. Features created before this keep their
  `placeholder` and still compile; nothing rewrites them.
- **Leaner comments in generated files.** Doc and inline comments across the
  features, state plumbing (`AppStatusView`, `AppAsyncView`, `runAction`), DI
  modules, network, services, gates and the UI kit were cut down to what a
  reader needs; TODOs, `moarch:` anchors and examples stay.
- **`fvm` in front of `build_runner`** in `app_env.dart`'s comment, the env
  docs page and `moarch doctor`'s hint for a missing `app_env.g.dart`.
- `AppException.fromError` is generated without its stray indentation, and the
  Riverpod feature state without a double blank line.
- The generated README, `AGENTS.md` and skills describe the skeleton file
  instead of `placeholder`.
- Existing projects: `moarch update all` refreshes the generated files with
  the shorter comments (edited files are left alone without `--force`), and
  `moarch update ai` refreshes the agent guide.

## 9.4.3

- **A hugging Material `AppBottomNav` is roomier.** Each destination now gets
  the widest label plus 32px rather than plus 16px, so an icon-only tab is
  96px wide instead of 80px and the longest labels sit 32px apart. 80px is the
  share a tab gets in a crowded five-tab bar, which is not what a card sized
  to two or three destinations should look like. The bar is still capped by
  the screen and by `floatingMaxWidth`.
- Existing projects: `moarch update bottom-nav`.

## 9.4.2

- **A hugging `AppBottomNav` gives each labelled tab room of its own.** With
  `floatingWidth: AppBottomNavWidth.hug`, the `classic` style — and `dot` with
  `labels: AppBottomNavLabels.below` — set its tabs 4px apart, so two long
  labels nearly read as one word. Each of those tabs now carries 8px on
  either side of its content, which puts 20px between neighbouring labels.
  The pill, which pads its label inside the fill, icon-only tabs and
  Material's own bar are unchanged, as is every bar that fills the width.
- Existing projects: `moarch update bottom-nav`.

## 9.4.1

- **A hugging Material `AppBottomNav` is no longer an empty card.** With the
  default `style` and `floatingWidth: AppBottomNavWidth.hug`, the bar was
  measured with an `IntrinsicWidth` — and `NavigationBar` answers that with
  zero, so the card shrank to its padding with no destinations in it. The
  widget now works the width out itself: every destination gets the share the
  widest label needs, never less than the indicator, which is all that is
  counted with `labels: AppBottomNavLabels.none`. The styles the widget draws
  itself were not affected. `AppAdaptiveNav(bottomNavWidth: …)` gets the fix
  through the same widget.
- The design-system screen previews a hugging Material bar, which is the look
  that would have shown this.
- Existing projects: `moarch update bottom-nav`, and `moarch update
  design-system` for the preview.

## 9.4.0

- **Two new agent skills**, in `.agents/skills/` with their `.claude/skills/`
  pointers, written for the project's stack and options like the others:
  - `moarch-plan-feature` — an interview before any code. The agent asks
    about a feature's data, screens and their states, actions, route and
    platform needs in rounds, every question with a recommended answer, looks
    up in the code what the code can answer, never reopens what `AGENTS.md`
    settles, and ends with the decisions and the skills that build them. It
    runs only when the user asks to plan or be grilled.
  - `moarch-fix-bug` — reproduce first. A table from symptom to the layer that
    owns it, then the loop that makes it fail on command (a state-holder test
    against a mocked repository, a model test on the real payload, a widget
    test, an integration test against the API, or a tagged log from a
    device), the fix in that layer, and the test kept.
- **Existing projects get them from `moarch doctor --fix`**, which now offers
  any skill a project that has the others was never given; one it generated
  and deleted is left alone. Then `moarch update agents` lists them in
  `AGENTS.md`.
- `AGENTS.md` names `mattpocock/skills` (`grill-me`, `domain-modeling`,
  `handoff`) beside `flutter/skills` as generic skills that can be installed
  next to the project's own, and adds "dropping a repository interface
  because it has one implementation" to what the project's rules overrule.

## 9.3.1

- **Generated `AGENTS.md` asks for named `required` parameters.** A new
  "Dart style" section tells agents to write `delete({required int id})`, not
  `delete(int id)`, in every function and method, keeping positional
  parameters only where an override or typedef fixes the signature. The
  review skill checks it, and the examples that show a method — the
  add-action skills, the README's state walkthroughs and the Firestore
  datasource `create feature` writes (`fetchOne`, `delete`) — follow it.
- **Package versions.** `equatable` moves to `^3.0.0` (the templates never
  used the removed `EquatableMixin`). Raised floors: `firebase_core ^4.15.0`,
  `firebase_messaging ^16.7.0`, `firebase_crashlytics ^5.4.0`,
  `firebase_auth ^6.7.0`, `cloud_firestore ^6.10.0`, `google_sign_in ^7.2.0`,
  `get_it ^9.3.0`, `dio ^5.11.1`, `flutter_secure_storage ^11.2.0`,
  `envied` / `envied_generator ^1.3.10`.

## 9.3.0

- **The REST auth feature asks `GET /auth/me` who is signed in.** Login and
  register save the tokens, then fetch the user into a new freezed
  `UserModel` (`features/auth/domain/models/user_model.dart`, catalog entry
  `auth-me-model`), and the state carries it: `AuthState.user` on Riverpod,
  `AuthAuthenticated.user` on bloc (and `AuthFailure.session`, replacing
  `AuthFailure.userId`). A failed `/auth/me` clears the half-saved session, so
  the login screen shows the error. Session restore fetches it too; offline it
  keeps the session with no user until `reloadUser()` /
  `AuthUserReloadRequested` runs. `TokenStorage` no longer decodes a user id
  out of the access token (it still deletes the old `user_id` key on logout),
  and `AuthRepository.currentUserId()` is gone.
- **Auth payloads are snake_case.** The refresh and logout requests sent
  `refreshToken` and the refresh response was read as `accessToken` /
  `refreshToken`, while the models were already snake_case through
  `build.yaml`. All of them are now `refresh_token` / `access_token`.
- **Every endpoint lives in `ApiConstants`.** `api_constants.dart` gains a
  `// moarch:endpoints` anchor, and `moarch create feature` declares the new
  feature's path above it (`static const orderHistory = '/order_history';`),
  with the datasource calling `ApiConstants.orderHistory`. The FCM device-token
  path (`authDeviceToken`) and the Dio-backed maintenance and update gates'
  config paths (`configMaintenance`, `configAppVersion`) moved there too. A
  refreshed file in a project whose constants lack one writes the path inline
  instead, so it still compiles.
- **Services declare what they need on each platform.** `init` now adds to
  `AndroidManifest.xml`: `CAMERA`, `READ_MEDIA_IMAGES` and
  `READ_EXTERNAL_STORAGE` (up to API 32) for the media service, without which
  permission_handler reports them denied without asking; `POST_NOTIFICATIONS`,
  `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM` and the
  flutter_local_notifications receivers for scheduled notifications;
  `POST_NOTIFICATIONS` for FCM; `<queries>` intents for the URL launcher; and
  `INTERNET` for Dio, which `flutter create` declares only in the debug
  manifest. The table is `utils/platform_requirements.dart`, shared with
  `doctor`.
- **`controller.trimmed`** and `trimmedOrNull` on `TextEditingController`, in
  `core/utils/extensions.dart`, for what a text field submits. `AGENTS.md`
  tells agents to use them.
- `AppSingleScrollView` defaults to `AppConstants.paddingPage` instead of
  `padding12`. They are the same value today; pages now follow the page token.
- **`moarch doctor`** reports a service missing its platform declarations, a
  REST auth feature without `UserModel`, and an `api_constants.dart` without
  the anchor. `--fix` patches the manifest and `Info.plist`, and writes the
  model.
- **Existing REST auth projects:** run `moarch doctor --fix` first (it writes
  `user_model.dart`, which the refreshed auth files import), then
  `moarch update auth secure-storage api-constants` together, then
  `build_runner`. If you edited the auth repository, it still reads
  `_tokens.userId`, which `TokenStorage` no longer has — switch it to
  `me()`.

## 9.2.0

- **`create feature` adds the route.** The new view gets `AppRoutes.<name>`
  (`order_history` → `/order-history`) and a `GoRoute` pointing at it — the
  page on bloc, which provides the bloc — inserted above a new
  `// moarch:routes` anchor in `app_routes.dart` and `app_router.dart`, the
  way the locator is patched above `// moarch:registrations`. Until now every
  new feature's screen was unreachable until someone wrote the route by hand.
  A router without the anchor is left alone and the route is printed instead.
  Existing projects: `moarch update router routes` if you never edited them,
  otherwise add the two `// moarch:routes` lines; `moarch doctor` notes a
  router without them.
- **Dark theme + theme mode switch.** The dark theme option now brings the
  user's light / dark / system choice, saved across launches:
  `core/services/theme_mode_service.dart` (`themeModeProvider` on Riverpod,
  `ThemeModeCubit` on bloc), watched by `main.dart` for `themeMode`, and
  stored through the new `PreferencesService`
  (`core/services/preferences_service.dart`, shared_preferences). The locator
  loads it before `runApp`, so the saved theme is there on the first frame.
  Without the dark theme there is no switch either. `moarch create theme
  --dark` adds both, and adds the switch to a project that already has the
  dark theme; new catalog entries `preferences` and `theme-mode`.
- **Offline screen + reconnect hook**, a new `init` option. `OfflineGate`
  covers the app with an offline screen while there is no connection — the
  app stays mounted underneath, so nothing the user was doing is lost — and
  `ConnectivityService.onReconnect` runs work when the connection comes back,
  with an app-wide hook in `main.dart` for a sync. `ConnectivityService`'s
  stream now starts with the current state and drops repeats, and bloc gets a
  `ConnectivityCubit` beside Riverpod's `hasInternetProvider`. New catalog
  entries `connectivity` and `offline-gate`. Existing projects:
  `moarch update connectivity`.
- **Deep links**, a new `init` option (needs the router): the Android App
  Links intent filter in `MainActivity`, and `docs/DEEP_LINKS.md` with the
  iOS Associated Domains steps and the `assetlinks.json` /
  `apple-app-site-association` files the domain serves, filled in with the
  project's ids. GoRouter does the routing, so there is no package. `moarch
  doctor` notes the placeholder `example.com` until it is replaced.
- Fix: with the auth feature, a link opened on a cold start was lost — the
  redirect sent every location to the splash route while the session was
  restored, and splash went on to home. A signed-out user who opened a link
  landed on home after signing in, too. The redirect now carries the location
  through splash and login as `?from=` and continues there; only in-app paths
  are followed. Existing projects: `moarch update router`.
- `AGENTS.md` names the theme-mode switch, and — with deep links or the
  offline gate — says that a route must load from its URL alone and that
  reconnect work goes through `onReconnect`. The `moarch-add-feature` and
  `moarch-build-screen` skills say `create feature` adds the route. Existing
  projects: `moarch update ai`.
- Fix: `create feature`'s repository no longer fails `flutter analyze` with
  two `unused_field` warnings. The REST datasource's placeholder is now
  `fetchAll()`, the method the repository interface declares, and the
  repository hands it on as the Firestore one already did; the local
  datasource's field carries an `ignore` until the cache has methods.
- Fix: patching `AndroidManifest.xml` (the biometric permission) left a CRLF
  manifest with mixed line endings.
- Fix: `moarch doctor` no longer reports the other stack's widgets as missing.
  The design-system preview lists the whole kit as its dependencies, so a
  Riverpod project was told `AppStatusView` was missing, and a bloc project
  `AppAsyncView` and `ActionListener`. Neither stack imports them. `doctor
  --fix` would have generated them, and the bloc project could not compile
  the Riverpod-only ones.
- `moarch create tests` now tests a Riverpod notifier's `build()` (`build()
  loads without an error`), the same as the bloc generator's initial-state
  test. A notifier fresh from `create feature` has no public methods yet, so
  its test file used to contain no tests and import the notifier without
  using it (`unused_import`).
- `AppDragSection` uses `onReorderItem` instead of `onReorder`, which is
  deprecated from Flutter 3.41. The indices your `onReorder` receives are the
  same as before. Existing projects: `moarch update drag-section`.
- The design-system preview's read-only switch row is `const` (two
  `prefer_const` infos in `flutter analyze`). Existing projects: `moarch
  update design-system`.
- The local datasource from `create feature` now says to register its
  storage in `config/di/external_module.dart`, where the locator has kept
  externals since 9.0.0, not in `injector.dart`.

## 9.1.1

- Every widget a screen is split into now gets its own file. `AGENTS.md`, the
  `moarch-build-screen` skill and the project README tell agents (and people)
  to write each one as a public class in the feature's
  `presentation/widgets/` (`order_header.dart` → `OrderHeader`), or in
  `lib/shared/widgets/` once a second feature needs it, instead of a private
  `_Header` class at the bottom of the view. The layout in `AGENTS.md` and the
  README shows the new folder. Existing projects: `moarch update ai` and
  `moarch update readme`.

## 9.1.0

- The "AI agent guide" option in `init` now writes step-by-step **skills**
  beside `AGENTS.md`, in `.agents/skills/`: `moarch-add-feature`,
  `moarch-add-endpoint`, `moarch-add-action`, `moarch-add-model`,
  `moarch-build-screen`, `moarch-add-env-key`, `moarch-write-tests`,
  `moarch-update-scaffold` and `moarch-review`. Each one is written for the
  project's stack and options: bloc gets events, handlers and scopes, and
  Riverpod gets notifier methods and `listenAction`. They also cover Dio and/or
  Firestore, the router, localization and the CI workflows. They feed
  `create feature` its checklist on stdin and pass `-y` to `update`, so an
  agent never waits on a prompt it cannot answer.
- Claude Code reads skills only from `.claude/skills/`, so each skill also
  gets a pointer there to its `.agents` copy, the same way `CLAUDE.md` imports
  `AGENTS.md`.
- `.claude/settings.json` allows the format / analyze / test / build_runner
  commands without a prompt, and denies reading `.env` and editing
  `*.g.dart`, `*.freezed.dart` and `.moarch.yaml`. `.gemini/settings.json`
  points Gemini CLI at `AGENTS.md`. `.claude/settings.local.json` is added
  to `.gitignore`.
- `AGENTS.md` lists the skills when the project has them, and says that
  where a generic Flutter skill disagrees with the project's rules, the rules
  win.
- All of it is the new `ai` group: `moarch update ai`. `update` never adds
  files, so a project from before 9.1.0 gets them from `moarch doctor --fix`,
  then `moarch update agents` to list them in `AGENTS.md`.
- Fix: `moarch doctor --fix` now applies the fixes that come with a note, not
  only those on a warning or an error. Until now the 9.0.0 offer to generate
  `AGENTS.md` was printed but never applied. A note still does not make
  `doctor` exit 1.

## 9.0.2

- Bloc projects get `lib/core/utils/app_bloc_observer.dart`, and `main.dart`
  installs it with `Bloc.observer = const AppBlocObserver();` before the
  locator is set up. `runAction` hands any error that is not an
  `AppException` to `addError`, and bloc's default observer ignores it, so
  until now the screen showed "Unknown error" and the exception behind it
  was lost. The observer logs it through `appLogger`, which also sends it to
  Crashlytics when the project has it.
- `moarch update bloc-observer` refreshes the file. `update` never adds files,
  so an existing bloc project has to create it by hand (copy it from a fresh
  `init`) before `moarch update main` installs it. Until the file is there,
  `main.dart` refreshes without it.

## 9.0.1

- The generated `build.yaml` sets json_serializable's `field_rename: snake`,
  so every model field reads and writes a snake_case key (`createdAt` is
  `created_at`) with no `@JsonKey(name:)`. A comment above it lists the other
  values (`none`, `kebab`, `pascal`, `screamingSnake`).
- `create model --from-json` annotates only the keys the rename would not
  reach, like a camelCase key.
- `moarch update build-yaml` hands an existing project the same option, and
  that changes the key of every camelCase field in its models: check the
  models first, or keep your `build.yaml` as it is.

## 9.0.0

**Breaking**

- moarch needs **Dart 3.9+** (Flutter 3.35+). The test generator below reads
  source with `analyzer` (10–14 supported), which needs 3.9.
- `init` no longer adds `mogen_unit_tests` / `mogen_integration_tests` to the
  app. It adds `mocktail` (and `bloc_test` on bloc) instead, which is what the
  generated tests import. For an existing project, `moarch doctor --fix` makes
  the same swap.

**`moarch create scope <feature> <name>`** (bloc) — carries a screen's
blocs to the routes, sheets and dialogs it opens. Those are siblings in the
Navigator, so `context.read` from inside them finds nothing.

- Writes `presentation/scopes/<name>_scope.dart`:
  - `of(context)` collects the blocs;
  - `provide(child:)` provides the same instances again;
  - `context.show<Name>Sheet` / `show<Name>Dialog` do both.
- The blocs default to every one the feature declares; `--blocs` picks them
  from any feature.
- `--parent XScope` nests scopes: the outer scope's blocs are provided around
  this one's.
- Prints a `ShellRoute` for nested routes, which survives a deep link where
  `extra` does not.
- On Riverpod it explains why there is nothing to generate.
- The generated `AGENTS.md` tells agents to use it rather than create a second
  instance of a bloc.

**`moarch create tests [feature]`** — the two mogen packages, merged in and
adapted to a moarch project:

- **Unit:** a test per notifier, bloc and cubit under `test/unit/features/`.
  - A notifier's `getIt<X>()` dependencies (behind a getter, or inline) are
    registered as mocks in `getIt`, with `getIt.reset()` in `tearDown`. mogen
    only understood `ref.read`, so it missed every repository a moarch
    notifier uses.
  - A bloc handler that goes through `runAction` has its failure asserted on
    `errorMessage`.
  - A handler guarded by `if (state is! X) return;` gets `X` as its `seed:`.
  - Bool stubs answer `true`, so the success path reaches the rest of the
    handler.
  - Error paths throw `ServerException` instead of a test-only
    `AppException.test()`.
  - Events with const constructors are added as `const`.
  - The state import is written only when the test names the state.
- **Integration:** a test per GET endpoint under `test/integration/features/`.
  - `ApiConstants.x` paths are resolved (mogen only read literals).
  - Tests run on `flutter_test`, not `package:test`.
  - Only a `NetworkException` fails a test, so `safeApiCall`'s mapping is
    respected.
  - `dio_helper.dart` is built from `AppEnv.baseUrl` and `ApiConstants`, and is
    never overwritten.
- **Both:**
  - A `GENERATED BY moarch` marker, and a file without it is left alone
    unless `--force`. Files mogen wrote are still refreshed.
  - `--dry-run`, `--no-unit` / `--no-integration`, `--verbose`.
  - Adds the missing test packages.
  - Warns about exactly the models whose `.empty()` the tests call and that
    lack it.
- The generator runs inside the globally-activated CLI, so `analyzer` no
  longer enters the app's dependency graph. That was the source of the
  `bloc_lint` / `mogen_integration_tests` resolution conflicts.
- Generated tests analyze clean and pass on fresh Riverpod and bloc projects
  (Flutter 3.44).

- **`AGENTS.md` and `CLAUDE.md`.** `init` writes the project's rules for coding
  agents (a new checklist item, on by default): the layout, no entity layer and
  no use-case classes, the stack's state patterns (`runAction`, `AppAsyncView` /
  `ref.listenAction` or `BlocConsumer` / `AppStatusView`), the locator modules
  and their anchors, the UI kit and tokens, and the `fvm` commands that prove a
  change is done. Built from what the project has, like the README. `CLAUDE.md`
  is only `@AGENTS.md`. Both are Docs catalog entries (`moarch update agents
  claude-md`), and `moarch doctor --fix` adds them to a project scaffolded
  before this release.
- **Update gate.** A new `update-gate` widget and `init` checklist item: while
  the installed version is below the backend's minimum, the app is replaced by
  an "update required" screen that opens the store. Per-platform
  `min_version` / `store_url`, a live Firestore document or a Dio endpoint read
  on resume, and it fails open like the maintenance gate. Both stacks. Mounted
  inside `MaintenanceGate` in `main.dart`. Adds `package_info_plus` (and
  `url_launcher`).
- **Status colors follow the theme.** New `config/theme/app_status_colors.dart`:
  success / warning / info as a `ThemeExtension`, registered on `AppTheme.light`
  and `.dark`, read with `context.statusColors`. `AppTag` and `AppBanner`
  previously drew the light colors in dark mode (`successDark` & co. were
  declared but never read), and `AppToast` no longer branches on brightness
  itself. Detected from disk: a project without the file keeps the
  `AppConstants` lookups. Run `moarch doctor --fix`, then
  `moarch update theme tag banner toast`, to adopt it.
- **FCM in the background actually shows data-only pushes.** The generated
  background handler used to only log. A background message runs in its own
  isolate, with no Firebase app, no locator and no initialized notifications
  plugin, so a data-only push arrived and nothing showed. With the local
  notifications service also generated, the handler now sets up exactly what it
  needs in that isolate (idempotently) and shows the message. Foreground
  messages the OS will not display (any message on Android, data-only on iOS)
  are shown too. The data goes along as the payload.
- **Bloc projects get `bloc_concurrency`.** The generated auth blocs register
  their submit events (login, register, Google sign-in, password reset, logout,
  delete) with `droppable()`, so a double tap sends one request, not two.
  Detected from the pubspec: a bloc project without the package keeps plain
  handlers after `update`.
- **`config/di/feature_module.dart`.** The locator gains a layer for the
  long-lived services one feature owns (a socket, a call engine), which belong
  in neither `core_module.dart` nor `data_module.dart`. It also has
  `openScope` / `closeScope`, get_it scopes for what one flow owns (disposed
  when the flow ends). `injector.dart` calls it only when the file exists.
- **App lifecycle service** (checklist option):
  `core/services/app_lifecycle_service.dart` exposes foreground/background as
  streams. `resumed` emits how long the app was away, timed from
  hidden/paused rather than inactive, so a notification-shade glance does not
  count. For revalidating state that went stale while backgrounded. Registered
  in `core_module.dart` with a `dispose`.
- **Motion curves in `AppConstants`:** `curveStandard`, `curveEnter`,
  `curveExit`, used by `AppToast` and `AppCarousel`. If a project's
  `app_constants.dart` predates them, widgets are written with the literal
  curves instead, so a refresh never breaks the build.

## 8.2.0

- **Bloc gets `runAction`.** `core/utils/app_status.dart` now carries a
  `StatusState` contract and an `ActionBlocMixin`, the bloc counterpart to
  Riverpod's `ActionNotifierMixin`: a handler is
  `runAction(emit, (current) async { … })` and returns the next state, with no
  `try` / `on AppException` of its own. Where the screen already is decides
  what a run looks like. With nothing on screen it emits `loading` and a
  failure lands on `failure`. Over loaded data it emits no `loading`, and a
  failure keeps `success` with only `errorMessage` set, so the body stays and a
  toast shows. Errors that are not an `AppException` go to `addError` as well,
  so `BlocObserver` still sees them.
- Generated feature states implement `StatusState` (one `withStatus`
  override), and generated blocs mix in `ActionBlocMixin` and load through
  `runAction`. The auth blocs keep their sealed states and are unchanged.
- **Existing bloc projects:** run `moarch update app-status` before creating a
  feature or bloc — `create feature` and `create bloc` warn when the file
  predates the mixin. Features already generated keep compiling as they are.
  `create bloc` now also writes `app_status.dart` when it is missing.

## 8.1.0

- **`build_apk.yml` skips cleanly when the keystore is not set up.** A new
  `check-android-secrets` job looks for `ANDROID_KEYSTORE_BASE64`,
  `KEYSTORE_STORE_PASSWORD`, `KEYSTORE_KEY_PASSWORD` and `KEYSTORE_KEY_ALIAS`,
  and the build runs only when all four exist — the same as `build_ipa.yml`, so
  a fresh clone or a fork stays green. `moarch update workflow-android` picks
  it up.
- **The Fastlane deploy workflow is gone.** `init` no longer writes
  `.github/workflows/deploy_stores.yml`, and `workflow-deploy` is no longer a
  scaffold slug. It ran lanes moarch never generated, so on a new project it
  could only fail. A project that already has the file keeps it — `update`
  leaves it alone, and it can be deleted by hand.

## 8.0.0

**Breaking: the scaffold is model-only.** A feature no longer has an entity. Its
one data type is the freezed model in `domain/models/<x>_model.dart`, which the
repository interface returns, the state holds and the screens draw. Every field
is declared once, and there is no `fromEntity()` / `toEntity()` mapping to keep
in step with it.

The model lives in `domain/` — the place the entity was — so the dependencies
keep pointing inward and `domain/` imports nothing from `data/`. The trade is
deliberate: `domain/` now imports the `freezed` / `json_serializable`
annotations, and a change to a payload's shape reaches the screens that read
it, where an entity layer would have absorbed it.

- **`create feature` writes no `domain/entities/`.** The model gains the
  `.empty()` factory the entity used to carry, and the Riverpod state's
  skeleton placeholder is built from `<X>Model`. The repository implementation
  passes the datasource's models straight through — on Firestore,
  `fetchAll()` and `watchAll()` are one line each.
- **The auth feature is model-only too.** `AuthTokensEntity` is gone (nothing
  read it), and `AuthUserEntity` with it: the Firebase auth repository, state
  and event now speak `AuthUserModel`. `auth-entity` and `auth-user-entity` are
  no longer scaffold slugs.
- **`create model` writes the model alone**, with its `.empty()` factory.
  `--from-entity` is removed, and `--empty` now patches
  `domain/models/<x>_model.dart`. `--from-json` and `--doc` work as before, and
  the inferred model carries `.empty()` and the private constructor the
  template has.
- **`create empty-factories` walks `domain/models/*_model.dart`** instead of
  `domain/entities/`.
- **`moarch update auth-model auth-user-model` relocates the auth models** from
  `data/models/` to `domain/models/`, the way `update` already relocates a
  moved widget: one copy, at the new path. `doctor` and the update catalog
  still recognise the Firebase auth variant in a project that has the model at
  either path.
- The generated README, the Timestamp converter's notes and the UI-kit
  examples no longer teach entities.

Migrating an existing project: move each `data/models/<x>_model.dart` to
`domain/models/`, delete `domain/entities/`, point each repository and state at
the model, and drop `toEntity()` / `fromEntity()` from the models. `moarch
update` does the move for the two auth models only — every other model and
repository has your fields in it, so it is yours to migrate.

- **`AppBottomNav` now lives in the navigation templates.** The template moved
  from `SharedTemplates` to `NavigationTemplates`, beside `AppNavRail`,
  `AppDrawer` and `AppAdaptiveNav` that read its `AppNavDestination`. The
  generated file, its slug and its path are unchanged, so nothing regenerates
  differently.

## 7.9.0

- **A nav destination can carry a badge.** `AppNavDestination` takes
  `badgeCount` (an unseen-messages number, a cart count) and `showBadgeDot` (a
  plain "something is new" dot, read only when there is no count). Null or 0
  shows nothing, and past 99 it reads "99+". `AppBottomNav`, `AppNavRail` and
  `AppDrawer` all draw it through `AppNavDestination.badged`, on the selected
  icon as well as the idle one, so it looks the same on a phone and a tablet:

    ```dart
    AppNavDestination(
      icon: Icons.chat_bubble_outline,
      selectedIcon: Icons.chat_bubble,
      label: 'Chats',
      badgeCount: unseenMessagesNumber,
    )
    ```

  The count is state, so a destination list that uses it is built where that
  state is read rather than held `const`. In the pill style that opens sideways
  the badge is no longer clipped by the pill's `AnimatedSize`, and the custom
  styles now announce the count to a screen reader. `bottom-nav` now depends on
  `badge`, so `moarch create widget bottom-nav` brings `app_badge.dart` along.
  `moarch update bottom-nav nav-rail drawer` picks it up.

## 7.8.0

- **A floating `AppBottomNav` clears the system bar instead of sitting on it.**
  The card was placed at exactly `MediaQuery.paddingOf(context).bottom`, but
  that inset is the room the system took, not a margin — so on Android's
  three-button navigation the card came to rest flush against the buttons, and
  read as a second bar stacked on the first rather than as something floating.
  The margin is now spent on top of the inset: `AppConstants.space8` above
  whatever the system reserved, and the full `space16` where it reserved
  nothing. `moarch update bottom-nav` picks it up.

## 7.7.0

- **A bloc view's builder is one `AppStatusView` call, not a `switch`.** New in
  the kit for bloc projects: `shared/widgets/app_status_view.dart`, the
  counterpart to Riverpod's `AppAsyncView`. It owns the three shells every
  screen repeats — the skeleton, the failure screen and the empty state — so a
  generated view names only its body:

    ```dart
    builder: (context, state) => AppStatusView(
      status: state.status,
      message: state.errorMessage,
      onRetry: () => context.read<OrdersBloc>().add(const OrdersStarted()),
      skeleton: (context) => _body(context, OrdersState.placeholder),
      builder: (context) => _body(context, state),
    ),
    ```

    It takes no type parameter: the caller has the state in hand and closes
    over it, so both builders are plain `WidgetBuilder`s. `isEmpty` is a plain
    bool (`state.items.isEmpty`) for the same reason.

- **A bloc feature is one state class with a shared `AppStatus`, not four
  sealed states.** `moarch create feature` / `create bloc` now generate a
  single `OrdersState` carrying an `AppStatus` from the new
  `core/utils/app_status.dart`:

    ```dart
    class OrdersState extends Equatable {
      const OrdersState({this.status = AppStatus.initial, ...});
      static const placeholder = OrdersState(status: AppStatus.success);
      final AppStatus status;
    }
    ```

    With a state class per phase, a screen that keeps its list up while a save
    runs had to re-declare that list on every phase that could show it, and the
    view grew a body per shape — `_body` took `OrdersSuccess` and nothing else
    could reach it. Now every status hands `_body` the same class. The status is
    shared rather than declared per feature precisely so one widget can switch
    over it; a phase belonging to one screen alone is a field on that screen's
    state, not a value on the enum.

    A **refresh** should leave the status on `success` and emit the new data
    when it lands — moving it to `loading` trades the body for a skeleton and
    the screen flickers. The old data is still on the state to draw, which is
    the point of the shape.

- **`errorMessage` and `successMessage` on the bloc state, both one-shot.**
  `copyWith` drops them unless they are passed again, so the state that sets
  one is the only state that carries it — the listener fires a toast once
  instead of on every rebuild, and an action that fails without blanking the
  screen is `copyWith(errorMessage: e.message)` with the status left on
  `success`. This is the shape Riverpod's `ActionState` already had, so the two
  stacks now read the same.

    The `_seq` counter that made two identical `OrdersFailure`s unequal is gone
    with the sealed states: a retry passes through `loading`, so the second
    failure is never dropped as equal to the current one.

- **`OrdersState.placeholder`** is the fake state the loading skeleton is
  traced from, matching the Riverpod side. A new field now has four places to
  reach — the constructor, `copyWith`, `props` and `placeholder` — and the
  generated TODO names all four.

- **`moarch update app-status` and `create widget status-view`** are the new
  catalog entries behind the two files, so both refresh like everything else.
  `hasActionBase` is now true on both stacks: Riverpod's shared base is
  `core/utils/action_notifier.dart`, bloc's is `core/utils/app_status.dart`.

- Auth is unchanged: `AuthState` stays a sealed family, because signed in
  versus signed out is a real either/or the router guard switches on and the
  two carry different things.

- **Fixed: a bloc project's design-system preview did not compile.** The
  generated `shared/views/design_system_view.dart` previewed `AppAsyncView` on
  both stacks, but the widget is Riverpod's — so a bloc project got a screen
  importing `shared/widgets/app_async_view.dart` and `core/utils/action_bloc.dart`,
  neither of which moarch ever writes. The section is now Riverpod-only, along
  with the three imports that existed solely for it (`app_async_view.dart`,
  `app_exception.dart`, and `skeletonizer` for its `BoneMock` skeleton).
  Riverpod projects are unaffected.

## 7.6.0

- **`AppCalendar` dots can say what they are, not just how many.** Alongside
  `events`, the widget takes an optional
  `eventColors: Map<DateTime, List<Color>>` — one dot per color, so a month can
  show a status, a category or which calendar an entry came from rather than
  only how busy the day was.

    ```dart
    AppCalendar(
      selected: _day,
      eventColors: {
        for (final a in appointments) a.startsAt: [a.status.color],
      },
      onSelected: (day) => setState(() => _day = day),
    )
    ```

    A day named there takes both its dots and how many of them from the list,
    so there is no count to keep in sync; `events` still speaks for every day
    that is not named. The keys are re-keyed to the day exactly the way
    `events` is, so entries at 09:00 and 14:00 are two dots on one day. An
    empty list is a non-entry rather than a suppression — `{day: []}` leaves
    the day to `events`, the same way a count of zero there says nothing, and
    neither map can blank a day the other filled.

    Uncolored dots are untouched. A null color falls through to
    `CalendarStyle.markerDecoration`, so a calendar that never mentions colors
    draws what it always drew. `moarch update calendar` refreshes an unedited
    copy; both parameters default to empty, so no existing call site changes.

- **A day with more events than fit now says so.** The grid used to stop at
  three dots, which made a four-event day look identical to a three-event one.
  The last marker is now a `+N` standing for everything the dots did not show,
  so the two add up to the day's real count.

    Three is a cap on *markers*, not dots: a day with more draws two dots and
    the counter. Three dots plus a counter is ≈34px of markers, and a day cell
    inside page padding is ≈33px wide on a 320px screen — wide enough to
    overflow the row `table_calendar` lays the markers out in. Spending a dot
    on the count keeps them inside the cell at every width.

- **The dot's shape is stated once.** `_dotDecoration` backs both
  `markerDecoration` and the colored dots, so a fork that wants pills or a glow
  changes one function instead of finding two definitions and splitting its own
  kit.

## 7.5.0

- **The design-system preview moved to `lib/shared/views/`.** `shared/widgets/`
  is the UI kit — pieces that compose into a screen. The preview screen is not
  one of those: it owns a whole route and pulls in every widget in the kit, so
  it consumed the kit rather than belonging to it. It now sits with the screens
  that answer to no feature, drawing the same line the generated shape already
  draws with `features/<name>/presentation/views/`.

    ```
    lib/shared/
    ├── widgets/     # the UI kit — see docs/UI_KIT.md
    └── views/       # whole routes that belong to no feature
    ```

    `moarch update design-system` moves an existing project's copy — it is a
    move, not a second file: the old path is removed and `.moarch.yaml` stops
    vouching for it. A copy you edited is left exactly where it is and reported
    as needing review, the same as any other edited file; `--force` moves it and
    discards the edits. Nothing else in the kit moved.

    Update any import of the old path afterwards — `update` prints the pairs it
    moved. `moarch create widget design-system` declines to write the new path
    while the old one is still there, so a project cannot end up holding two.

- **`update` can relocate a generated file, not just rewrite one.** Previously a
  catalog entry that changed path would have been written at the new location
  with the old file orphaned beside it. Relocation is now part of what a refresh
  means, with the same never-overwrite-your-edits rule and the same rollback.

- **Generated widgets are checked for imports that resolve.** A test now walks
  every catalog entry in both stacks and resolves each relative import against
  the catalogs. It records two pre-existing breakages it found: the **bloc**
  variant of the preview screen imports `core/utils/action_bloc.dart` and
  `shared/widgets/app_async_view.dart`, neither of which the bloc stack
  generates, so `moarch create widget design-system` does not compile on
  flutter_bloc. That is unfixed here and tracked in `_unresolvedImports` in
  `test/widget_catalog_test.dart`.

## 7.4.0

- **`AppException` is a sealed family.** The single class with an
  `AppExceptionType` field is now a sealed base with six kinds under it —
  `NetworkException`, `ServerException`, `NotFoundException`, `AuthException`,
  `CancelledException`, `UnknownException` — so a `switch` over a failure is
  checked for completeness, and a kind added later cannot be silently missed at
  the places that branch on one. Nothing outside `app_exception.dart` can join
  the family, which is what makes that hold.

    Catching gets shorter wherever it used to test a field:

    ```dart
    // before
    } on AppException catch (e) {
      if (e.type == AppExceptionType.network) return true;
      await _tokens.clearSession();
      return false;
    }

    // now
    } on NetworkException {
      return true;
    } on AppException {
      await _tokens.clearSession();
      return false;
    }
    ```

    The generated auth repository, the Dio 401 interceptor and both Google
    sign-in flows are written that way now. Nothing above the datasource
    changed: `runAction`, `AppAsyncView` and the bloc failure states still catch
    the base class and show `message`, which is what most code should keep
    doing.

- **`AppExceptionType` and `.type` stay.** The enum is still generated and
  `AppException.type` still hands out the same values, so a project that
  branched on it keeps compiling straight through
  `moarch update app_exception`. New code does not need it — a `switch` on the
  exception itself is exhaustive — and the generated file says so, along with a
  note that adding a subclass makes the getter's switch incomplete on purpose.

    One narrow break: a class outside `app_exception.dart` can no longer
    `implements AppException`, because sealed forbids it. A test double that
    did should throw one of the six kinds instead.

- **Every factory keeps its name.** `AppException.noInternet()`,
  `.sessionExpired()`, `.cancelled()`, `.fromError()`, `.fromDioError()`,
  `.fromFirebaseError()` and `.fromFirebaseAuthError()` are unchanged at the
  call site — each now returns the kind it describes.

## 7.3.1

- Adjustments

## 7.3.0

- **`readOnly`, across the whole input family.** Fifteen more widgets take it —
  checkbox, checkbox label, switch, segmented, choice chip, radio group, slider,
  stepper, OTP, rating, dropdown, multi-select, file picker, country picker and
  calendar — joining the fields that already had it. Read-only is not disabled:
  a disabled control greys out because its value is not the user's to set yet,
  while a read-only one keeps every colour at full strength — the value it is
  showing is real and worth reading — and only stops answering, to the pointer
  and to the keyboard both. It keeps validating too, so a `required` box the
  user cannot reach still fails the form rather than passing quietly.

    ```dart
    AppCheckboxLabel(label: 'Terms', value: true)                  // greyed out
    AppCheckboxLabel(label: 'Terms', value: true, readOnly: true)  // normal, inert
    ```

    `readOnly: true` is the whole of what a caller writes. The controls'
    callbacks stopped being `required` to make that possible, and each one now
    hands Material a no-op of its own when it is read-only — a `Checkbox` or a
    `Slider` greys itself out the moment its callback goes null, which is the
    one thing read-only must not do. Nobody should have to invent an
    `onChanged: (_) {}` to keep a frozen control from looking disabled. The
    four picker-backed fields assert that a field the user _can_ pick in was
    given an `onChanged`, so the looser signature cannot hide a forgotten one.

    A new `ReadOnlyGate` in `app_input_style.dart` is the one place that
    behaviour lives. Three widgets have a reason not to reach for it and say so
    in their docs: the picker-backed fields hand `readOnly` to the
    `TextFormField` underneath, the file picker drops its add area rather than
    leaving a live-looking one inert, and the calendar freezes only the day tap
    because paging to another month changes no value.

- **The app theme is what paints the kit now.** `AppInputConfig.variant` starts
  at `null`, and that null is the rule: **no variant means the theme paints it**
  — a checkbox by `checkboxTheme`, a card by `cardTheme`, a chip by `chipTheme`,
  a field by `inputDecorationTheme`. Until now `app_theme.dart` declared
  twenty-five component themes and the kit read one property from one of them,
  so editing it moved almost nothing. Naming a variant still hands that widget's
  colours back to the kit, and geometry — `AppInputType`, `AppInputShape`,
  `AppInputSize` — stays the kit's either way, because a theme has no way to
  describe four variants at once.

- **A filled input and an `AppCard` are the same colour again.** The field's
  fill was the theme's `fillColor` with 6% of the variant blended over it, while
  the card painted `surfaceContainerLowest` flat, so the two never quite
  matched. With no variant there is nothing to tint with, and both now take the
  theme's own surface — `inputDecorationTheme.fillColor` and `cardTheme.color`.

- **`AppCard`, `AppListTile`, `AppBadge`, `AppAppBar`, `AppTabs`,
  `AppProgressBar` and `AppExpansionTile` read their component themes** instead
  of painting past them. `AppCard` takes its colour, corner radius and shadow
  from `cardTheme`; `AppListTile`, a hand-built row rather than a Material
  `ListTile`, reads `listTileTheme` for its inset and icon colour.

- Some defaults move with all this — every one of them into `app_theme.dart`,
  where they can now be edited, rather than staying locked inside a widget:
  `cardTheme` is rounded to 16 and `chipTheme` to a pill, which is what those
  widgets were already drawing; `listTileTheme.contentPadding` becomes the inset
  `AppListTile` was using; and `appBarTheme` becomes surface-on-`onSurface`,
  which is the bar `AppAppBar` was drawing over the theme's brand-coloured one.
  A project that had edited any of these gets to keep its edit, since `update`
  never overwrites a changed file.

    `moarch update widgets theme` refreshes the lot.

## 7.2.1

- **`SearchPickerSheet` paints its surface as a `Material`.** The sheet opens
  transparent, so the `Container` it drew its background with sat in front of
  the nearest `Material` — the one every `ListTile` in the list paints its
  ripple onto. Rows took taps but never flashed, and debug builds logged a
  framework assertion on every row build. `moarch update search-sheet`
  refreshes it.

## 7.2.0

- **`ref.listenChange(...)`, beside `ref.listenAction(...)`.** Not every result
  of an action is a message. The same extension now hands a screen the rest of
  them: select any value off the state, be called once when it appears or
  changes.

    ```dart
    ref.listenChange<OrdersState, String>(
      context,
      ordersNotifierProvider,
      select: (state) => state.createdOrderId,
      onChange: (id) => ref.read(routerProvider).push(AppRoutes.orderOf(id)),
    );
    ```

    A null selection means there is nothing to react to, so a request the
    notifier has already cleared does not fire again, and `onChange` never
    receives one — `(state) => state.isDone ? true : null` is how a plain flag
    says _now_. It compares against the previous state, so a value that stays
    put through later rebuilds fires once rather than on every one, and it
    holds the same rules `listenAction` does: nothing while the state is still
    in flight, nothing once the context is gone.

    It knows nothing about routes, which is the point — navigation, popping,
    focus, scroll controllers and analytics all come out of one helper, and the
    notifier keeps reporting _what happened_ while the screen decides what to
    do about it. `listenAction` is unchanged, so nothing generated before this
    needs touching.

## 7.1.1

- **The get_it registrations are split one file per layer.** `moarch init` now
  writes `lib/config/di/` as five files rather than one: `injector.dart` holds
  `getIt` and a `setupInjector()` that calls one registrar per layer, and the
  registrations live beside the layer they belong to —
  `external_module.dart` (Dio, the Firebase handles, secure storage),
  `core_module.dart` (the services under `lib/core`), `data_module.dart`
  (datasources and repositories) and, on bloc, `presentation_module.dart` (the
  blocs). `injector.dart` is the same length in a one-feature app and a
  fifty-feature one.

    On Riverpod there is no presentation module at all, which is the layout
    saying out loud what was already true: a notifier needs the `Ref` Riverpod
    owns, so it lives behind its provider and reads what it depends on out of
    the locator. Everything else — clients, services, datasources,
    repositories — is in get_it in both stacks.

- **`AppButton` gains `isDisabled`.** The same end state as `onPressed: null`,
  said the other way round — `isDisabled: !form.isValid` rather than
  `onPressed: form.isValid ? _submit : null` — so the handler stays visible
  at the call site. Both routes work and they compose. A loading button still
  keeps its full color, because busy is not the same as unavailable; a
  disabled one fades, and stays faded even while it loads.

## 7.1.0

- `moarch create feature` and `moarch create bloc` now write each half of a
  feature into the module it belongs to: the datasource and repository into
  `data_module.dart`, the bloc into `presentation_module.dart`. Both files
  carry the `// moarch:registrations` anchor.

- `moarch update` gains four slugs — `di-external`, `di-core`, `di-data`
  and `di-presentation` — all under the `config` group.

- **Projects generated before this release keep working, untouched.** Which
  layout a project has is detected off disk, not remembered: `create feature`
  patches the single `injector.dart` when that is what the project has, and
  `moarch update injector` refreshes it as the single file rather than
  replacing it with a root that calls modules the project does not have.
  `moarch doctor` notes the older layout as information — nothing is
  wrong, and it exits 0.

- `moarch doctor` no longer fails over an informational finding. `info`
  severity is printed and does not count towards the exit code; errors and
  warnings are unchanged.

## 7.0.1

- For Failure bloc states, failure is unique

## 7.0.0

### Breaking

- **Entities and models are now `freezed` classes, and models add
  `json_serializable`.** Every generated entity and model changes shape, and a
  generated project gains four dependencies (`freezed_annotation` and
  `json_annotation` at runtime, `freezed` and `json_serializable` in dev). The
  entity/model split is unchanged: `domain/entities/` stays JSON-free,
  `data/models/` keeps `fromEntity()` / `toEntity()`. What is gone is
  `class XModel extends XEntity` — freezed generates the concrete class, so
  there is no constructor left to inherit. The model declares its own fields
  and maps them explicitly.

                This does **not** migrate a project that already exists: `moarch update`
                compares hashes and refuses to overwrite an edited file, and it never touches
                `pubspec.yaml`. In particular, refreshing the auth feature (`moarch update

    auth`) on a project scaffolded before this release writes freezed sources
    into a project that has no freezed. Add the four dependencies first.

- `moarch create entity-copys` is removed. It injected `copyWith`, `==` and
  `hashCode` into an entity; freezed writes all three, and injecting them on
  top is a duplicate-member compile error. `moarch create model <feature>
<name> --from-entity` is what replaces it — see below.
  `moarch create empty-factories` stays: `.empty()` is a hand-written
  convenience freezed does not produce.

### Fixed

- **A hand-written `==` keyed on `id` alone silently dropped state.** Both
  stacks' entity templates, and `create model --from-json`, generated
  `other is XEntity && other.id == id`. A multi-step create form builds drafts
  that all share an empty id, so every draft compared equal to the last —
  `Bloc.emit` short-circuits on `state == _state`, and a Riverpod notifier only
  rebuilds listeners on a changed state, so every update after the first was
  dropped and the form quietly lost what had been typed into it. The same
  equality was on `AuthUserEntity`, where a changed display name or photo never
  reached the UI. Freezed's equality covers every field and compares
  collections by content.
- **A hand-written `copyWith` could not set a nullable field back to `null`.**
  `x ?? this.x` cannot tell "not passed" from "passed null". Freezed uses a
  sentinel and gets it right.
- **The Firestore model wrote a stale `id` into the document body.** `add()`
  assigns the id only once the write lands, so the copy stored beside the data
  was wrong from the moment it was written. The id now carries
  `@JsonKey(includeToJson: false)` and is read back off the snapshot —
  `fromDoc` folds `doc.id` into the payload before parsing.
- **A Firestore `DateTime` was stored as an ISO string**, which the server
  sorts and ranges as text, so a range query compared character by character
  and an index on the field bought nothing. A generated `TimestampConverter`
  (`lib/core/network/timestamp_converter.dart`) stores it as a real
  `Timestamp`, and reads it back in UTC so the same document does not decode to
  a different `DateTime` on two devices.

### Added

- `moarch create model <feature> <name> --from-entity` — writes the model for
  an entity you wrote by hand, mapping its fields in both directions. A field
  whose type is another entity is **converted, not assigned**:
  `DatasModel.fromEntity(entity.datas)` one way and `datas.toEntity()` the
  other, element-wise for a `List<XEntity>`, null-guarded when the field can be
  absent. It also imports the sibling models it maps to and names the ones that
  do not exist yet.
- `--doc` marks a Firestore document root, on `--from-entity` and `--from-json`
  alike: the model gets `fromDoc` and keeps its id out of the body. Leave it off
  for a value object nested inside a document, which can carry an `id` of its
  own and still be a plain map. On `--from-json` it also supplies the `String
id` the sample could not — a document's id is its name, so an exported payload
  does not carry one — and retypes an `id` the sample inferred as something
  else, since `doc.id` is always a String.
- `build.yaml` is now generated, carrying `explicit_to_json: true`. Without it
  json_serializable leaves a nested model in `toJson()`'s map as the object it
  is rather than as a map — `jsonEncode` papers over that, but
  `FirebaseFirestore.add(model.toJson())` throws on it.
- `*.freezed.dart` and `*.g.dart` are added to `.gitignore`. CI already runs
  `build_runner build` before `analyze` and `test`, so they are a command away.

### Changed

- `moarch create model` now reads Firestore off the project like every other
  command — on the plain scaffold and on `--from-json` — so a Firestore project
  gets the document-shaped model rather than a REST one its own datasource
  cannot use, and its dates are stored as `Timestamp`s.
- `bloc_lint` is floored at `^0.4.1` rather than `^0.4.2`. 0.4.2 needs
  `_fe_analyzer_shared >=100`, which only analyzer 13 brings, while freezed 3.x
  caps analyzer below 11 — the two do not resolve together, and a bloc project
  simply failed `pub get`. 0.4.1 accepts what analyzer 10 ships.
- `freezed` is pinned below 4 on purpose: 4.0.0 raised its floor to Dart 3.13,
  which no released Flutter stable ships yet. The class shape moarch writes is
  the same in both, so this is a floor to raise, not a rewrite.

### Inputs

- **A validation error is drawn flush with the field** instead of indented by
  the decoration's content padding, which left it out of line with the label
  above it. `AppInputStyle.decorationError` is the one place that cancels the
  indent, and every field in the kit goes through it — `TextFormField` and
  `DropdownButtonFormField` via `errorBuilder`, the `FormField`-based pickers
  via `InputDecoration.error`, and the controls that draw their own line
  (checkbox, radio, slider, file picker) via `AppInputStyle.errorStyle`.
- **"This field is required" is declared once**, as
  `AppInputConfig.requiredMessage`. It was spelled out in nine widgets;
  translating it is now a one-line assignment to `AppInputConfig.defaults`.

## 6.5.0

### Fixed

- **`moarch init --all` did not resolve on either stack.** `file_picker: ^11`
  pins `win32 ^5.9`, and `flutter_secure_storage: ^11` reaches `win32 ^6.0.1`
  through `flutter_secure_storage_windows` — the two cannot both be installed.
  file_picker is now `^12.0.0`, which is where it stopped depending on win32
  directly. 12 also dropped the `FilePickerResult` wrapper (`pickFiles` returns
  `List<PlatformFile>`) and deprecated `pickFiles(allowMultiple: false)`, so
  `media_service.dart` now branches to `FilePicker.pickFile` for a single pick.
- **A Riverpod project could not install `mogen_integration_tests`.** 1.1.2
  needs `analyzer >=13`, which a Riverpod app cannot reach: riverpod 3.4.2
  declares `test` as a regular dependency, and `test` resolved against
  flutter_test's pinned `matcher`/`test_api` caps analyzer below 13. The
  constraint is now `^1.1.1`, which gives pub somewhere to back off to — a bloc
  project still installs 1.1.2, a Riverpod one takes 1.1.1. (The real fix is
  upstream: `mogen_unit_tests` declares `analyzer >=10 <15` and never
  conflicts; `mogen_integration_tests` narrowed its floor to 13.)
- **The generated Riverpod project did not compile against flutter_riverpod 3.**
  `ProviderListenable` — the type every `ref.listen` takes, and the one
  `listenAction` is declared with — left the main barrel in Riverpod 3.
  `action_listener.dart` now imports `package:flutter_riverpod/misc.dart`,
  where it lives.
- `AppAsyncView` built its stream/future states with `AsyncValue.copyWithPrevious`,
  which went `@internal` in Riverpod 3 and warned in every generated project.
  It now tracks `hasValue` / `value` / `error` / `isLoading` itself and adapts
  the provider's `AsyncValue` through public getters only. Behaviour is
  unchanged: a reload or a failed refresh still leaves loaded data on screen.
- `moarch create feature` generated the repository, its implementation, the
  entity and the model even when the Repository row was left unticked —
  the state holder was assumed to need one, so the layer was silently added
  back. The checklist is now taken literally: unticking Repository generates a
  bloc that takes nothing and loads nothing until you point it somewhere, and
  a Riverpod notifier whose `build()` is a TODO with no locator behind it.
  Both are registered and both compile.

### Changed

- **The generated bloc is four states and one event.** `Initial`, `Loading`,
  `Success`, `Failure`, and `Started` — dispatched when the screen opens and
  again to refresh or retry. `Refreshed` is gone: a retry is the same load,
  and two names for it is one too many.
- **`Success` is generated empty.** It carried a `List<XEntity> items`, a
  `copyWith` and a `placeholder` of fake rows. What a screen shows is the
  screen's business, and a scaffolded list half the features do not want is a
  line to delete rather than a head start — so it ships as `const XSuccess()`
  with a TODO saying where the fields and their `props` go. The state no
  longer names an entity at all, which is what lets a feature without a data
  layer compile.
- **The Firestore live variant of the bloc is gone**, and with it
  `create bloc --firestore`. It brought two events of its own
  (`ItemsUpdated`, `Failed`), a `StreamSubscription` and a `close()` override.
  Every bloc is now the one-off `await _repo.fetchAll()` shape whatever the
  backend is; a live query is the project's to wire. The _data_ layer is
  untouched — a Firestore datasource still has `watchAll()` and the repository
  still declares it.
- The view still shimmers while loading, traced over a stand-in
  `const XSuccess()` instead of a `placeholder` static, with a comment saying
  to give the fields fake values as they are added. It no longer imports
  `EmptyView`, which only the live variant had a use for.
- Comments across the generated bloc, event, state, page and view are cut back
  to what is load-bearing.
- `moarch create bloc` registers the bloc even when the feature has no
  repository — it takes nothing, so there is nothing to wait for.

## 6.4.0

### Features

- `AppBottomNav` takes a `borderColor`. Floating, it is a hairline around the
  card, drawn as part of the shape Material already cuts the corner with;
  docked, it replaces the `outlineVariant` line between the bar and the
  content, and gives Material's own bar a top edge it never drew. Null is the
  bar every project had before this — a flat dark theme is where it earns its
  place, since the shadow holding a floating card up is invisible there.
- `AppBottomNav` takes a `floatingWidth`. `AppBottomNavWidth.hug` sizes the
  floating card to its destinations and centers it, instead of spanning the
  screen — two or three tabs stretched across a phone is mostly empty card.
  `floatingMaxWidth` caps the width of either, which is how a `fill` bar stops
  short of the edges on a tablet. Both are only read when `floating`: a docked
  bar is the bottom edge.
    - The styles the widget draws itself hug by way of a min-size row; Material's
      own `NavigationBar` divides whatever width it is handed, so hugging
      measures it with an `IntrinsicWidth` instead.
- `AppAdaptiveNav` hands the phone layout the three new knobs as
  `bottomNavBorderColor`, `bottomNavWidth` and `bottomNavMaxWidth`.
- The generated design-system screen previews the new looks: a hugging
  bordered pill bar, a capped Material one, and a docked bar with a colored
  top edge.

## 6.3.1

### Features

- `core/utils/extensions.dart` gains `FormX.isValid` on
  `GlobalKey<FormState>`, so a submit reads `if (_formKey.isValid)` instead of
  `_formKey.currentState?.validate() ?? false`. An unmounted form reports
  invalid, which is the safe half of that `??`.

## 6.3.0

### Features

- `core/utils/extensions.dart` gains `FormX.isValid` on
  `GlobalKey<FormState>`, so a submit reads `if (_formKey.isValid)` instead of
  `_formKey.currentState?.validate() ?? false`. An unmounted form reports
  invalid, which is the safe half of that `??`.

### Fixed

- The generated `main.dart` now removes the native splash _after_ `runApp()`
  rather than before it. Removing it first hands the screen back to the
  framework before a single frame has been painted, which is a blank window
  for as long as the first build takes — on a cold start with a router that
  parks on a loading route, that flash is visible. The comment above the call
  says how to push it later still (your own async init, or a post-frame
  callback) if something has to land before the app is on screen.

- flutter*bloc: the app-wide `BlocProvider<AuthBloc>` is now `lazy: false`.
  A lazy provider builds its bloc on the first read \_from the widget tree*,
  and nothing reads this one that way — the router's redirect and its
  `refreshListenable` both take the bloc out of the locator. So the
  `..add(const AuthStarted())` in `create` never ran, session restore never
  started, and the router sat on the splash route waiting for a state change
  that could not arrive.

## 6.2.0

### Features

- `init` now writes `lib/core/network/paginated.dart` alongside
  `safe_api_call.dart` whenever Dio is part of the stack — `Paginated<T>`, the
  envelope a REST list endpoint answers with. It exists so the first feature
  to paginate has one shape to share rather than one per repository.

    Shaped for the common `{page, limit, total, data}` response, but written to
    be edited: the envelope is the backend's choice, not the app's. The item key
    is a `dataKey` argument rather than a literal, and the counts are read
    leniently — a missing or stringified `total`, which a last page or a PHP
    backend will hand you, costs a fallback instead of a `TypeError` that
    `safeApiCall` can only report as an unknown failure. A null item list reads
    as an empty page for the same reason. `fromJsonT` takes an `Object?` rather
    than a `Map`, so a page of scalars parses through the same factory as a page
    of models.

    What survives renaming the fields is the arithmetic and the two members the
    Clean Architecture boundary is there for: `map`, so a repository hands the
    domain a page of entities instead of a page of models, and `append`, which
    is the whole of "load more" — the state holds one `Paginated` and replaces
    it with `state.append(page)`. `pageCount` treats a zero `limit` as a single
    page, so an envelope that carried no page size cannot loop a load-more
    forever.

    Nothing generated consumes it yet: `fetchAll()` still returns a whole list
    and the feature states still hold a plain `List`. Wiring a `loadMore` path
    through the notifier and bloc templates is a separate change; a project
    whose API never pages can delete the file.

- `paginated` is a catalog entry, so `moarch update paginated` refreshes it,
  `moarch update network` includes it, and `--diff` shows what a refresh would
  change.

## 6.1.0

### Features

- `init` now writes the project's own `README.md` — the one generated document
  aimed at a person rather than a task, written for someone who has never
  worked on a Clean Architecture Flutter app. Thirteen sections: what the
  project is and why the dependency rule shapes the folders; a first-run
  walkthrough from installing FVM through `.env` and `build_runner` to
  `fvm flutter run`, with a table of what to do when each step fails; the
  tooling and the packages that shape how the code is written; an annotated
  tree; one piece of data traced entity → model → repository → get_it →
  `AppException`; the state stack the project actually took; `moarch create
feature` and the five steps that are still yours; flavors; the build
  commands and where the artefacts land; the workflows and every secret they
  read; the conventions the analyzer cannot check; contacts and access; and
  where the rest of `docs/` picks up.

                                It replaces the README `flutter create` leaves behind and only that one —
                                matched on two of its own sentences, the same way `main.dart` and
                                `widget_test.dart` already are, so a README you wrote is never touched.

- The README is a catalog entry, so `moarch update readme` refreshes it and
  `--diff` shows what a refresh would change. Like every other template it
  reads its options back off the project rather than remembering them: the
  state stack, the packages, the workflows, and now the flavors — `init` runs
  before `moarch create flavors` exists, so a fresh project gets the flavor
  setup walkthrough, and the same file rewrites itself with the real flavor
  names, run commands and artefact paths once `flavorizr.yaml` is on disk.

    Two sections are `[bracketed]` placeholders instead: the owner line and
    **Contacts & access**, which no detection can fill in.

- `ScaffoldContext` gained `projectName`, `flavorNames` and `hasWorkflows`.
  `flavorNames` scans `flavorizr.yaml` rather than parsing it as YAML: that
  file is edited by hand, and a malformed one should cost the README its
  flavor list, not make every template in the catalog throw.

## 6.0.0

**Breaking on update, not on init.** A project scaffolded with 6.0.0 is fine.
An existing 5.x project is only affected if you run `moarch update` — and then
in one specific way: `buildDioClient` takes a new required `refreshSession:`
argument, and `injector.dart` is the file that passes it. `update` refreshes
`dio_client.dart` silently (you almost certainly never edited it) but leaves
`injector.dart` alone, because `moarch create feature` writes into it and that
counts as edited. The two then disagree and the project stops compiling.

Refreshing both together is the fix:

```bash
moarch update dio-client
moarch update injector --force   # only if you have no hand-edits to keep
```

Or add the argument by hand:

```dart
..registerLazySingleton<Dio>(
  () => buildDioClient(
    getIt<TokenStorage>(),
    refreshSession: () => getIt<AuthRepository>().refresh(),
  ),
)
```

Two smaller ones in the same shape:

- `auth_remote_datasource.dart` now calls `ApiConstants.authLogin` and friends,
  so refresh `api-constants` alongside it or the datasource will not resolve
  them.
- Refreshing a state holder switches it from `GetX` to `XRepository`. That
  compiles as-is — the repository was always registered too — but leaves
  `domain/usecases/get_x.dart` and its `registerLazySingleton<GetX>` orphaned.
  Both can be deleted.

### Changed

- Generated `pubspec.yaml` now carries a caret constraint on every dependency
  instead of `any`, from one table in `lib/src/utils/package_versions.dart`
  that is bumped per release. `intl` stays unconstrained on purpose:
  `flutter_localizations` pins it exactly from the SDK.
- **Use cases are no longer generated.** A `GetX` that only forwarded
  `_repository.fetchAll()` added a name and no behaviour, and the auth feature
  `init` scaffolds never had one — so the two halves of the generator
  disagreed about whether the layer existed. State holders take the
  repository in both stacks.
- The refresh-token protocol is written once. `dio_client.dart` no longer
  carries its own bare Dio, endpoint and JSON keys beside the datasource's:
  the 401 interceptor takes a `refreshSession` callback, `injector.dart`
  passes the auth repository's `refresh` (as a callback, since the repository
  is built on that same client), and the repository — a lazy singleton —
  owns the single-flight guard that used to be a top-level mutable global.
- `/auth/*` paths moved into `ApiConstants`, so the datasource and the Dio
  client's public-route list read the same strings.
- `safeApiCall` recognises offline from what Dio throws rather than asking
  `connectivity_plus` before every request — that cost a platform round-trip
  per call and reported a captive portal as online. `safeFirebaseCall` keeps
  its pre-flight; its doc comment now says so.
- Every `moarch create` subcommand accepts either a `lib/` or the project
  root for `--path`.

### Fixed

- `moarch create feature` in a bloc project scaffolded Riverpod when `--path`
  pointed at the project root: `StateManagement.detect` only looked one
  directory up for `pubspec.yaml`, and falls back to Riverpod when it finds
  none. It now walks up until it finds one.
- `moarch update` rewrote a bloc project's `analysis_options.yaml` as the
  Riverpod one, dropping the `bloc:` ruleset — the catalog spec called
  `analysisOptions()` without the stack.
- A failed account deletion is reported instead of swallowed. `AuthFailure`
  now carries the session it failed from (`userId`), so the router redirect
  can tell "signed out, with a reason" from "still signed in, and something
  went wrong" — which is what made the failure unemittable before. The same
  change gives the Firebase password-reset handler distinct states for two
  identical failures in a row, where Equatable had deduped the second emit
  and shown nothing.
- `debugLogDiagnostics` and Dio's `LogInterceptor` are debug-only. `appLogger`
  already dropped the log records in release, but `msg.toString()` runs at the
  call site, so every response body in the app was still serialised in full
  first.

### Removed

- `AppRoutes.designView` (pointed at a screen `init` does not generate) and
  `AppRoutes.forgotPassword` (unrouted, and silently in `publicRoutes`).
- `AppExceptionType.cache` and `.parsing`, which nothing ever constructed,
  and the `AppException.test()` factory — a test helper shipped in `lib/`.

### Added

- `.env.example`, committed beside the gitignored `.env`. Without it a fresh
  clone had no `.env` at all and `build_runner` failed on `app_env.dart`
  before a new developer could run anything.

## 5.0.4

- Adjustments

## 5.0.3

- Adjustments

## 5.0.2

- Transformers on bloc

## 5.0.1

### A bloc's page is a file of its own

`moarch create feature` on the bloc stack writes
`presentation/pages/<x>_page.dart` beside `presentation/views/<x>_view.dart`.
The page is the `BlocProvider` — it builds the bloc out of the locator, opens
it with its first event, and is what a `GoRoute` points at. The view is left a
plain widget that reads the bloc off the context, so a widget test can pump it
with a bloc of its own without the locator being set up.

Riverpod generates no page: a notifier is read through a provider wherever it
is needed, so there would be nothing to wrap the screen in. The auth screens
are unchanged in both stacks — their holder is provided once, above the router.

## 5.0.0

**Breaking for both stacks.** A project generated with 5.0.0 does not look like
one generated with 4.x. Nothing migrates an existing project: `moarch update`
refreshes a file where the current templates put it, so a 4.x bloc project
keeps its `presentation/states/` folder — and `update` stops refreshing what is
in it — until the files are moved by hand. A 4.x Riverpod project keeps its
providers and is not touched.

### Riverpod uses get_it for dependency injection

Riverpod declared a provider beside every class it built. It no longer does.
`lib/config/di/injector.dart` — the file the bloc stack has had since 4.0.0 —
is now generated for **both** stacks, and holds the same things in both:
clients, services, datasources, repositories and use cases.

- Gone from a Riverpod project: `dioClientProvider`, `secureStorageProvider`,
  `tokenStorageProvider`, `firebaseAuthProvider`, `firebaseDbProvider`,
  `permissionProvider`, `mediaServiceProvider`, `urlLauncherProvider`,
  `notificationServiceProvider`, `firebaseNotificationsServiceProvider`,
  `biometricServiceProvider`, `connectivityProvider`, `debouncerProvider`,
  `dialogProvider`, `modalProvider`, and the per-feature
  `<x>RemoteDataSourceProvider` / `<x>LocalDataSourceProvider` /
  `<x>RepositoryProvider` / `get<X>Provider`. Each is a `getIt<Thing>()` now.
- **Riverpod holds the state; get_it holds everything the state is built
  from.** What stays a provider is what actually holds state: the feature
  notifiers, `authNotifierProvider`, `languageProvider`, `routerProvider`,
  `hasInternetProvider` and `maintenanceStatusProvider` — and those read their
  dependencies out of the locator.
- A notifier is the seam between the two. `AsyncNotifier` needs the `Ref` only
  Riverpod can hand it, so it is not registered in get_it; it declares
  `OrdersRepository get _repo => getIt<OrdersRepository>();` in place of
  `ref.watch(ordersRepositoryProvider)`.
- `moarch create feature` now registers what it generated in a Riverpod
  project too — the datasource, the repository and the use case, at the
  `// moarch:registrations` anchor. The notifier is the only thing it leaves
  out, because there is nothing to register.
- `main.dart` calls `await setupInjector()` before `runApp` in both stacks.
  The `ProviderContainer` / `UncontrolledProviderScope` dance a Riverpod
  project needed when a service held a `Ref` is gone with the services: it is
  a plain `ProviderScope` again, whatever is selected.
- `get_it` is a dependency of both stacks. `moarch doctor` checks for it and
  for the locator in both.
- The services that only differed in how they were reached — secure storage,
  biometrics, permissions, media, URL launcher, notifications, FCM, debouncer,
  dialogs, modals, `AppButton` — now have one body instead of two.
  `config/firebase/firebase_providers.dart` and `core/network/dio_client.dart`
  are the same file in both stacks and moved out of the per-stack
  `AppTemplates`.

### A bloc's state lives with its bloc

`presentation/states/<x>_state.dart` moves to `presentation/blocs/<x>_state.dart`
on the bloc stack, beside the events and the bloc. The three are one unit — the
handlers emit the states — and a change to any of them is usually a change to
all three. Riverpod is unchanged: `presentation/states/` beside
`presentation/notifiers/`.

### Bloc views are `BlocConsumer`

The generated view is a `BlocConsumer` rather than a `BlocBuilder`, with a
`listener` prepared for the states the feature has and
`listenWhen: (previous, current) => previous != current`. It is the bloc answer
to `ref.listen`: `listener` runs once per new state — where a toast, a dialog
or a `context.push` belongs — while `builder` runs on every rebuild.

### Fixes

- `moarch create bloc` wrote Riverpod's `core/utils/action_notifier.dart` into
  a bloc project, importing `flutter_riverpod` in a project that does not have
  it. It also named a mixin (`ActionBlocMixin`) that has never existed. The
  file is no longer written.
- The Riverpod feature notifier declared a repository getter it never called,
  which the analyzer reports as an unused element, and imported the use case
  without using it. It now calls its dependency in `build()` and takes the use
  case when there is one — the same rule the bloc has followed since 4.0.0
  (the repository regardless on the Firestore variant, whose live query no use
  case wraps).
- The Riverpod repository implementation imported `app_exception.dart` without
  using it, and the local datasource imported its model without using it.
- The bloc feature state's `--firestore` variant declared its constructor as
  `const OrdersSuccess{...}` — no parentheses around the parameter list, so
  the generated file did not parse. It is `const OrdersSuccess({...})` now.

## 4.0.0

**Riverpod projects are unaffected by this release** — every template, field
and file path on that side is unchanged. Everything below is the new stack.

### Features

- **flutter_bloc is a supported stack.** `moarch init` now asks which state
  management the project uses before anything else — Riverpod, as before, or
  flutter_bloc with `get_it` for dependency injection. Every state-bearing
  template exists in both, under `lib/src/templates/riverpod/` and
  `lib/src/templates/bloc/`: the feature scaffold, both auth features,
  `AppAsyncView`, the action listener, the maintenance gate, the router, the
  Dio client and `main.dart`. Same layers, same file names, same layer
  boundaries — a project reads the same way whichever it took.
- A bloc feature is **sealed on both sides**: a `<Feature>Event` family, and a
  `<Feature>State` family of `Initial` / `Loading` / `Success` / `Failure`, so
  the view is a `switch` the compiler checks for completeness. The family is
  the status — there is no flag or enum on top of it. States and events extend
  `Equatable`, which is load-bearing: bloc drops an emit equal to the current
  state and `BlocBuilder` rebuilds on the same test, so without it every emit
  repaints.
- `AuthState` follows the same shape: `AuthInitial` (restoring, which is what
  parks the router on splash), `AuthLoading`, `AuthAuthenticated`,
  `AuthUnauthenticated`, `AuthFailure`.
- Bloc views are **plain flutter_bloc**: `BlocProvider` in a `Page`,
  `BlocBuilder` and a `switch` in the `View`. `AppAsyncView`,
  `ref.listenAction` and any shared action base are not generated into a bloc
  project — they exist to map Riverpod's opaque `AsyncValue` onto four
  screens, and a sealed family needs no wrapper. `moarch create widget
async-view` says so rather than writing a file that cannot compile.
- `moarch create feature` reads the stack off `pubspec.yaml` and generates for
  it — no new flag. In a bloc project it also **registers what it generated**
  in `lib/config/di/injector.dart`, at the `// moarch:registrations` anchor.
- `moarch create bloc <feature> <name>` adds a state + event + bloc trio to a
  feature that already exists, wired to that feature's repository.
- `moarch init --state riverpod|bloc` picks the stack without the checklist,
  so `--all` can reach either one.
- Generated bloc projects get `bloc_lint` in dev dependencies, the recommended
  ruleset in `analysis_options.yaml`, and a `bloc lint` step in the CI
  workflow. A freshly scaffolded project passes it with no findings.
- `moarch doctor` checks what the project's own stack needs: `get_it` and a
  locator with its anchor comment for bloc, `flutter_riverpod` otherwise.

### Changes

- `main.dart`, `action_notifier.dart`, `app_router.dart`, `dio_client.dart`,
  `firebase_providers.dart` and `language_service.dart` moved out of
  `CoreTemplates` / `ConfigTemplates` / `ServicesTemplates` into the per-stack
  `AppTemplates`. Nothing changes in what a Riverpod project generates.
- Templates that differ only in how a service is reached — the services, secure
  storage, the biometric service, `AppButton`, the dialog and modal helpers,
  the design-system preview — take the stack as a parameter instead of being
  duplicated, so there is one body to maintain.

## 3.2.2

### Fixes

- `moarch create widget` recorded only the files it wrote this run, so a widget
  already on disk stayed out of `.moarch.yaml` — and `moarch update` then read
  it as a file it could not vouch for. `create widget <name>` and
  `create widget all` now also record a widget they skipped when its content is
  still exactly what the current templates generate, whether it got there from
  an earlier run, a copy, or a run that stopped before saving. A file that
  differs is still left out: that content is yours.

## 3.2.1

### Features

- `AppBottomNav` takes two more looks apart from its `style`. `labels`
  (`auto` / `below` / `none`) says where the destination names are written, so
  the pill can stack over its label instead of opening sideways, the dot can
  carry one at all, and any style can drop to icons only — a label that is not
  drawn still reaches a screen reader and still names its icon on a long press.
  `floatingShape` (`full` / `rounded` / `square`) cuts the floating card's
  corner, and `pillShape` the corner of the fill behind the selection — which
  Material's own bar reads too, as its indicator. Both take a
  `BorderRadius` of the project's own (`floatingBorderRadius`,
  `pillBorderRadius`) where the three names are not the number wanted.
  `AppAdaptiveNav` passes all four down as `bottomNavLabels`,
  `bottomNavShape`, `bottomNavPillShape` and their radius pair. Defaults are
  what the bar drew before.
- The dark theme is now a choice. `init` asks for it (**Dark theme**, off by
  default): with it off, `AppConstants` declares one brand palette and
  `AppTheme` one `light` getter — around 290 fewer lines in the files you
  actually edit. With it on, every color token gains its `*Dark` counterpart,
  `AppTheme.dark` is generated, and `main.dart` gets `darkTheme` +
  `themeMode: ThemeMode.system`.
- `moarch create theme --dark` adds the dark half to a project scaffolded
  without it, and `--no-dark` takes it away again. The palette, the theme,
  `main.dart`, `AppToast` and the design-system preview are generated against
  each other, so the switch is all of them at once: files moarch wrote and
  nobody edited are rewritten silently, and an edited one stops the run with a
  diff instead (`--diff`, `--dry-run`, `--force`, `--yes`).
- The scope is read off `app_theme.dart` rather than remembered, so
  `moarch update` and `moarch create widget` follow what the project actually
  is — including after switching.

### Fixes

- `main.dart` shipped `darkTheme: AppTheme.dark` commented out, so a generated
  app was light-only whatever the palette said. The design-system preview had
  the same line commented out under a working brightness toggle, leaving a
  button that did nothing. Both are now wired when the project takes dark.

### Changes

- `AppConstants` drops the tokens nothing in the kit read: `accentActive`,
  `accentRestorative`, `accentEnergetic` (the tab indicator uses `primary`),
  `padding8`, `paddingH16`, `paddingH24`, `paddingV16`, `borderRadius24` and
  `duration100`. The remaining colors are grouped brand → surfaces → status,
  with the dark palette (when present) in one block rather than three.

### Upgrading

An existing project keeps its dark theme — the scope is read off
`app_theme.dart`, so `moarch update` sees what is already there. Two things to
look at in the diff it offers:

- `moarch update constants` removes the tokens listed above. If your own code
  reads one of them, keep it: it is your palette now.
- `moarch update main` uncomments `darkTheme` and sets `themeMode`, which is
  what the dark palette was always for — but it does mean the app starts
  following the system brightness. `moarch create theme --no-dark` is the way
  out if it was never meant to.

## 3.1.9

### Fixes

- Maintence Gate

## 3.1.8

### Fixes

- `AppTextButton` alignment now moves the label: it reaches the row and the
  text, and claims the parent's width to align inside of

### Features

- `AppTextButton` gains `bare`, dropping the button box around the label

## 3.1.7

### Features

- Padding page to 12

## 3.1.6

### Features

- Adjustments

## 3.1.5

### Features

- Adapt widget for size dimensions

## 3.1.4

### Fixes

- **The design-system preview renders in the app's real theme.** It built its
  own `ThemeData(useMaterial3: true)` behind a `TODO`, so the one screen whose
  job is showing what the kit looks like was the one screen not showing it —
  every widget previewed in stock Material colors and type instead of the
  project's. It now uses `AppTheme.light` / `AppTheme.dark`, the same themes
  `main.dart` mounts, so editing `lib/config/theme/app_theme.dart` moves the
  preview with it. `app_theme.dart` is written unconditionally by `init`, so
  the new import needs nothing the scaffold did not already have.

- **`init` and `doctor` now surface the `fvm use` step.** `init` writes a
  `.vscode/settings.json` pointing `dart.flutterSdkPath` at `.fvm/flutter_sdk`,
  but only `fvm use` creates that symlink and `.fvm/` is gitignored — so on a
  fresh scaffold or a fresh clone the path did not exist. Nothing reports that:
  the Dart extension silently falls back to the first Flutter on `PATH`, and
  debug, hot reload and the analyzer all run the SDK the `.fvmrc` pin exists to
  avoid. The only symptom is analyzer output that disagrees with
  `fvm flutter analyze`. `init` now prints `fvm use` as the first step, ahead of
  `pub get`, and `moarch doctor` grew a check for it:
    - `dart.flutterSdkPath` pointing at a path that does not exist — **error**,
      with the `fvm use` fix.
    - the symlink present but dangling, the pinned SDK not installed — **error**,
      pointing at `fvm install`.
    - a versioned `.fvm/versions/<version>` path, which is what `fvm use` rewrites
      the setting to and which stops following `.fvmrc` — **warning**, and
      `doctor --fix` points it back at `.fvm/flutter_sdk`.
    - `settings.json` missing, or carrying no `dart.flutterSdkPath` — **warning**.

                                                                                                          An absolute path is left alone as a deliberate override, and a project with no
                                                                                                          `.fvmrc` gets none of these findings.

- The README documents that the generated `.fvmrc` pins the `stable` _alias_
  rather than a version, so `fvm install` on CI or a teammate's machine can
  resolve to a different SDK than your cache holds, and how to pin for real once
  the project ships.

## 3.1.3

### Features

- AppCard adjustment

## 3.1.2

### Features

- **`MaintenanceGate`** — a kill switch the backend owns. While a flag says
  maintenance, it replaces the whole app with a screen carrying the title and
  message the backend sent, so the team taking the API down can empty the app,
  and reword the notice, without a release. Mounted in `MaterialApp.builder` so
  it wraps the Navigator: above every route the router can reach, including
  anything pushed after the flag flips. It replaces rather than covers, so
  nothing is left to tap and the back button has nothing to pop.
  **It fails open** — loading, offline, endpoint down or rules denied all read
  as "up", because a fault in the check must not lock out every user at once.
  The provider follows the project's backend: a live Firestore `snapshots()`
  listener, a polled Dio endpoint (five minutes, plus on resume), or a stub to
  point at your own source. Available in the `init` checklist and as
  `moarch create widget maintenance-gate`.
- Widgets whose source varies with the project are now resolved in one place,
  `WidgetCatalog.sourceFor`, instead of being special-cased separately in
  `init`, `create widget` and `update` — three copies that had to agree, or
  `update` would report a file as edited the moment it was generated.

- **`init` writes `android/app/proguard-rules.pro`** — the keep rules that were
  until now only printed in `docs/SECURITY_BEFORE_DEPLOYMENT.md` for you to
  copy across: the Flutter engine, Play Core, Firebase, OkHttp, coroutines,
  enums, native methods, and `SourceFile,LineNumberTable` so a release stack
  trace still de-obfuscates. The file is inert until the release build type
  turns R8 on, so enabling minification before a release is now just that
  gradle block rather than that block plus a round of release-only crashes.
  The doc renders the same template, so the two cannot drift. Refreshable with
  `moarch update proguard` (new `android` group).

### Docs

- **`CHECKLIST_BEFORE_DEPLOYMENT.md` and `SECURITY_BEFORE_DEPLOYMENT.md`
  reconciled with what the scaffold actually does.** Both were generic
  checklists that asked you to do work `init` had already done. Items the
  scaffold handles now arrive ticked and name the file that handles them
  (`config/env/app_env.dart`, `TokenStorage`, `ValidationService`,
  `app_logger.dart`, the CI jobs), so the OWASP mapping stays complete but you
  can see at a glance what is left. Everything unticked is genuinely yours.
- Gaps the checklists implied were covered are now called out as gaps, with the
  exact steps: no `.env.example`, no `network_security_config.xml`, R8 rules
  written but not enabled, `build/debug-info/` never uploaded by the Android
  workflow, and `build_ipa.yml` archiving through `xcodebuild` without carrying
  the Dart obfuscation flags.
- Corrected content that no longer matched the generator: the `envied` example
  pointed at `lib/core/env/env.dart` and class `Env` (the scaffold generates
  `lib/config/env/app_env.dart` and `AppEnv`), the R8 block was Groovy
  `build.gradle` where the scaffold patches `build.gradle.kts`, and two code
  examples had Portuguese UI strings in an otherwise English doc.

## 3.1.1

### Features

- AppHeading

## 3.1.0

### Features

- **`moarch create flavors`** — sets a project up for `dev` / `staging` /
  `prod` flavors (or the names you pass) through
  [flutter_flavorizr](https://pub.dev/packages/flutter_flavorizr), configured
  so the project keeps **one `main.dart`** — yours, untouched. It writes a
  `flavorizr.yaml` whose `instructions` run only the native-side processors
  (`android:flavorizrGradle`, `android:buildGradle`, `android:androidManifest`,
  `ios:xcconfig`, `ios:plist`) plus `flutter:flavors`, and adds the dev
  dependency — so `dart run flutter_flavorizr` patches the native side and
  generates `lib/flavors.dart`, and nothing else. No per-flavor
  `main_<flavor>.dart` entry points. The Android application id and iOS bundle
  id are read from the project, non-production flavors get suffixed ids so the
  builds install side by side, and the flavored entries `init` already writes
  into `.vscode/launch.json` start working.
- **`moarch create model --from-json <file>`** — hands the command a sample of
  the payload the API actually returns, and the entity and model come out with
  real fields instead of TODOs: a complete `fromJson` / `toJson` keyed on the
  original JSON keys, `fromEntity` / `toEntity`, and `==` / `hashCode`.
  ISO-dated strings become `DateTime`, doubles parse through `num` so an int
  in the payload doesn't crash them, homogeneous lists keep their element
  type, snake_case keys become camelCase fields, and a top-level JSON list is
  sampled at its first element. A `null` in the sample can only type as
  `dynamic`, and is called out so you can tighten it by hand.

### Fixes

- The `.vscode/launch.json` template carried a trailing comma that strict
  JSONC parsers flag, introduced in 3.0.0 — removed, and the template tests
  brought back in line with the 3.0.0 template rewrite.
- `moarch init --dry-run` listed every file, including ones a real run would
  have skipped because they already exist. The preview now makes the same
  decision against the same disk as a real run.
- A failed scaffold's rollback removed the files it created but left their
  empty directory chains behind — the directories are now removed too
  (only ever ones the run itself created, and only when empty).
- `moarch update` failing partway through a refresh left the project half on
  the old templates and half on the new. The files already refreshed are now
  restored to what they held before.

### Meta

- **The changelog accumulates again.** Each release used to replace the whole
  file, so pub.dev only ever showed the latest entry — the full release
  history below was restored from git.
- `topics` and `issue_tracker` added to `pubspec.yaml`.
- CI now verifies `lib/src/version.dart` matches `pubspec.yaml`.
- `example/example.dart` rewritten to match the current CLI.

## 3.0.0

### Features

- comment reduction, and adjustments

## 2.9.4

### Features

- placeholder and other things

## 2.9.3

### Features

- fcm token

## 2.9.2

### Features

- app toast adjustment

## 2.9.1

### Features

- new widgets

## 2.9.0

### Features

- Firebase Auth is now a backend choice, not just a provider. Selecting it with
  the auth feature generates that feature against Firebase instead of REST:
  email/password, **Google sign-in**, password reset, account deletion, and a
  session restored from `authStateChanges()`. Same layers and provider names, no
  token storage, and Dio is no longer pulled in for it.
- `moarch create feature` follows the project's backend: in a Firestore project
  the datasource holds `_firestore` instead of `_dio`, with
  `fetchAll`/`fetchOne`/`watchAll`/`create`/`save`/`delete` over one collection
  and a `String` document id. With both backends installed, the layer checklist
  asks which one the feature talks to.
- `AppException` maps the Firebase failures an app actually hits: a
  `fromFirebaseAuthError` factory for the auth codes (`invalid-credential`,
  `email-already-in-use`, `weak-password`, `requires-recent-login`,
  `too-many-requests`…) and the Firestore codes (`permission-denied`,
  `unavailable`…) in `fromFirebaseError`. New `auth` and `cancelled` types, plus
  `AppException.cancelled()` for a dismissed sign-in sheet.
- New `core/network/safe_firebase_call.dart` — the Firebase counterpart of
  `safeApiCall`, for one-off calls and for streams.
- New `docs/FIREBASE_SETUP.md` covering the work that lives outside Dart:
  `flutterfire configure`, enabling the sign-in providers, the Android
  SHA-1/SHA-256 fingerprints, the iOS `GIDClientID` and `REVERSED_CLIENT_ID` URL
  scheme, the web client id, and a starting set of Firestore rules.
- `init` writes the two iOS Google sign-in keys into `Info.plist`, taking the
  real values from `GoogleService-Info.plist` when it is already there and
  leaving documented placeholders when it isn't. Existing URL types are kept.

### Fixes

- `main.dart` now calls `Firebase.initializeApp()` for Firestore and Firebase
  Auth, not only for Crashlytics — a project with either selected used to throw
  "No Firebase App '[DEFAULT]' has been created" on its first provider read.

### Doctor

- New checks for a half-wired Firebase project: missing `firebase_core` or
  `google_sign_in`, no `Firebase.initializeApp()` in `main.dart`, a missing
  `google-services.json` / `GoogleService-Info.plist`, and `Info.plist` still
  carrying the placeholder Google client ids — which `--fix` fills in from
  `GoogleService-Info.plist`.

## 2.8.1

### Features

- app async view supports stream and future

## 2.8.0

### Features

- **`moarch update` now refreshes everything the CLI generates, not just the
  widget kit.** The gap it closed for widgets was the same gap `core/`,
  `config/`, the auth feature, the docs and the workflows had all along: a
  project scaffolded two versions ago still carries the old
  `validation_service.dart`, and nothing told you which improvements you were
  missing or which changes were your own.
    - **Every file is addressable on its own** — `moarch update validation`,
      `moarch update extensions`, `moarch update theme`, `moarch update logger`.
      With no arguments the whole project is considered, exactly as before.
    - **Or by group**, when a whole area has drifted: `widgets`, `core`,
      `network`, `security`, `services`, `config`, `auth`, `docs`, `workflows`,
      `project`, `ios`. They combine freely —
      `moarch update security docs extensions`.
    - `moarch update --list` prints every name and group with the file it maps
      to, so the slugs don't have to be guessed.
    - **Templates that vary are rebuilt against the project they land in**, not
      against a default: `app_logger.dart` keeps its Crashlytics branch,
      `main.dart` keeps the router, localization and notification services the
      project actually has, `app_exception.dart` keeps its Dio and Firebase
      mappings, and `build_ipa.yml` keeps its Firebase steps. The options are
      read back off the generated files and `pubspec.yaml` — the record that
      stays true as the project is edited.
    - **It refreshes, it never scaffolds.** A file the project declined at
      `init` is not missing, so naming it does nothing rather than generating
      it. `moarch update biometric` in a project without biometrics is a no-op.
    - The three buckets are unchanged, and now apply to all of it: untouched
      files refresh silently, edited ones are listed and diffed and never
      written without `--force`.

### Improvements

- **`moarch init` now records every file it writes in `.moarch.yaml`**, where it
  previously recorded only the widgets. That record is the whole basis for
  telling an untouched generated file from one you edited — without it the rest
  of the scaffold could only ever be reported as _needs review_.
    - A project scaffolded before 2.8.0 has no record of its non-widget files,
      so the first `moarch update` lists them as needing review even where they
      are untouched. Refreshing or confirming them re-records them, and
      subsequent runs are exact. That is the safe direction: nothing is
      overwritten on the strength of a guess.
- `.fvmrc` and `flutter_native_splash.yaml` are generated from `DevTemplates`
  rather than from literals inside the init command, so what `init` writes and
  what `update` compares against cannot drift apart.

## 2.7.1

### Features

- `AppAudioPlayer` (`moarch create widget audio-player`) — an audio player over
  [just_audio](https://pub.dev/packages/just_audio) that a screen configures
  rather than wires. It owns the `AudioPlayer`, loads the source and disposes
  both. One `AppAudioSource` covers url, asset and file.
    - **Every part is a switch**, so the same widget is a podcast screen and a
      voice-note bubble: `showControls`, `showSkip`, `showProgress`, `allowScrub`,
      `showTimes`, `showRemaining` and `showSpeed` are independent, and
      `AppAudioPlayerStyle.compact` is the one-row arrangement.
    - The skip buttons take **durations, not a fixed 15/30** — the number is drawn
      inside the arrow, so any interval works without an icon per value.
    - Buffered progress rides in the bar's secondary track; a scrub is not dragged
      back by the position stream mid-drag; a finished clip restarts on the next
      tap rather than sitting at the end; and `onCompleted` fires once per
      play-through rather than on every frame the player sits in `completed`.
- `AppDragSection` (`moarch create widget drag-section`) — a section whose
  children drag into a new order, vertical or horizontal, with no dependency.
    - It **reports the move rather than owning the list**, so the order can live
      in a notifier, in storage or on a server without the widget holding a
      second copy of it. `AppDragSection.reorder` does the remove-and-insert.
    - Each item declares its own size — `AppDragSize.small/medium/large` off a
      shared `AppDragSizes`, or an exact `extent` — and whether it can be moved.
    - **A pinned item is a wall**, not merely un-draggable: it carries no drag
      listener at all, and nothing can be dropped past it, so an "add" tile keeps
      the last slot however the rest are shuffled.
    - `onReorder` arrives already corrected for the `ReorderableListView`
      off-by-one and for any pinned item in the way.
    - A long press starts the drag, because an immediate listener over the whole
      item fights the scroll; `AppDragTrigger.handle` puts a grip on the trailing
      edge instead.
- `AppTable` (`moarch create widget table`) — rows and columns sized for a
  phone, with no dependency.
    - Columns are fixed (`width`) or flexible (`flex`), and a flexible one never
      squeezes below its `minWidth`. Past the point where the minimums no longer
      fit, the table **pans sideways** rather than crushing the columns.
    - `AppTableColumn.numeric` right-aligns and switches on tabular figures.
    - Rows take `onTap`, `selected` and a colour of their own; `striped`,
      `showRowDividers`, `showColumnDividers`, `showBorder` and `density` decide
      the rest. Cells are strings, or `widgets` for a chip or an avatar.
    - It deliberately **owns no vertical scroll** — a table that scrolls
      vertically cannot sit in a page that also does. Put it in
      `AppSingleScrollView` or a `ListView`.
- `AppCountryPicker` (`moarch create widget country-picker`) — the 238-country
  `AppCountry` table as a field of its own, validating like the rest of the
  family, or as `AppCountryPicker.show(context)` from anywhere that is not a
  form.
    - It hands back the whole `AppCountry` rather than a code, since the caller
      usually wants the dial code or the flag too. `display` picks what the closed
      field reads as, and `countries` narrows the list.

### Improvements

- **The country sheet is configured in one place.** `AppPhoneInput` carried its
  own `SearchPickerSheet` setup — the flag leading each row, the calling code
  trailing it, the ranked search that makes `PT` find Portugal rather than the
  first name containing those letters. That configuration now lives in
  `AppCountryPicker.show`, and the phone field opens it, so a standalone country
  field and a phone prefix cannot drift apart. `phone-input` gains
  `country-picker` as a dependency; the search sheet still arrives with it.

## 2.7.0

### Features

- `AppAudioPlayer` (`moarch create widget audio-player`) — an audio player over
  [just_audio](https://pub.dev/packages/just_audio) that a screen configures
  rather than wires. It owns the `AudioPlayer`, loads the source and disposes
  both. One `AppAudioSource` covers url, asset and file.
    - **Every part is a switch**, so the same widget is a podcast screen and a
      voice-note bubble: `showControls`, `showSkip`, `showProgress`, `allowScrub`,
      `showTimes`, `showRemaining` and `showSpeed` are independent, and
      `AppAudioPlayerStyle.compact` is the one-row arrangement.
    - The skip buttons take **durations, not a fixed 15/30** — the number is drawn
      inside the arrow, so any interval works without an icon per value.
    - Buffered progress rides in the bar's secondary track; a scrub is not dragged
      back by the position stream mid-drag; a finished clip restarts on the next
      tap rather than sitting at the end; and `onCompleted` fires once per
      play-through rather than on every frame the player sits in `completed`.
- `AppDragSection` (`moarch create widget drag-section`) — a section whose
  children drag into a new order, vertical or horizontal, with no dependency.
    - It **reports the move rather than owning the list**, so the order can live
      in a notifier, in storage or on a server without the widget holding a
      second copy of it. `AppDragSection.reorder` does the remove-and-insert.
    - Each item declares its own size — `AppDragSize.small/medium/large` off a
      shared `AppDragSizes`, or an exact `extent` — and whether it can be moved.
    - **A pinned item is a wall**, not merely un-draggable: it carries no drag
      listener at all, and nothing can be dropped past it, so an "add" tile keeps
      the last slot however the rest are shuffled.
    - `onReorder` arrives already corrected for the `ReorderableListView`
      off-by-one and for any pinned item in the way.
    - A long press starts the drag, because an immediate listener over the whole
      item fights the scroll; `AppDragTrigger.handle` puts a grip on the trailing
      edge instead.
- `AppTable` (`moarch create widget table`) — rows and columns sized for a
  phone, with no dependency.
    - Columns are fixed (`width`) or flexible (`flex`), and a flexible one never
      squeezes below its `minWidth`. Past the point where the minimums no longer
      fit, the table **pans sideways** rather than crushing the columns.
    - `AppTableColumn.numeric` right-aligns and switches on tabular figures.
    - Rows take `onTap`, `selected` and a colour of their own; `striped`,
      `showRowDividers`, `showColumnDividers`, `showBorder` and `density` decide
      the rest. Cells are strings, or `widgets` for a chip or an avatar.
    - It deliberately **owns no vertical scroll** — a table that scrolls
      vertically cannot sit in a page that also does. Put it in
      `AppSingleScrollView` or a `ListView`.
- `AppCountryPicker` (`moarch create widget country-picker`) — the 238-country
  `AppCountry` table as a field of its own, validating like the rest of the
  family, or as `AppCountryPicker.show(context)` from anywhere that is not a
  form.
    - It hands back the whole `AppCountry` rather than a code, since the caller
      usually wants the dial code or the flag too. `display` picks what the closed
      field reads as, and `countries` narrows the list.

### Improvements

- **The country sheet is configured in one place.** `AppPhoneInput` carried its
  own `SearchPickerSheet` setup — the flag leading each row, the calling code
  trailing it, the ranked search that makes `PT` find Portugal rather than the
  first name containing those letters. That configuration now lives in
  `AppCountryPicker.show`, and the phone field opens it, so a standalone country
  field and a phone prefix cannot drift apart. `phone-input` gains
  `country-picker` as a dependency; the search sheet still arrives with it.

## 2.6.0

### Features

- `AppCalendar` (`moarch create widget calendar`) — the inline month grid, for
  when the month itself is the content rather than one answer in a form.
  `AppDateInput` still opens the platform picker; this is its sibling for
  agendas, booking screens and streaks. A wrapper over
  [table_calendar](https://pub.dev/packages/table_calendar) that keeps its
  parameters out of your screens: colors come from `AppInputVariant` like the
  rest of the family, and the package is added to `pubspec.yaml` for you.
    - `events` is **re-keyed to the day** each entry falls on. Two `DateTime`s in
      one day are not equal, which is the usual reason a marker never appears —
      so you can pass the instants your data already carries, and two
      appointments at 09:00 and 14:00 count as two dots on one day rather than
      missing the grid.
    - `onMonthChanged` reports the month's own bounds, not the six weeks drawn
      around it — the range to fetch events for. For the two-week and week
      formats it reports their own span.
    - `canChangeFormat` offers the month/2-week/week toggle, and only then is a
      vertical swipe live; without it a swipe means one thing.
    - No `onSelected` makes it a read-only display, and `selectableDay` greys out
      the days that refuse a tap.
    - It lives in its own `lib/shared/widgets/calendar/` folder rather than
      alongside the fields.
- `AppActionSheet` (`moarch create widget action-sheet`) — the sheet behind a
  three-dot button or a long press. Material rows on Android and the iOS
  grouped cards elsewhere, off the same platform split `AppDateInput` uses for
  its pickers; either shape can be forced.
    - Rows resolve to a value, so `show<T>` hands back what was picked and `null`
      when it was dismissed — one honest "the user backed out" branch.
    - A row's `onTap` runs **after** the sheet has closed, rather than while it
      is closing, where a handler that pushes a route fights the navigator for
      it.
    - `AppSheetAction.destructive` draws in the theme's error color. It confirms
      nothing on its own — pair it with `AppConfirmDialog` when the answer should
      be deliberate.
      `AppDialogs` and `AppBottomModals`, so it costs the project no GoRouter.

### Fixes

- **`moarch create model --empty` generated a factory that could not compile.**
  It patches `<model>_entity.dart`, whose class is `<Model>Entity`, but named the
  factory after the model alone — `factory LoginResponse.empty() =>
LoginResponse(...)` inside `class LoginResponseEntity`. The guard that was
  meant to stop a second run looked for that same wrong name, so it never
  matched and every re-run stacked another broken factory into the file.
- **A field whose type carries a comma was silently dropped** from `.empty()`
  and from `copyWith`. The type was matched with a character class holding
  neither a comma nor a space, so `Map<String, dynamic> meta;` was not a field
  as far as the parser was concerned — and the factory it built came out missing
  a required argument. Types are now read up to the last identifier on the line
  and then validated, which also ends the false positives that class allowed:
  `return value;` in a method body was being read as a field named `value` of
  type `return`, and `String get title;` as a field named `title`.
- **An entity file declaring a second class had the two spliced together.** The
  parser took a class name and ignored it, reading every field in the file, so
  `AddressEntity`'s fields turned up in `UserEntity`'s `copyWith`. It now scopes
  to the named class's body — and so does the injection: `create entity-copys`
  appended `copyWith` and the `==` / `hashCode` pair at the file's _last_ closing
  brace, landing them on whichever class was written last, after stripping the
  existing equality members from every class in the file.
- **`create empty-factories` reported replacements it had not made.** Its
  pattern only matches an arrow-bodied `.empty()`, so a hand-written block-bodied
  one fell through `replaceFirst` unchanged while the log claimed it had been
  replaced. It now leaves that factory alone and says so, and a factory already
  matching what would be written is reported as skipped — which is what the
  `Skipped :` line in the summary always claimed to count and never did.

## 2.5.4

### Features

- logger update

## 2.5.3

### Features

- btn fix

## 2.5.2

### Features

- bottom nav upgrade

## 2.5.1

### Features

- `AppAsyncView` (`moarch create widget async-view`, generated by `init`) — takes
  one `AsyncValue` and draws the four states it can be in: a shimmered shape
  while the first load runs, `ErrorView` with a retry, `EmptyView` when the
  screen says its data counts as empty, and your body when there is something to
  show. A reload over existing data leaves that data on screen rather than
  replacing a list mid-read with a spinner, and an error carrying no message of
  its own shows no detail instead of a stringified exception.
- `ref.listenAction(...)` (`moarch create widget action-listener`, generated by
  `init`) — surfaces the one-shot `error` / `success` fields a generated state
  already carries as an `AppToast`. Pass `onError` / `onSuccess` to navigate or
  log instead; providing one replaces the toast for that outcome rather than
  adding to it, and a single action only ever reports one of the two.
- **The generated feature view is built on both.** `moarch create feature` used
  to write a `.when(...)` mapping by hand and leave `// SHOW UI ERROR` and
  `// SHOW UI SUCCESS` as comments in every feature. It now wires the two
  widgets up, passes its own body as the skeleton shape, and offers the retry
  `ErrorView` draws a button for. It also writes both widgets if the project
  predates them, so the view it generates always compiles.
- `AppMultiSelectInput` (`moarch create widget multi-select`) —
  `AppDropdownInput`'s plural: the same id/label entity list, any number
  selected, ticked in the search sheet with a per-row checkbox and a Done
  button. Shows its picks as removable chips, as labels, or as "3 selected";
  enforces `required`, `minSelected` and `maxSelected`, and stops the unticked
  rows at the ceiling rather than letting the form refuse the pick afterwards.
- `SearchPickerSheet.showMulti(...)` — the multi-select half of the sheet the
  dropdown and the country picker already open. It works on its own copy of the
  selection, so a dismissed sheet changes nothing and an empty result is a
  deliberate "none of them".
- `AppDateRangeInput` (`moarch create widget date-range-input`) — a read-only
  field holding a start and an end date, with a `maxDays` rule the picker itself
  cannot express. It holds a `DateTimeRange` rather than the text of one.
- `AppFilePickerField` (`moarch create widget file-input`) — an attachment
  field: an area that opens whichever picker the app already uses, and a row per
  file with a thumbnail, a readable size and a remove button. It imports no
  picker package, so it costs the project no dependency it had not already
  chosen.
- `AppRating` (`moarch create widget rating`) — stars both ways round: tappable
  with `onChanged`, a read-only score without it. Halves come from tapping the
  left half of a star, and a display-only rating stays out of `Form.validate()`.
- `AppTabs` / `AppTabBar` (`moarch create widget tabs`) — `AppTabs` owns the
  controller and puts the views under the bar, replacing it when the tab count
  changes; `AppTabBar` is the `PreferredSizeWidget` half that drops into
  `AppAppBar`'s `bottom` slot. Underline or pill indicator.
- `AppDrawer` (`moarch create widget drawer`) — the side menu, reading
  `AppBottomNav`'s destination list, with header and footer slots. It closes
  itself after a pick, and does nothing when the same widget is pinned beside
  the content instead.
- `AppNavRail` and `AppAdaptiveNav` (`moarch create widget nav-rail`) — the
  vertical navigation a tablet shows instead of a bottom bar, and the scaffold
  that picks between them off the 600dp short-side breakpoint. All three nav
  widgets read one `AppNavDestination` list.
- `AppFab` (`moarch create widget fab`) — the screen's floating action,
  circular or extended off one parameter, wearing `AppButtonVariant` /
  `AppButtonType` rather than a vocabulary of its own. `isLoading` swaps the
  icon for a spinner without resizing the button, and `heroTag` is exposed for
  the two-FABs-on-one-screen case.
- `AppTimeline` (`moarch create widget timeline`) — a vertical sequence of
  events joined by a connector, with done/current/pending/failed nodes.
  `AppTimeline.entryBuilder` hands you one row for a lazy list.
- `AppCarousel` (`moarch create widget carousel`) — swipeable pages with
  stretching dots, optional peek and auto-advance. The timer stops for good on
  the first swipe and never starts when the platform asks for reduced motion;
  `AppCarouselDots` is usable on its own.

### Fixes

- **`moarch init` never wrote its own `lib/main.dart`.** `flutter create` leaves
  one behind and generated files are never clobbered, so on the documented quick
  start (`flutter create` → `moarch init`) the counter demo survived and the
  scaffold's main.dart — the one that installs `ProviderScope` and initialises
  the selected services — was silently skipped. Every scaffolded app was missing
  its provider root. The counter demo is now replaced, matched on the two
  private names only that template declares; a main.dart you wrote is still left
  alone, and init says so instead of passing over it in silence. The counter
  `widget_test.dart` that pumped it is replaced on the same terms, so
  `flutter test` passes on a fresh project.
- **`file_picker` resolved to 3.0.4** (2021) whenever the media service was
  selected, and 3.0.4 predates AGP's `namespace` requirement — so the Android
  build failed with "Namespace not specified" before the app could run. The
  entry was unversioned, and pub is free to resolve _backwards_: `file_picker`
  11 wants `win32 ^5`, `flutter_secure_storage_windows` wants `win32 ^6`, and
  walking `file_picker` back to 3.0.4 settled that Windows-only conflict. It now
  carries a `^11.0.0` floor, and `MediaService` calls the static
  `FilePicker.pickFiles` that version moved to.
- Three widgets used null-aware elements (`?header`), which need the _project's_
  pubspec to ask for Dart 3.8+ — not merely a recent SDK to be installed — so
  they failed to compile in a project scaffolded a while ago. Rewritten to
  constructs with no language-version floor, and a test now fails if a template
  reaches for one again.

### Improvements

- **`AppToast` was redrawn.** It was a grey `surfaceContainerHighest` bar with a
  4px accent stripe and an icon beside it — a Material 2 snackbar with a
  decoration. It is now a card: a surface tinted 7% with the status color, a
  status-colored outline, a soft shadow, and the icon in a tonal chip matching
  `AppLeadingIcon`'s. The outline is what the old one could not have — a
  `SnackBar` takes a color and a shape but not a border — so the toast now draws
  its own card inside a transparent, unelevated SnackBar.
  It also gains a `title` over the detail line, an optional close button, a
  `warning` / `info` helper to go with `success` / `error`, `AppToast.dismiss`,
  a 480px ceiling so it stays a card rather than a banner on a tablet, and
  sideways swipe-to-dismiss. In dark themes it now sits on
  `surfaceContainerHighest` — an overlay has to be lighter than the page it
  covers, and the old bar was darker than the content behind it.
- `AppButton`'s `hint` moved inside the button, centered under the label, in the
  button's own foreground color; the button grows to fit it. It used to be a
  left-aligned line floating above the button, which read as a caption for
  whatever was above it rather than as part of the action.
- The design-system preview covers `AppPhoneInput` and `AppAsyncView` — the
  phone field has been in the kit since 2.4.0 without a preview, and the async
  view's four states are steppable in it. A new test fails if a widget joins the
  catalog without either a preview section or an explicit, reasoned exemption,
  so the screen can no longer fall behind the kit unnoticed.
- `moarch create feature` records what it writes into `shared/widgets/` in
  `.moarch.yaml`, so `moarch update` can tell those files apart from ones you
  have since edited.

## 2.5.0

### Features

- `AppAsyncView` (`moarch create widget async-view`, generated by `init`) — takes
  one `AsyncValue` and draws the four states it can be in: a shimmered shape
  while the first load runs, `ErrorView` with a retry, `EmptyView` when the
  screen says its data counts as empty, and your body when there is something to
  show. A reload over existing data leaves that data on screen rather than
  replacing a list mid-read with a spinner, and an error carrying no message of
  its own shows no detail instead of a stringified exception.
- `ref.listenAction(...)` (`moarch create widget action-listener`, generated by
  `init`) — surfaces the one-shot `error` / `success` fields a generated state
  already carries as an `AppToast`. Pass `onError` / `onSuccess` to navigate or
  log instead; providing one replaces the toast for that outcome rather than
  adding to it, and a single action only ever reports one of the two.
- **The generated feature view is built on both.** `moarch create feature` used
  to write a `.when(...)` mapping by hand and leave `// SHOW UI ERROR` and
  `// SHOW UI SUCCESS` as comments in every feature. It now wires the two
  widgets up, passes its own body as the skeleton shape, and offers the retry
  `ErrorView` draws a button for. It also writes both widgets if the project
  predates them, so the view it generates always compiles.
- `AppMultiSelectInput` (`moarch create widget multi-select`) —
  `AppDropdownInput`'s plural: the same id/label entity list, any number
  selected, ticked in the search sheet with a per-row checkbox and a Done
  button. Shows its picks as removable chips, as labels, or as "3 selected";
  enforces `required`, `minSelected` and `maxSelected`, and stops the unticked
  rows at the ceiling rather than letting the form refuse the pick afterwards.
- `SearchPickerSheet.showMulti(...)` — the multi-select half of the sheet the
  dropdown and the country picker already open. It works on its own copy of the
  selection, so a dismissed sheet changes nothing and an empty result is a
  deliberate "none of them".
- `AppDateRangeInput` (`moarch create widget date-range-input`) — a read-only
  field holding a start and an end date, with a `maxDays` rule the picker itself
  cannot express. It holds a `DateTimeRange` rather than the text of one.
- `AppFilePickerField` (`moarch create widget file-input`) — an attachment
  field: an area that opens whichever picker the app already uses, and a row per
  file with a thumbnail, a readable size and a remove button. It imports no
  picker package, so it costs the project no dependency it had not already
  chosen.
- `AppRating` (`moarch create widget rating`) — stars both ways round: tappable
  with `onChanged`, a read-only score without it. Halves come from tapping the
  left half of a star, and a display-only rating stays out of `Form.validate()`.
- `AppTabs` / `AppTabBar` (`moarch create widget tabs`) — `AppTabs` owns the
  controller and puts the views under the bar, replacing it when the tab count
  changes; `AppTabBar` is the `PreferredSizeWidget` half that drops into
  `AppAppBar`'s `bottom` slot. Underline or pill indicator.
- `AppDrawer` (`moarch create widget drawer`) — the side menu, reading
  `AppBottomNav`'s destination list, with header and footer slots. It closes
  itself after a pick, and does nothing when the same widget is pinned beside
  the content instead.
- `AppNavRail` and `AppAdaptiveNav` (`moarch create widget nav-rail`) — the
  vertical navigation a tablet shows instead of a bottom bar, and the scaffold
  that picks between them off the 600dp short-side breakpoint. All three nav
  widgets read one `AppNavDestination` list.
- `AppFab` (`moarch create widget fab`) — the screen's floating action,
  circular or extended off one parameter, wearing `AppButtonVariant` /
  `AppButtonType` rather than a vocabulary of its own. `isLoading` swaps the
  icon for a spinner without resizing the button, and `heroTag` is exposed for
  the two-FABs-on-one-screen case.
- `AppTimeline` (`moarch create widget timeline`) — a vertical sequence of
  events joined by a connector, with done/current/pending/failed nodes.
  `AppTimeline.entryBuilder` hands you one row for a lazy list.
- `AppCarousel` (`moarch create widget carousel`) — swipeable pages with
  stretching dots, optional peek and auto-advance. The timer stops for good on
  the first swipe and never starts when the platform asks for reduced motion;
  `AppCarouselDots` is usable on its own.

### Improvements

- The design-system preview covers `AppPhoneInput` and `AppAsyncView` — the
  phone field has been in the kit since 2.4.0 without a preview, and the async
  view's four states are steppable in it. A new test fails if a widget joins the
  catalog without either a preview section or an explicit, reasoned exemption,
  so the screen can no longer fall behind the kit unnoticed.
- `moarch create feature` records what it writes into `shared/widgets/` in
  `.moarch.yaml`, so `moarch update` can tell those files apart from ones you
  have since edited.

## 2.4.0

### Features

- `AppPhoneInput` (`moarch create widget phone-input`) — a phone field that
  masks what is typed for the country it is set to, with a searchable country
  picker in its prefix. The field holds only the national number, so the
  calling code cannot be typed twice or deleted; read the joined-up value from
  `AppPhoneNumber.e164`. Changing country re-masks the existing digits rather
  than clearing them.
- `AppCountry` (`moarch create widget country`) — a table of 238 countries with
  ISO code, calling code and every mask their numbering plan allows. Plans with
  more than one shape are kept as a list, so the mask widens as the number grows
  (Hungary 8–9 digits, Germany 10–13), and validation holds a number to those
  exact lengths instead of a 7-to-15 range. Flags are derived from the ISO code,
  so no assets ship with it.
- `SearchPickerSheet` (`moarch create widget search-sheet`) — a bottom sheet
  that picks one row out of a long list, with a search field above it. Opens
  scrolled to the current selection.
- `AppDropdownInput` — swaps the menu for that sheet once the list passes
  `AppInputConfig.searchableThreshold` (30), which `searchable: true`/`false`
  overrules per field. Both forms now validate: `required: true` is enforced by
  `Form.validate()` rather than only marking the label, and `validator` /
  `autovalidateMode` work as they do on `AppInput`. Also gains `onSelected`
  (the picked entity, not just its id), `onCleared` (which puts a clear button
  in the field), and the sheet's `leadingOf`, `trailingLabelOf`, `filter` and
  `emptyLabel`.
- `moarch update` — refreshes generated UI-kit widgets against the current
  templates. Files you never touched are refreshed automatically; files you
  edited are listed, diffed and left alone unless you pass `--force`.
- `.moarch.yaml` — a manifest written by `init` and `create widget` recording
  the moarch version, the selected stack and a hash of every generated file.
  It is what lets `update` tell an untouched file from an edited one.
- `moarch doctor --fix` — applies the fixes that don't need a decision.

### Fixes

- `AppDateInput` / `AppTimeInput` showed nothing without a caller-supplied
  controller: every value, `initialValue` and each picked one alike, was written
  only to `widget.controller?.text`. They now own a controller when none is
  passed (and dispose it), so the simplest possible usage displays its value.
  A controller that already holds text is no longer overwritten by
  `initialValue` either — the caller's value wins, as it does on `AppInput`.
- `required: true` on `AppDateInput` and `AppTimeInput` only drew an asterisk;
  `Form.validate()` passed an empty field. Both now validate, and take a
  `validator` / `autovalidateMode` like the rest of the family.
- `AppLoadingActionOverlay` started its message timers only on a false-to-true
  change, so a screen that mounted with a request already in flight showed a
  bare spinner forever. They now start in `initState` too.
- `AppSegmented` and `AppChoiceChip` drew their selected foreground in
  `colorScheme.surface`, which is only the right answer in a light theme. Both
  now use the new `AppInputStyle.onAccentOf`, which `AppCheckbox` and
  `AppSwitch` share.

### Improvements

- Selection controls validate. `AppCheckboxLabel(required: true)` is the
  "accept the terms" checkbox a `Form` can enforce, and
  `AppRadioGroup(required: true)` refuses to validate until one option is
  chosen. Both render the error under the control through the new
  `SelectionFormField`, which is exposed for wrapping any control of your own.
- `AppSegmented` and `AppRadioGroup` assert that the current selection is
  actually one of the options, instead of silently rendering with nothing
  highlighted.
- `AppCheckboxLabel`, `AppRadioGroup`, `AppSegmented` and `AppChoiceChip` all
  take a null callback to disable themselves, matching `AppCheckbox`,
  `AppSwitch`, `AppSlider` and `AppStepper`. `AppDateInput` and `AppTimeInput`
  gain `enabled` alongside their existing `readOnly`.
- `AppStepper`'s − and + carry tooltips and semantics, and meet the 48px
  minimum tap target.

- `moarch doctor` now checks what the scaffold actually depends on: whether
  `build_runner` has generated `app_env.g.dart`, whether both localization
  approaches ended up installed, whether every generated widget's
  dependencies and pub packages are present, and whether router-dependent
  widgets have a router. Findings carry hints, and say which are fixable.

## 2.3.0

### Features

- `AppPhoneInput` (`moarch create widget phone-input`) — a phone field that
  masks what is typed for the country it is set to, with a searchable country
  picker in its prefix. The field holds only the national number, so the
  calling code cannot be typed twice or deleted; read the joined-up value from
  `AppPhoneNumber.e164`. Changing country re-masks the existing digits rather
  than clearing them.
- `AppCountry` (`moarch create widget country`) — a table of 238 countries with
  ISO code, calling code and every mask their numbering plan allows. Plans with
  more than one shape are kept as a list, so the mask widens as the number grows
  (Hungary 8–9 digits, Germany 10–13), and validation holds a number to those
  exact lengths instead of a 7-to-15 range. Flags are derived from the ISO code,
  so no assets ship with it.
- `SearchPickerSheet` (`moarch create widget search-sheet`) — a bottom sheet
  that picks one row out of a long list, with a search field above it. Opens
  scrolled to the current selection.
- `AppDropdownInput` — swaps the menu for that sheet once the list passes
  `AppInputConfig.searchableThreshold` (30), which `searchable: true`/`false`
  overrules per field. Both forms now validate: `required: true` is enforced by
  `Form.validate()` rather than only marking the label, and `validator` /
  `autovalidateMode` work as they do on `AppInput`. Also gains `onSelected`
  (the picked entity, not just its id), `onCleared` (which puts a clear button
  in the field), and the sheet's `leadingOf`, `trailingLabelOf`, `filter` and
  `emptyLabel`.
- `moarch update` — refreshes generated UI-kit widgets against the current
  templates. Files you never touched are refreshed automatically; files you
  edited are listed, diffed and left alone unless you pass `--force`.
- `.moarch.yaml` — a manifest written by `init` and `create widget` recording
  the moarch version, the selected stack and a hash of every generated file.
  It is what lets `update` tell an untouched file from an edited one.
- `moarch doctor --fix` — applies the fixes that don't need a decision.

### Fixes

- `AppDateInput` / `AppTimeInput` showed nothing without a caller-supplied
  controller: every value, `initialValue` and each picked one alike, was written
  only to `widget.controller?.text`. They now own a controller when none is
  passed (and dispose it), so the simplest possible usage displays its value.
  A controller that already holds text is no longer overwritten by
  `initialValue` either — the caller's value wins, as it does on `AppInput`.
- `required: true` on `AppDateInput` and `AppTimeInput` only drew an asterisk;
  `Form.validate()` passed an empty field. Both now validate, and take a
  `validator` / `autovalidateMode` like the rest of the family.
- `AppLoadingActionOverlay` started its message timers only on a false-to-true
  change, so a screen that mounted with a request already in flight showed a
  bare spinner forever. They now start in `initState` too.
- `AppSegmented` and `AppChoiceChip` drew their selected foreground in
  `colorScheme.surface`, which is only the right answer in a light theme. Both
  now use the new `AppInputStyle.onAccentOf`, which `AppCheckbox` and
  `AppSwitch` share.

### Improvements

- Selection controls validate. `AppCheckboxLabel(required: true)` is the
  "accept the terms" checkbox a `Form` can enforce, and
  `AppRadioGroup(required: true)` refuses to validate until one option is
  chosen. Both render the error under the control through the new
  `SelectionFormField`, which is exposed for wrapping any control of your own.
- `AppSegmented` and `AppRadioGroup` assert that the current selection is
  actually one of the options, instead of silently rendering with nothing
  highlighted.
- `AppCheckboxLabel`, `AppRadioGroup`, `AppSegmented` and `AppChoiceChip` all
  take a null callback to disable themselves, matching `AppCheckbox`,
  `AppSwitch`, `AppSlider` and `AppStepper`. `AppDateInput` and `AppTimeInput`
  gain `enabled` alongside their existing `readOnly`.
- `AppStepper`'s − and + carry tooltips and semantics, and meet the 48px
  minimum tap target.

- `moarch doctor` now checks what the scaffold actually depends on: whether
  `build_runner` has generated `app_env.g.dart`, whether both localization
  approaches ended up installed, whether every generated widget's
  dependencies and pub packages are present, and whether router-dependent
  widgets have a router. Findings carry hints, and say which are fixable.

## 2.2.2

### Features

- widget adjustments

## 2.2.1

### Features

- input config

## 2.2.0

### Features

- input formatters, extensions, validation service refactor

## 2.1.1

### Features

- added return on listen if loading

## 2.1.0

### Features

- added return on listen if loading

## 2.0.3

### Features

- widget catalog adjustment

## 2.0.2

### Features

- widget catalog

## 2.0.1

### Features

- bug fixes

## 2.0.0

### Features

- UI kit, UX improvements, app theme improvements

## 1.8.10

### Features

- biometric service

## 1.8.9

### Features

- checkbox, confirmDialog

## 1.8.8

### Features

- button style

## 1.8.7

### Features

- override in entity for ==

## 1.8.6

### Features

- input size and textAlign

## 1.8.5

### Features

- input type and variant

## 1.8.4

### Features

- notifications tap handling reaches flutter

## 1.8.3

### Features

- copy with for entitys

## 1.8.2

### Features

- added splash for loading

## 1.8.1

### Features

- added flags for datasource

## 1.8.0

### Features

- deps for gradle and other fixes

## 1.7.11

### Features

- main file fix

## 1.7.10

### Features

- Podfile

## 1.7.9

### Features

- easy_localization option (mutually exclusive with flutter_localizations)
- ios/Runner/Info.plist auto-patched: CFBundleLocalizations for localization
  options, camera/photo library/microphone usage descriptions for the media
  service, LSApplicationQueriesSchemes for the URL launcher, and
  UIBackgroundModes (fetch, remote-notification) for Firebase push
  (existing keys are never overwritten; rolled back on failure)
- ios/Runner/AppDelegate.swift auto-patched: UNUserNotificationCenter
  delegate wiring for the local notifications service (skipped when already
  present or customized; rolled back on failure)
- Firebase push generates Runner.entitlements + RunnerProfile.entitlements
  (aps-environment), and the build_ipa workflow signs the archive with them
- any Firebase option generates add_files_to_xcode.rb at the project root;
  build_ipa registers GoogleService-Info.plist in the Xcode project before
  compiling
- docs templates rewritten/corrected: GENERATE_JKS_FILE and
  STEPS_FOR_WORKFLOW are proper markdown (kts imports, secrets table, FCM
  push steps); security checklist pinning + logger examples fixed

## 1.7.8

### Features

- easy_localization option (mutually exclusive with flutter_localizations)

## 1.7.7

### Fixes

- firebase notifications

## 1.7.6

### Fixes

- notifier action

## 1.7.5

### Fixes

- ACESSABILITY FIXES

## 1.7.4

### Fixes

- WORFLOW ADJUSTMENTS

## 1.7.3

### Fixes

- WORFLOW ADJUSTMENT

## 1.7.2

### Fixes

- ADJUSTMENTS

## 1.7.1

### Fixes

- APP IMAGE ADJUSTMENT

## 1.7.0

### Fixes

- ADJUSTMENTS AND BUG FIXES

## 1.6.9

### Fixes

- FIXES

## 1.6.8

### Fixes

- Deploy workflow fix

## 1.6.7

### Fixes

- Router fixes

## 1.6.6

### Fixes

- Parent Provider

## 1.6.5

### Fixed

Found by actually running `moarch init --all` + `moarch create feature --all` against a real `flutter create` project and checking `flutter pub get` / `flutter analyze` — several of these meant the documented quick-start flow didn't compile out of the box.

- **`PubspecUtils._ensureSection` corrupted `pubspec.yaml`.** It misread the nested `sdk: flutter` line under `flutter:` (present in every `flutter create` project) as the end of the `dependencies:` section, so all new dependencies were inserted in the wrong place and produced a duplicate YAML key that made `flutter pub get` fail outright.
- Generated `app_router.dart` referenced an undefined `authNotifierProvider` and `AppRoutes.login` (which is commented out by default) — a fresh `moarch init --all` project never compiled. The auth-guard redirect is now documented as an opt-in commented example instead of active code.
- Generated `dio_client.dart` referenced `AppEnv.prodBaseUrl` / `AppEnv.devBaseUrl`, which don't exist on the generated `AppEnv` (only `baseUrl` does).
- Generated `safe_api_call.dart` had a stray `~` character right after the opening string literal, which was a syntax error.
- Generated `connectivity_service.dart` imported a garbled path (`core/utils/appappLogger.iger.dart`) and called an undefined top-level `log()` instead of `appLogger`.
- Generated `media_service.dart` called `FilePicker.pickFiles(...)` statically; `pickFiles` is an instance method on `FilePicker.platform`.
- Generated use case (`get_<name>.dart`) imported a `core/usecases/usecase.dart` base class that is never generated anywhere, and its import path to `repository_impl.dart` had one extra `../`. Use cases are now self-contained (no missing base class) with corrected import depth.
- Generated repository interface/impl never declared the `getAll()` method that the generated use case called against it.
- Generated notifier (`<name>_notifier.dart`) only imported the repository provider when "Use Cases" was _not_ selected, so `authRepositoryProvider` was undefined whenever use cases were included (the notifier's `_repo` getter needs it either way).
- Generated `<name>_remote_datasource.dart` called `safeApiCall` without importing the file that defines it.
- `create feature <name>` with the "Local/Cache Datasource" layer selected wrote the connectivity service to the wrong path and passed the wrong variable name into the generated datasource (swapped arguments).
- Generated `AppImage` widget had a syntax error (`?.isValidUrl != null` with no receiver).
- Generated `AppAvatar` / `AppImage` widgets checked a method tear-off instead of calling `isValidUrl()`, so an invalid URL was never actually detected.

### Added

- CI workflow (`dart analyze`, `dart format --set-exit-if-changed`, `dart test`, `dart pub publish --dry-run`) on push/PR to `main`.
- `moarch doctor` command to sanity-check an existing scaffolded project.
- `--dry-run` flag on `moarch init` to preview generated files without writing them.
- `--verbose` flag to print stack traces on unexpected errors.
- Per-item descriptions and a quit option (`q`) in the interactive checklist prompt.
- Real dark theme (`AppTheme.dark`) instead of an empty stub, with matching dark color tokens in `AppConstants`.
- Dark-mode variant in the generated `flutter_native_splash.yaml`.

### Changed

- `init` and `create feature`/`create model` now roll back files they created if scaffolding fails partway through, instead of leaving the target project in a half-generated state. `init` also restores the original `pubspec.yaml` on failure.
- CLI version string is now read from a single source (`lib/src/version.dart`) instead of being hardcoded in `runner.dart`.

### Known gaps (not addressed this round — out of scope)

- The generated `test/test_helper.dart` references `mocktail`, which isn't declared as a dependency, so it doesn't compile as-is. Left untouched since testing scaffolding is handled by the separate `mogen_unit_tests`/`mogen_integration_tests` packages.

## 1.6.4

### UPDATE

- FIXES

## 1.6.3

### UPDATE

- ERROR MANAGEMENT

## 1.6.2

### UPDATE

- FIXED GO ROUTER

## 1.6.1

### UPDATE

- ADJUSTMENTS

## 1.6.0

### UPDATE

- NEW WORKFLOWS

## 1.5.14

### UPDATE

- REDIRECT IN GO ROUTER

## 1.5.13

### UPDATE

- NEW FEATURES

## 1.5.12

### UPDATE

- FIXED WORKFLOW

## 1.5.11

### UPDATE

- FIXED EMPTY GENERATION

## 1.5.10

### UPDATE

- FIXED EMPTY GENERATION

## 1.5.9

### UPDATE

- Readme

## 1.5.8

### UPDATE

- GENERATE model.EMPTY() for the whole project

## 1.5.7

### UPDATE

- GENERATE model.EMPTY() for the whole project

## 1.5.6

### UPDATE

- FIXES

## 1.5.5

### UPDATE

- SAFE API CALL

## 1.5.4

### UPDATE

- SAFE API CALL

## 1.5.3

### UPDATE

- STATE IMPORT IN VIEW

## 1.5.2

### UPDATE

- NEW CREATE COMMAND FOR MODEL

## 1.5.1

### UPDATE

- WORKFLOWS, JKS FILE INSTRUCTIONS

## 1.5.0

### UPDATE

- FIX FINAL ISSUES

## 1.4.15

### UPDATE

- NATIVE SPLASH SCREEN ADDED

## 1.4.14

### UPDATE

- CORRECT USE OF FLUTTER_LOCALIZATIONS, FLUTTER LINTS, PUBSPEC FIX

## 1.4.13

### UPDATE

- CORRECT USE OF FLUTTER_LOCALIZATIONS

## 1.4.12

### UPDATE

- CORRECT USE OF FLUTTER_LOCALIZATIONS

## 1.4.11

### UPDATE

- CORRECT USE OF FLUTTER_LOCALIZATIONS

## 1.4.10

### UPDATE

- FIX ERRORS

## 1.4.9

### UPDATE

- MORE COMPLEXT NOTIFICATIONS

## 1.4.8

### UPDATE

- FIX FILES

## 1.4.7

### UPDATE

- CREATING PUBSPEC WITH DEPS. FIX SOME OUTPUTS AND MINOR ERRORS. ADDED NOTIFICATIONS SERVICE AND LOCALIZATION CONFIG. README UPDATED

## 1.4.6

### UPDATE

- SKELETONIZER FOR LOADING

## 1.4.5

### UPDATE

- COMBINED WORKFLOW FOR PROD PIPELINE

## 1.4.4

### UPDATE

- HELPER IN CORE FOLDER

## 1.4.3

### UPDATE

- APP AVATAR and APP IMAGE AND GENERAL FIXES

## 1.4.2

### ADDED

- NEW SERVICES AND HELPERS

### ADJUSTMENTS

- PACKAGE FOLDER SEPARATION, SOME CORE ADJUSTMENTS

## 1.4.1

### ADDED

- ANALYSIS OPTIONS

## 1.4.0

### ADDED

- ANALYSIS OPTIONS

## 1.3.12

### ADJUSTMENTS

- TESTS REMOVED, CORE AND CONFIG NEW THINGS

## 1.3.11

### Fix

- STATIC ANALYSIS

## 1.3.10

### Fix

- STATIC ANALYSIS

### Added

- Example file

## 1.3.9

- added: documentation - public api

## 1.3.8

- added: documentation - public api

## 1.3.7

- fix: some ui adjustments. feat: 2 new security workflows. refactor: logger name for easy import

## 1.3.6

- feat: security checklist, loading action with messages

## 1.3.5

- feat: retry for dio

## 1.3.4

- fix: input, validation and dio adjustments

## 1.3.3

- fix: validation service

## 1.3.2

- feat: validation service (security)

## 1.3.1

- fix: throw app exception when this is private

## 1.3.0

- feat: media, urllauncher, connectivity service. firebase providers. option list on init command

## 1.2.3

- fix: app loading data for view

## 1.2.2

- fix: tests notifier

## 1.2.1

- fix: tests notifier

## 1.2.0

- fix: readme. fix: tests

## 1.1.20

- fix: readme. feat: simplifing tests using moktail

## 1.1.19

- fix: readme

## 1.1.18

- fix: imports

## 1.1.17

- fix: dio status code, test throws

## 1.1.16

- feat: flags for both unit and integration tests

## 1.1.15

- fix: imports, and other errors

## 1.1.14

- feat: hint, and icons for dropdown

## 1.1.13

- update: readme

## 1.1.12

- feat: text theme and loading action overlay

## 1.1.11

- feat: continue on error for integration pipeline, and dont block merge if warnings on analyze

## 1.1.10

- feat: logs, and error management

## 1.1.9

- feat: user interaction if want tests or not

## 1.1.8

- fix: imports on design system, wrong color on app theme. tests adjustments

## 1.1.7

- feat: separate the tests by folder

## 1.1.6

- fix: imports, and create command

## 1.1.5

- fix: not creating the integration test

## 1.1.4

- feat: flag for tests, fix: imports on test file

## 1.1.3

- feat: unit tests and integration tests (beta)

## 1.1.2

- feat: design system for preview, refactor: hint to hintText

## 1.1.1

- remove: hint style

## 1.1.0

- fix: colors, theme, sizes

## 1.0.15

- feat: new inputs (date, time, dropdown), new time extension. fix: minor bugs

## 1.0.14

- feat: app exception from dio error. fix: brightness on theme data

## 1.0.13

- feat: prod checklist file for better app development

## 1.0.12

- fix: readme

## 1.0.11

- fix: envied file and readme

## 1.0.10

- feat: new env package for security

## 1.0.9

- fix: readme

## 1.0.8

- feat: router

## 1.0.7

- fix: colors

## 1.0.6

- fix: input theme label

## 1.0.5

- fix: theme and constants

## 1.0.4

- fix: dio config

## 1.0.3

- fix: import in view and param in error view

## 1.0.2

- fix: input and btn the size of touch target

## 1.0.1

- feat: transparent type on btn, palette section for constants, theme light has brightness. refactor: error view for optional message.

## 1.0.0

- fix: shared widget import

## 0.1.9

- fix: view widget builder

## 0.1.8

- fix: model to entity -> from entity, refactor: some of the widgets folder structure and files

## 0.1.7

- fix: shared import

## 0.1.6

- fix: Notifier fixed import

## 0.1.5

- fix: Model cant be empty, AppInput missing app constants and wrong construct, on notifier fixed import

## 0.1.4

- fix: Model not writting, remove routepath from view. feat: added repo in notifier. refactor: removed abstract datasources for simplicity

## 0.1.3

- fix: Dio client, and create command checklist

## 0.1.2

- fix: AppButton imports and using wrong constants
- Added AppInput

## 0.1.1

- Readme adjustments

## 0.1.0

- Initial release

## 0.0.1

- TODO: Describe initial release.
