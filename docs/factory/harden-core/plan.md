# Harden core: plan

Mode: harden
Goal: Fix every finding marked `fix` in the three audits of this initiative (`audit-package-name.md`, `audit-doctor-update.md`, `audit-create-commands.md`) and in core-features (its records were removed once shipped; read them with `git show 7983de5:docs/shield/core-features/attack-report.md`), with no new behaviour, for the developers who run moarch on their own Flutter projects. Done means each of those findings is fixed, and has a proof test that passes in `test/` or, where no test can show it, a recorded CLI run. The `later` findings stay known gaps after this initiative; they are listed under "Out of the initiative".
Targets:
- The `moarch` CLI on Windows, the machine every proof ran on.
- The CLI on Linux, through CI (`ubuntu-latest`, Flutter stable).

Generated apps target Android and iOS only: a finding that shows only in a web, macOS, Windows or Linux app is out. Decided by the user on 2026-12-29. The two targets above are where the CLI itself runs, which is a different thing.

Not proved by any brief:
- The CLI on macOS, which has no CI job and no machine.
- The SDK floor, Dart 3.9.0: CI runs only the Dart that ships with Flutter stable.
- Android and iOS builds of generated projects. Findings about them (D1, D2, D3, C14) are proved against the generated text, not by a Gradle or Xcode build.
Size limit: each feature has at most 8 acceptance criteria and 6 tasks, in one part of the product.

## Decisions for the whole initiative
- **B1 ships as 11.7.0.** 11.7.0 was never published, and pub.dev's latest is 11.6.1. B1 folds the 11.7.1 changelog entry into 11.7.0 and sets `pubspec.yaml` and `lib/src/version.dart` back to 11.7.0. For this release, that overrides the release skill's "bump again" rule. Each later brief bumps the version again. Decided by the user on 2026-12-02 and confirmed on 2026-12-03.
- **Each brief ships on its own.** The ship station pushes straight to `main` on GitHub with no pull request. It then waits for CI on `main` to pass, and only then runs `dart pub publish` from this machine. No CI job publishes. Decided by the user on 2026-12-02 and 2026-12-03.
- **Proof tests are parked in `docs/factory/harden-core/proofs/<area>/` until their brief starts.** The brief moves them back into `test/` as the failing tests the build station starts from. B1 excludes `docs/**` from the analyzer, so a brief that changes an API cannot turn CI red through a proof parked for a later brief.
- **Findings are renumbered per area:** P for package-name and release, D for doctor and update, C for the create commands, and U for core-features. The prefixes keep them apart from core-features' U1-U45.
- **Keep-records projects get a refusal, not a generated migration.** Where `create table` would hide or break on-device data, it refuses and prints the migration to write. Generating one would be new behaviour. Decided by the user on 2026-12-03.
- **Project files are read through one helper.** A file that is not UTF-8 is reported, never thrown and never silently skipped. Every brief after B2 uses that helper. Decided by the user on 2026-12-03.

## Out of the initiative
- New behaviour or new commands.
- The `later` findings:
  - P4, P5, P8, P10, P13-P15;
  - D5, D6, D7, D10, D12, D13;
  - C5, C8.

  Some of them break the goal's ideals: P4 and C8 lose a developer's code, and D5, D7 and P5 leave a run half-rolled back. They can become briefs in a re-plan.
- P16 (ids in `.desktop`, `.metainfo.xml` and flatpak files): Linux desktop apps are not a target.
- The suspected but unproved items in each audit.
- Areas never attacked as an area of this initiative: `init`, `l10n`, `api`, `create tests`, `create feature`, `create model` and `create bloc`. Core-features attacked parts of `init` (U20), `l10n` (U19), `api` (U27, U28, U42-U44) and `create feature`, and its open findings are briefed below.

## Briefs

