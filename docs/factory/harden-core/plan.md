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
| B2 | project-file-reads | B1 | yes | shipped 2026-12-29 as 12.1.0 |
| B3 | create-table-safe-edits | B2 | yes | built 2026-12-30 for 13.0.0, outside the factory |
| B4 | keep-records-refusal | B3 | yes | built 2026-12-30 for 13.0.0, outside the factory |
| B5 | create-table-fields | B1 | no | built 2026-12-29 for 12.0.0, outside the factory |
| B6 | package-name-moves | B2 | yes | built 2026-12-30 for 13.0.0, outside the factory |
| B7 | package-name-ids | B6 | yes | built 2026-12-30 for 13.0.0, outside the factory |
| B8 | ios-patches | B1 | yes | built 2026-12-30 for 13.0.0, outside the factory |
| B9 | pubspec-sections | B1 | no | built 2026-12-30 for 13.0.0, outside the factory |
| B10 | manifest-writes | B1 | no | built 2026-12-30 for 13.0.0, outside the factory |
| B11 | release-changelog | B1 | no | built 2026-12-30 for 13.0.0, outside the factory |
| B12 | create-flavors-names | B1 | no | built 2026-12-29 for 12.0.0, outside the factory |
| B13 | create-widget-theme-guards | B1 | no | built 2026-12-29 for 12.0.0, outside the factory |
| B14 | generated-name-clashes | B1 | no | built 2026-12-29 for 12.0.0, outside the factory |
| B15 | core-features-leftovers | B1 | no | built 2026-12-30 for 13.0.0, outside the factory |

### B1 core-features

Shipped 2026-12-03 as 11.7.0. It fixed core-features U1-U16, U19 (part) and U20-U45; U17, U18 and the rest of U19 are B15's.

### B2 project-file-reads

Shipped 2026-12-29 as 12.1.0. It fixed P9, P12, D8 and C10, except `create table`'s part of C10, which is B3's. Its records were removed once shipped; read them with `git show 54be86d:docs/factory/project-file-reads/spec.md` (also `attack-report.md`, `review.md`, `test-report.md`, `build-notes.md` and `status.md`).

### B3 create-table-safe-edits

Built 2026-12-30 for 13.0.0. It fixed C9, C12 and `create table`'s part of C10 (C1 was fixed in 12.0.1): `FeatureTablePlan` works out every edit before the first write, which happens with rollback. The proofs are in `test/`.

### B4 keep-records-refusal

Built 2026-12-30 for 13.0.0. It fixed C2 and C3: `create table` refuses, writes nothing and prints the migration. `--manual-migration` goes ahead, for a developer who adds that migration or whose app is not installed anywhere yet; it is an addition to the brief, since without it an offline app could never move to a table. Proof: `test/create_table_keeps_records_that_live_only_on_the_device_test.dart`.

### B5 create-table-fields

Built 2026-12-29 for 12.0.0. It fixed C4 and C15; the proofs are in `test/`.

### B6 package-name-moves

Built 2026-12-30 for 13.0.0. It fixed P1; the proof is in `test/`, and `test/package_name_command_test.dart` covers a nested `build/` folder and a linked source folder.

### B7 package-name-ids

Built 2026-12-30 for 13.0.0. It fixed P2 and P3. An id both platforms share becomes the bundle id only where it is one (Xcode settings, a plist value, a line naming a bundle id); any other string, like a channel's name, follows the Android id on every platform. The proofs are in `test/`.

### B8 ios-patches

Built 2026-12-30 for 13.0.0. It fixed D3 and D11. D1 and D2 went with the UIScene migration that 12.0.0 dropped.

### B9 pubspec-sections

Built 2026-12-30 for 13.0.0. It fixed D4 and D9: `PubspecUtils.lists` reads one section, and every caller asks for the one it means.

### B10 manifest-writes

Built 2026-12-30 for 13.0.0. It fixed P11 and D14.

### B11 release-changelog

Built 2026-12-30 for 13.0.0. It fixed P6 and P7.

### B12 create-flavors-names

Built 2026-12-29 for 12.0.0. It fixed C11, C13 and C14; the proof is in `test/`, and `test/command_guards_test.dart` covers C11 and C13.

### B13 create-widget-theme-guards

Built 2026-12-29 for 12.0.0. It fixed C6 and C7: `MoarchRunner` refuses a folder that is no project. Covered by `test/command_guards_test.dart`.

### B14 generated-name-clashes

Built 2026-12-29 for 12.0.0, for `create feature`, `create bloc` and `create scope`. It fixed the rest of U39; the proofs are in `test/`.

### B15 core-features-leftovers

Built 2026-12-30 for 13.0.0. It fixed U17 (`test/process_runner_test.dart`, Windows only) and U18 (`test/kotlin_utils_test.dart`). What the rest of U19 was is not recorded; `l10n extract` now writes its files with rollback.

## Later
- 2026-12-29, from review (project-file-reads): R15. The loop that prints unreadable files is in five commands, and "Nothing was written: moarch cannot read these files." is written twice. One shared function.
- 2026-12-29, from review (project-file-reads): R10, R16-R20, R22 nits. The `.env` hint offers `--fix` when `pubspec.yaml` is unreadable; `update` lists skipped files under the option-file message; a `return exitCode` that is always 0; two getters called for their side effect; a test that splits on spaces; one pair tested twice; the `l10n extract` test has no `.arb` file.
- 2026-12-29, from the attack (project-file-reads): A6. A UTF-8 file that holds a NUL is told to save as UTF-8, which changes nothing.
- 2026-12-29, from the attack (project-file-reads): A11. `api generate` fails at the very end on a hand-added `*_client.dart` that is not UTF-8.
- 2026-12-29, from the test station (project-file-reads): for B3, `create table` with `app_database.dart` in UTF-16 without a byte-order mark now writes one file and stops; 12.0.1 finished.
- 2026-12-29, from build (project-file-reads): `create feature` reports a failed run through the spinner, on stdout, not the logger's error channel.
- 2026-12-29, from ship (project-file-reads): the feature went back to build three times and its retro was not run. Take it with the initiative's retro.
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
