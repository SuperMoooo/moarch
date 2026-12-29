# Harden core: attack report, create widget, theme, flavors and table

Date: 2026-12-03. Hardening mode, one round.

Base: `main`. The working tree is on `feature/core-features`, and its uncommitted changes were included.

Areas attacked:
- **User input reaching source, paths and the pubspec:** widget names and `all`, flavor names and repeats, table feature names, and model field names and types reaching the drift table.
- **File writing:** overwriting edited files (theme, table, datasource, locator), rollback after a partial failure in all four commands, and running from the wrong folder.
- **`.moarch.yaml`:** a missing, unreadable or newly created manifest, records kept in step after a rollback, and `generated_with` stamping.
- **Patching existing files:** the pubspec (CRLF, comments, an empty section, invalid YAML), the locator, `AppDatabase`, the local datasource row mapping, and `core_module.dart`.
- **Input from other files:** non-UTF-8 files, another feature's code, and offline-only (keep-records) projects.
- **No terminal:** `create theme` run without `--yes`.

The attacker numbered these findings U1-U13. Here they are C1-C13.

C14 and C15 come from proof tests already in the working tree, written on 2026-12-02 and never recorded. Three more tests from that set prove the same kind as C4, C9 and C12, and are listed with those findings.

The proof tests are in `proofs/create-commands/`. They fail on the current code by design and are tagged `security`. The other findings were proved with CLI runs and probe tests, which were not kept.

## Findings

| # | Severity | Finding | Where | Proof | Status |
|---|---|---|---|---|---|
| C1 | high | `create table` matches the feature's datasource registration as a substring. `create table item` also moves `OrderItemLocalDataSource` onto `AppDatabase`. Run in the other order, `item` finds `OrderItem…` already moved and skips its own registration. The project no longer compiles, and both orders exit 0. | `create_table_command.dart:328-335` | `create_table_moves_only_its_own_feature_registration_test.dart`: 2 of 2 fail | fix |
| C2 | high | On a keep-records project (a feature with a local datasource and no remote one), `create table` moves the datasource onto a new, empty table. Nothing carries the rows the feature holds in `CacheEntries` across. Every installed app keeps the user's data on disk but stops showing it, and the next sign-out deletes it. | `create_table_command.dart:171-182`, `:217-228`, `:304-307`; `cache_templates.dart:137-145` | `create_table_keeps_records_that_live_only_on_the_device_test.dart`, first test | fix |
| C3 | high | Same kind as C2. On a keep-records project, re-running `create table` after a model change bumps `schemaVersion`, but the upgrade skips tables that already exist. Every save on an upgraded install then fails with "no column named …". Nothing tells the developer, and the table's doc comment says the upgrade starts the table over from the API, which is false for these projects. | `create_table_command.dart:143-165`, `:225`; `cache_templates.dart:137-145`, `:547-549` | same file, second test | fix |
| C4 | high | A model field named like a member of drift's `Table` gives a table that does not compile, and the command exits 0. This covers settings (`tableName`, `primaryKey`, `withoutRowId`, `isStrict`, `dontWriteConstraints`, `customConstraints`) and builders (`int64`, `blob`, `text`, `dateTime`, `integer`, `real`, `boolean`). Only `listOrder` is refused. Checked against drift 2.34.4. | `drift_table_builder.dart:94-119` | `create_table_refuses_fields_named_like_table_settings_test.dart` (8 fail); `create_table_refuses_fields_named_like_table_members_test.dart` (5 fail) | fix |
| C5 | medium | A `create` on a project with no manifest stamps a new `.moarch.yaml` with `generated_with: <running version>`. Doctor then takes an old project for a new one and stops offering AGENTS.md and the skills. Same kind as D6. | `project_manifest.dart:29`, `:178-180`, `:193`; every `loadOrCreate` caller | CLI run | later |
| C6 | medium | `create widget` run from inside `lib/` creates a second package there: `lib/pubspec.yaml`, `lib/.moarch.yaml` and `lib/lib/shared/widgets/…`. It reports the dependency added with exit 0, and the real pubspec is untouched. | `create_widget_command.dart:64-65`; `pubspec_utils.dart:33-41` | CLI run | fix |
| C7 | medium | `create theme` without `--yes` and with no terminal stops with "Unexpected error: Bad state: No terminal attached". Same kind as the `update` finding already fixed. | `create_theme_command.dart:280-292` | CLI run | fix |
| C8 | medium | On a split-DI project, `create theme --dark` re-renders `core_module.dart`, which is normally edited. The command then refuses to write anything, and its suggested `--force` deletes the hand-written registrations. | `create_theme_command.dart:170`, `:257-271`, `:411` | probe test | later |
| C9 | medium | `create table` has no rollback. A failed write (a read-only `data_module.dart`) leaves the table written, `schemaVersion` bumped, the datasource moved, the registration not moved and the manifest stale. The project no longer compiles. | `create_table_command.dart:116`, `:249`, `:276`, `:297-299`, `:306`, `:315`, `:348` | probe test; `create_table_bumps_schema_when_database_lacks_table_test.dart` (1 fails, the re-run after such a failure) | fix |
| C10 | medium | One non-UTF-8 `.dart` file anywhere under `lib/` stops `create table` with a raw error. `create theme`, `WidgetVariants.detect` and `ScaffoldContext.detect` read the same way. Same kind as D8, P9 and core-features' U41. | `create_table_command.dart:362-371`; `create_theme_command.dart:439`; `widget_catalog.dart:53-140`; `scaffold_catalog.dart:58` | CLI run | fix |
| C11 | medium | `create flavors dev dev` writes two `dev:` keys, which flavorizr cannot parse ("Duplicate mapping key"), and exits 0. With `prod production`, both flavors get the app's own id. | `create_flavors_command.dart:59-71`; `flavor_templates.dart:54-70` | CLI run | fix |
| C12 | medium | A re-run of `create table` patches `_row` with a regex. If `_row` has an arrow body and a method follows it, the match runs on and silently deletes that method. When the regex misses, the command adds no to-do. | `create_table_command.dart:311-317` | probe test; `create_table_updates_row_mapping_in_crlf_checkout_test.dart` (1 fails: the CRLF miss) | fix |
| C13 | low | `create flavors` saves the manifest before the pubspec step. When that step fails, the rollback deletes four files the manifest still records. | `create_flavors_command.dart:128-138`, `:142` | CLI run | fix |
| C14 | medium | Flavor names the Android Gradle Plugin or Dart refuse are accepted: `test`, `testing`, `lint`, `debug`, `release`, `profile`, `main`, and Dart reserved words such as `default` and `new`. The command exits 0 and the build fails. | `create_flavors_command.dart:59-71` | `create_flavors_refuses_names_android_or_dart_cannot_take_test.dart`: 9 fail | fix |
| C15 | high | `ModelFieldParser` drops fields that follow a doc comment containing a comma or an apostrophe. `init`'s own `UserModel` is one such model. `create table` then gives those fields no column, so they are never stored, and it exits 0. | `model_field_parser.dart` | `model_fields_after_doc_comments_test.dart`: 2 fail | fix |