| # | Brief | Depends on | Attack | Status |
|---|---|---|---|---|
| B1 | core-features | — | done (4 rounds) | shipped 2026-12-03 as 11.7.0 |
| B2 | [project-file-reads](../project-file-reads/) | B1 | yes | on the line |
| B3 | create-table-safe-edits | B2 | yes | waiting |
| B4 | keep-records-refusal | B3 | yes | waiting |
| B5 | create-table-fields | B1 | no | built 2026-12-29 for 12.0.0, outside the factory |
| B6 | package-name-moves | B2 | yes | waiting |
| B7 | package-name-ids | B6 | yes | waiting |
| B8 | ios-patches | B1 | yes | waiting |
| B9 | pubspec-sections | B1 | no | waiting |
| B10 | manifest-writes | B1 | no | waiting |
| B11 | release-changelog | B1 | no | waiting |
| B12 | create-flavors-names | B1 | no | built 2026-12-29 for 12.0.0, outside the factory |
| B13 | create-widget-theme-guards | B1 | no | built 2026-12-29 for 12.0.0, outside the factory |
| B14 | generated-name-clashes | B1 | no | built 2026-12-29 for 12.0.0, outside the factory |
| B15 | core-features-leftovers | B1 | no | waiting |

### B1 core-features

Shipped 2026-12-03 as 11.7.0. It fixed core-features U1-U16, U19 (part) and U20-U45; U17, U18 and the rest of U19 are B15's.

### B2 project-file-reads
Partly done for 12.0.0: an undecodable file no longer reaches the developer as a raw error, because `MoarchRunner.explain` names the file and says to save it as UTF-8, and `create table`'s enum scan skips the bad bytes. Still open: `doctor` stops at the first such file instead of running its other checks (P9, D8), and `package-name` still skips one silently (P12).

A project file that is not UTF-8 stops commands with a raw error, in four places:
- **P9:** `package-name` and `doctor`. `doctor` then runs none of its other checks.
- **D8:** `update`, `doctor` and every `ScaffoldContext` read.
- **C10:** `create table`'s enum scan, `create theme`, `WidgetVariants.detect` and `ScaffoldContext`'s pubspec read.
- **P12:** `package-name` skips such a file silently.

Add one helper for reading project files that reports a file it cannot decode. Use it in each of those places. Each command then either skips the file with a report or stops cleanly, saying which file it is. A file the command must change stops it before anything is written.
This brief may be too big for one feature. If the plan station finds it over the size limit, split it by command.
Done when: a Latin-1 or UTF-16 file causes no raw error in `package-name`, `doctor`, `update`, `create table` or `create theme`; each run names the file; and nothing is half-written.
`create table`'s part of C10 moved to B3 on 2026-12-29, to keep this brief within the size limit.
Findings: P9, P12, D8, C10 (part). No proof tests: each was proved by a CLI run, so the brief writes its own failing tests first.

