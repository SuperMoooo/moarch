# Core features: attack report

Date: 2026-12-02. Round 4. This round ran out of order: there is no `spec.md`, and the user asked for it anyway.

Base: `main`, with the working tree on `feature/core-features` and its uncommitted changes included.

Areas attacked:
- **Names reaching generated source:** feature, bloc and scope names, covering:
  - other spellings of refused names;
  - camelCase against PascalCase;
  - `Object` members;
  - `AppRoutes` and `ApiConstants` members.
- **Endpoint and route collisions:** names that match what `init` already declares.
- **`api generate`:**
  - fetch size and gzip;
  - credentials in the URL;
  - deleting the stale spec;
  - repointing `swagger_parser.yaml`;
  - `.part` handling.
- **Rollback:** `keepOriginal` and restore, including files that cannot be decoded.
- **Manifest:** keys used as paths, quoting, non-UTF-8 content.
- **`update`:** without a terminal.
- **`l10n extract`:** const contexts, enum arguments, closures, static methods.
- **JSON keys:** model key numbering.
- **Flavors:** flavor names.

One proof test fails on the current code by design: `test/ultron_create_feature_clash_name_spellings_test.dart` (U39, 5 tests). It is tagged `security`. The medium and low findings were proved with CLI runs on fresh `init --all` projects, or with a probe test that Ultron ran and then deleted.

## Earlier findings, re-attacked

All proof tests from rounds 1-3 and their regression tests ran again: 138 passed, 0 failed.

| # | Status | Evidence |
|---|---|---|
| U29-U38 | fixed (round 3), held | Their proof tests pass. U31's check can be got round with another spelling: see U39. U30's route check holds, but endpoints have the same flaw: see U40. |
| U20-U28 | fixed (round 2), held | |
| U17 | open | `process_runner.dart:23-31` is unchanged. Not re-proved this round, because the agent's shell sets `NoDefaultCurrentDirectoryInExePath=1`. Round 3's proof stands. |
| U18 | open | `kotlin_utils.dart:16` still uses `replaceAll`. |
| U19 | open (the rest) | `l10n_command.dart:156-160` is unchanged. |

## New findings