## Suspected, not proved
- **`create theme` failure path.** On failure it restores the rewritten files and deletes the created ones, but it does not undo the `shared_preferences` pubspec edit (`:311-316`). It also leaves the folders it created (`:306`). Found by reading the code only.
- **Two tables exporting same-named types.** Each table exports its model's imports into `app_database.dart`, so two models importing different `Status` types would make `app_database.g.dart` ambiguous. Proving it needs a `drift_dev` build.
- **`--diff` on a very large file.** The LCS diff (`text_diff.dart:84`) allocates n×m ints. Not measured.

## Tried and held
- **Widget names.** Only catalog slugs are accepted; unknown names are refused before any write; `all` and its dependencies are de-duplicated; unsupported widgets are dropped with a warning; paths come only from the catalog.
- **Table feature names.** `nameProblem` refuses `../x`, quotes, `$`, reserved words and Windows device names.
- **Pubspec editing.** A CRLF pubspec with comments and an empty `dev_dependencies:` is edited in place, with both kept. An invalid-YAML pubspec is caught, and the new files are rolled back.
- **Manifest.** Keys are never used as write paths. An unreadable manifest is left alone with a warning. CRLF does not change a hash.
- **create theme.** An edited file is never written without `--force`. `--dry-run` writes nothing. Rewritten files are restored on failure.
- **create widget.** It rolls back on a failed pubspec step, adopts only files that still match the template, and never claims "recorded" when the save was skipped.
- **create table.** Unmappable fields and `listOrder` are refused before any write. A re-run with the same model changes nothing. An edited `AppDatabase` or `LocalCache` gets a to-do instead of an overwrite. A missing offline cache is refused.
- **Flavor names.** Uppercase letters, symbols, a leading digit and path characters are refused, and every YAML value is quoted.