### B3 create-table-safe-edits
`create table` edits the developer's files in ways that can break the project:
- It matches the datasource registration as a substring, so it moves another feature's registration (C1). Fixed for 12.0.1 on 2026-12-29, outside the factory; its proof is now `test/create_table_moves_only_its_own_feature_registration_test.dart`.
- It has no rollback, so a failed write leaves the project half-moved (C9).
- It decides the `schemaVersion` bump from whether the table file changed in this run. A re-run after a failed run therefore registers the table without the bump, and the bump must instead be decided from the tables `AppDatabase` already lists (C9's proof).
- It writes the table before it reads `app_database.dart`, `local_cache.dart`, the datasource and `config/di/`, so one of those not being UTF-8 leaves the project half-moved (C10, from B2).
- Its scan for names skips a file it cannot decode without naming it (C10, from B2).
- It patches `_row` with a regex that can run on and delete the method after it, and it adds no to-do when the regex misses (C12).

The fix:
- Plan every edit before writing.
- Write through `FileUtils` with rollback.
- Match identifiers whole.
- Decide the bump from `AppDatabase`.
- Find `_row` by parsing it.

A step that cannot be done safely becomes a to-do for the developer.
Done when:
- A failed run leaves every file and the manifest as they were, and exits 1 with a clear message.
- `item` and `order_item` each move only their own registration.
- A re-run never deletes the developer's code.
- The three proofs pass.
Findings: C1, C9, C10 (part), C12. Proofs in `proofs/create-commands/`: `create_table_moves_only_its_own_feature_registration_test.dart`, `create_table_bumps_schema_when_database_lacks_table_test.dart` and `create_table_updates_row_mapping_in_crlf_checkout_test.dart`.

### B4 keep-records-refusal
A keep-records project is one where a feature has a local datasource and no remote one. There, `create table` breaks the user's data in two ways:
- It moves the feature onto a new table, but nothing carries its existing `CacheEntries` rows across. After the upgrade the data is hidden, and the next sign-out deletes it.
- After a model change, it bumps `schemaVersion` without adding the new column, so every save fails.

Refuse both cases and print the migration the developer must write. Make the generated table's doc comment honest: it must not promise that the API refills the table on a keep-records project.
Done when:
- On a keep-records project, `create table` for a feature that already holds rows exits non-zero, writes nothing, and prints the steps.
- The same holds for a changed model on an existing table.
- The doc comment no longer promises an API refill there.
Findings: C2, C3. Proof: `proofs/create-commands/create_table_keeps_records_that_live_only_on_the_device_test.dart`. Its expectations must change to the refusal.

### B5 create-table-fields
Built for 12.0.0; its proofs are in `test/`.

Model fields reach the drift table wrongly in two ways:
- A field named like a member of drift's `Table`, such as `tableName`, `primaryKey`, `text` or `blob`, gives a table that does not compile (C4).
- `ModelFieldParser` drops fields that follow a doc comment containing a comma or an apostrophe, so they get no column and are never stored (C15).

Refuse every member drift's `Table` declares, listed in one place, and parse documented fields correctly.
Done when: each `Table` member name is refused before anything is written, and every field of `init`'s own `UserModel` gets a column.
Findings: C4, C15. Proofs in `proofs/create-commands/`: `create_table_refuses_fields_named_like_table_settings_test.dart`, `create_table_refuses_fields_named_like_table_members_test.dart` and `model_fields_after_doc_comments_test.dart`.

### B6 package-name-moves
`package-name` moves source files under any folder named like build output (`build`, `ephemeral`, `Pods`…) without rewriting their `package` line, so the app crashes at launch. A nested `lib/features/build/` folder is never rewritten. When the Kotlin source folder is a junction or link, the moves follow it and delete and write files outside the project. Skip only real build output at the project's own paths, rewrite every file that is moved, and never follow a link out of the project.
Done when:
- The moved-source proof passes.
- A nested `build/` folder is rewritten.
- A linked source folder stops the command before anything is written. Proved by a CLI run on Windows, where a junction needs no special rights.
Findings: P1. Proof: `proofs/package-name/package_name_moved_source_package_test.dart`.

### B7 package-name-ids
`package-name` renames the wrong text:
- It trusts any text its detection regexes match as an old id. A comment that reads `package for…` or a `$(BUNDLE_ID)` variable becomes a find-and-replace across the whole project (P3).
- When both platforms share one old id and the new ids differ, it renames each mention by the folder it is in. That splits strings that must match across platforms: MethodChannel names, `DEEP_LINKS.md`, a root `fastlane/Appfile` (P2).

The plan station must settle which id a shared string keeps.
Done when: the shared-id and detected-ids proofs pass, and a detected id that is not a valid id stops the command before anything is written.
Findings: P2, P3. Proofs in `proofs/package-name/`: `package_name_shared_id_test.dart` and `package_name_detected_ids_test.dart`.

### B8 ios-patches
Re-plan before starting: 12.0.0 dropped the fixes for older projects, the UIScene migration of D1 among them, so D1 and its proof have nothing left to test.

`doctor --fix` patches iOS files by their expected shape, and gets it wrong in four ways:
- It moves an AppDelegate that reads the `FlutterViewController` at launch to UIScene, which crashes the app (D1).
- It inserts plugin registration into a type declared after AppDelegate (D2).
- It writes the Google sign-in URL type into the wrong array when `CFBundleURLTypes` is empty (D3).
- It treats an empty `UIBackgroundModes` array as already filled (D11).

Swift and the plist are checked as text; no Xcode build proves them.
Done when: the two iOS proof files pass, and an empty `UIBackgroundModes` array gets its modes added.
Findings: D1, D2, D3, D11. Proofs in `proofs/doctor-update/`: `ui_scene_fix_migrates_only_safe_app_delegates_test.dart` and `google_sign_in_scheme_lands_in_url_types_test.dart`.

### B9 pubspec-sections
The pubspec is read without regard to which section an entry is in, or whether it is commented out:
- `ScaffoldContext.hasPackage` (`scaffold_catalog.dart:80`) and `StateManagement._hasPackage` both match any indented `pkg:` line. A `flutter_bloc:` under `dependency_overrides` therefore flips a Riverpod project to the bloc stack, and `update --yes` rewrites 45 files (D4).
- Doctor finds a commented-out `# cloud_firestore:` by substring, gives Firebase errors, and `--fix` adds `firebase_core` back (D9).

Read entries per section. All 14 `hasPackage` callers must ask for the right section: `bloc_test` and `mocktail` are dev_dependencies.
Done when: the Riverpod-override proof passes, a commented-out Firebase entry gives no Firebase diagnostic, and every `hasPackage` caller names its section.
Findings: D4, D9. Proof: `proofs/doctor-update/update_keeps_riverpod_stack_with_flutter_bloc_override_test.dart`.

### B10 manifest-writes
`.moarch.yaml` can end up out of step:
- A manifest value containing `'` makes the manifest unreadable after the next save (P11).
- `update` ignores a failed manifest save, so with `--force` it does not print `unrecordedWarning` (D14).
Done when: a value containing `'` survives a save and a reload, and `update` prints the unrecorded warning whenever its save fails.
Findings: P11, D14. No proof tests: each was proved by a probe or a CLI run.

### B11 release-changelog
`release bump --changelog` writes the pubspec before the changelog, so a changelog it cannot read or write still bumps the version, and each retry bumps it again (P6). In a CRLF changelog, the new entry lands above `# Changelog`, with LF line endings mixed in (P7).
Done when: a failed changelog write leaves the version as it was, and a CRLF changelog gets its entry below the heading with CRLF kept.
Findings: P6, P7. No proof tests: each was proved by a probe.

### B12 create-flavors-names
Built for 12.0.0; the proof is in `test/`, and `test/command_guards_test.dart` covers C11 and C13.

`create flavors` writes files that cannot work:
- It accepts repeated names, which makes `flavorizr.yaml` unparseable (C11).
- It accepts more than one production flavor (C11).
- It accepts names the Android Gradle Plugin or Dart refuse, such as `test`, `debug`, `main` and `default` (C14).
- It saves the manifest before a step that can roll back (C13).
Done when: each refused name or repeat exits non-zero and writes nothing; the flavor-names proof passes; and a failed run leaves no manifest record for a deleted file.
Findings: C11, C13, C14. Proof: `proofs/create-commands/create_flavors_refuses_names_android_or_dart_cannot_take_test.dart`.

### B13 create-widget-theme-guards
Built for 12.0.0: `MoarchRunner` refuses a folder that is no project, so `ensureDependencies` is never reached there. Covered by `test/command_guards_test.dart`.

Two commands do not check their surroundings before they write:
- `create widget` run from inside `lib/` builds a second package there (C6). `ensureDependencies` must never create a pubspec for any caller but `init`.
- `create theme` without a terminal crashes instead of asking for `--yes` (C7). It should use the `hasTerminal` gate that `update` has.
Done when: both cases exit non-zero with a clear message and write nothing.
Findings: C6, C7. No proof tests: each was proved by a CLI run.

### B14 generated-name-clashes
Built for 12.0.0, for `create feature`, `create bloc` and `create scope`; the proofs are in `test/`.

Generated Dart that does not compile because of a name:
- U39 reached through `create bloc`.
- A feature named after a class `init` declares (`ActionState`, `StatusState`, `AppAsyncView`, `AppStatusView`).
- `create model`'s `.empty()` on an enum, `Duration` or `Uri` field.

The test station's wording notes on the refusal messages go here too.
Done when: both parked proofs pass, and `create bloc` refuses the U39 names as `create feature` does.
Findings: U39 (the `create bloc` path). Proofs in `proofs/core-features-open/`: `create_feature_project_class_clash_test.dart` and `empty_factory_compiles_for_enum_and_core_type_fields_test.dart`.

### B15 core-features-leftovers
Three low findings from core-features. Each is a few lines in a different file, so this brief knowingly spans three parts:
- **U17:** `process_runner.dart:23-31`. Windows only.
- **U18:** `kotlin_utils.dart:16`'s `replaceAll`, reached from `init`.
- **U19:** the rest of `l10n_command.dart:156-160`.

None has a proof test, and the round 1-3 details were overwritten by the round-4 report. The brief writes the proofs first. U17 is proved on Windows only, since CI runs on Linux.
Done when: each of the three has a test that failed before and passes after; U17's runs on Windows.
Findings: U17, U18, U19 (rest).

## Later
- 2026-12-29, from checking 12.0.1: on a Firebase auth project, `create tests` writes auth tests that fail as generated (19 on Riverpod, 5 on bloc). The same tests fail with 12.0.0.
- 2026-12-29, from checking 12.0.1: `create empty-factories` writes `XModel(...)` without `const`, so `flutter analyze` reports `prefer_const_constructors` on models whose defaults are all constants. Same in 12.0.0.
- 2026-12-29, from planning B2 (project-file-reads): an unreadable `.moarch.yaml` switches off the version check, so `create`, `update` and `api` run on a project from an older major. Decide whether they should refuse.
- 2026-12-03, from the plan review: `AGENTS.md` and `.agents/skills/release/SKILL.md` say "every push that carries a new version publishes it", but no CI job publishes. Correct both.
- 2026-12-03, from the plan review: no CI job proves the SDK floor (Dart 3.9.0), macOS or Windows. Consider a CI matrix.
- 2026-12-03, from the initiative station: "generated_with" is stamped by commands other than `init` (D6, C5). Take both together if they are taken up.
- 2026-12-03, from review (core-features): V4. `FileUtils._restoreOriginals` drops a failure to put a kept file back, and `create feature` still says "rolled back". Return the paths it could not restore, and name them.
- 2026-12-03, from review (core-features): V5. A JSON key named like an `Object` or freezed member (`runtimeType`, `toString`, `copyWith`, `toJson`) gives a model that should not compile. Same kind as U6 and U45; not proved by a build.
- 2026-12-03, from review (core-features): V8-V12, the smells. The manifest's "cannot be read" notice is written 4 times; `FileUtils` and `AppIdUtils` each have a restore loop (V9 fits B3's rollback work); test helpers are copied into about 10 test files; the refusals sit inline in `_createFeature`; the `'json'`/`'yaml'` strings should be a `SpecFormat` enum.
- 2026-12-03, from review (core-features): V13, V15, V16 nits. The `handMaintained` doc and label; a test assertion that passes on setup output; an import out of order, and a doc line over 80 columns. V16's "cannot name a feature name" wording goes to B14.
- 2026-12-03, from test and review (core-features): `test/generated_format_test.dart` hit its 30 s per-test timeout once under load, so CI may flake. Raising the timeout is a gate change, and the user did not approve it on 2026-12-03.
- 2026-12-03, from review round 2 (core-features): V17. `test/api_from_address_refused_cli_test.dart` compiles the CLI 8 times (75 s). Keep one child-process case, and move the address shapes in-process.
- 2026-12-03, from review round 2 (core-features): V18-V20. `api_spec_kept_on_bad_fetch_test.dart` is still named for a URL; a leftover `dart:async` import in `api_command.dart` and `api_spec_from_file_test.dart`; `_saveSpec`'s doc comment runs to 104 columns.
- 2026-12-03, from review round 2 (core-features): V21. The `curl -o openapi.json` step in README and the `moarch-api` skill leaves a second copy in the project root, and fails as typed in Windows PowerShell 5.1. Suggest `curl.exe -o api/openapi.json …`. The refusal text in `api_command.dart` has the same `curl`.
- 2026-12-03, from review (core-features): the retro was due (core-features went back to the build station many times), but the user said to ship when review passed. The retro runs at the initiative's end, over every feature.
- 2026-12-03, from the build station's "Noticed, not touched" (core-features), still open at ship:
  - The Edit tool's formatter hook rewrites Markdown it touches; that is how V2 reached README.md and AGENTS.md. This is a factory upgrade for the retro.
  - There is no `dart_test.yaml`, so every `security`-tagged test prints a tag warning.
  - The U31 kind in other commands: `create bloc form` (`FormState`) and `create scope list` (`class List`) can clash with Flutter names. B14 covers `create bloc` only.
  - A generator for `_featureNamesFlutterTakes` in a `tool/` folder, so a Flutter upgrade can re-measure the list.
  - A name with a trailing control character (`"stream\r"`) passes `nameProblem`.
  - The rollbacks of `init` and `create widget` leave patched files patched (U11's rest: `init` does not restore an overwritten README or `main.dart`).
  - `create theme` with an unreadable manifest says "No .moarch.yaml in this project".
  - A `create feature` rollback may leave the `ApiConstants` patch (suspected, not proved).
  - `make-readable` was not run as a separate pass over core-features.