| # | Severity | Finding | Where | Proof | Status |
|---|---|---|---|---|---|
| U39 | high | The U31 clash check can be got round with another spelling. `featureNameProblem` checks the snake_case name, but class names come from the PascalCase form, which drops every underscore. `create feature list_`, `"list "`, `list-`, `form_` and `form__field` all exit 0 and declare `ListView`, `FormState` or `FormFieldState`, so U31's `ambiguous_import` comes back. | `lib/src/utils/string_utils.dart:197-201`, used at `create_feature_command.dart:82` | `ultron_create_feature_clash_name_spellings_test.dart`: 5 of 5 fail, for example `Actual: ['features/list_/presentation/views/list__view.dart']` | open |
| U40 | medium | A feature named after an endpoint `init` already declares reuses that endpoint without a word, and the CLI prints a path that is not used. `create feature auth_account --all` prints `ApiConstants.authAccount → /auth_account`, but the constant is `'/auth/me'` and the new datasource calls it. Other names hit: `auth_login`, `auth_register`, `auth_refresh`, `auth_logout`, `auth_password_*`, `config_*`, `moderation_reports`, `moderation_blocks`, `integrity_*`, `purchases_verify` and `realtime` (`/ws`). It is U30's flaw on the endpoint side. | `lib/src/utils/api_constants_utils.dart:62`; the message at `create_feature_command.dart:614-620` | CLI run on a fresh `init --all` project | open |
| U41 | medium | A project file that is not UTF-8 crashes `create feature` with a raw error, and the spinner keeps running. Example: a UTF-16 `.moarch.yaml` gives `Unexpected error: FileSystemException: Failed to decode data using encoding 'utf-8'`. The failure is safe, because nothing is written. But `doctor` reports the same file cleanly, and any kept file can trigger it (pubspec, routes, locator, `AppDatabase`). The crash is new with `keepOriginal`. | `lib/src/utils/file_utils.dart:60`, called at `create_feature_command.dart:350` outside the try | CLI run, manifest saved as UTF-16 | open |
| U42 | low | When the stale spec cannot be deleted, the error says "Could not read the API spec" and the project is left half-switched. The new `openapi.json` is written, the old `openapi.yaml` stays, and `swagger_parser.yaml` still points at the `.yaml`. The next run without `--from` repairs it. | `lib/src/commands/api_command.dart:334` (outside the `_SpecNotSaved` try); the message at `:213` | CLI run on Windows with a read-only `api/openapi.yaml` | open |
| U43 | low | Credentials in a `--from` URL (user info, `api_key` query) are printed twice in the error message. | `api_command.dart:95`, `:100`, `:207`, `:213` | Local server answering 401 | open |
| U44 | low | A commented-out `schema_path:` line in `swagger_parser.yaml` is repointed instead of the real key. The real key keeps pointing at the spec that was just deleted as stale, and swagger_parser runs against a missing file. | `api_command.dart:419` (`replaceFirst(RegExp(r'schema_path:.*'))`) | CLI run with a comment line above the key | open |
| U45 | low | A generated `static const` can clash with a member that is not a `static const`, and the project stops compiling. `create feature hash_code` writes `static const hashCode` into `AppRoutes` and `ApiConstants` (`conflicting_static_and_instance`; likewise `to_string` and `runtime_type`). `create feature feature_detail_of` clashes with the template's `static String featureDetailOf(String id)` (`duplicate_definition`). | `router_utils.dart:84`, `:131`; `core_templates.dart:910` (both match only `static const`) | CLI run, then `dart analyze` on the patched files | open |

## Suspected, not proved
- **Flavor names Android Gradle refuses:**
  - Which: `test`, `testing`, `main`, `lint`, and the build-type names `debug`, `release` and `profile`.
  - Why: `^[a-z][a-z0-9]*$` at `create_flavors_command.dart:62` lets them through, but the Android Gradle Plugin rejects them. `default` (from round 3) would also give `enum Flavor { default }`.
  - Proof needs: a flavorizr run, then a Gradle sync, which needs the network.
- **U39 through `create bloc`:**
  - Which: `create bloc orders orders_`.
  - Why: it would declare a second `OrdersBloc` beside the feature's own, and the locator would import both.
  - Status: not run.
- **Symlinked `api/openapi.json`:**
  - Carried over from round 3.
  - Proof needs: symlink rights.

## Tried and held
- **Names:**
  - `home_` and `Home` are refused by the U30 route check, which compares the camelCase name.
  - `await_` and `yield_` are refused (U32).
  - Of `item1` and `item_1`, the route check refuses whichever is created second.
- **Fetch:**
  - The size cap counts decompressed bytes, so a gzip bomb stops at 50 MB.
  - A YAML alias bomb does not expand inside `loadYaml`.
  - A folder sitting at the `.part` path is not deleted.
- **Manifest keys:** they are never used as paths to write or delete, so a hostile `.moarch.yaml` cannot direct writes outside the project. Apostrophes in keys survive quoting.
- **`update`:** with no manifest, or one that cannot be read, it lists every change for review and writes nothing without `--force`. Without a terminal it refuses cleanly.
- **`l10n extract`:**
  - `const` is removed from every enclosing expression.
  - `static const`, default values, annotations and patterns are skipped.
  - A closure inside a static method takes the method's `BuildContext` parameter.
  - Enum arguments are skipped on the generated accessor.
- **JSON keys:** numbering re-checks every candidate. `id`, `_id` and `id2` become `id`, `id2` and `id22`, each with its own `@JsonKey`.
- **Rollback:** originals are restored before created files are deleted, and the manifest is on the kept list.
