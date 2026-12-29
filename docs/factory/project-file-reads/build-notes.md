# Project file reads: build notes

Branch: `feature/project-file-reads` from `main`
Test command: `dart test`
Analyzer command: `dart analyze --fatal-infos` (and `dart format --output=none --set-exit-if-changed .`)

## Tasks
- [x] 1. The reader, and `create theme` and `update` stopping on a file the
  options are read from: `lib/src/utils/project_file.dart` (new),
  `scaffold_catalog.dart`, `widget_catalog.dart`, `state_management.dart`,
  `update_command.dart`, `create_theme_command.dart`;
  `test/project_file_test.dart`, `test/create_theme_unreadable_files_test.dart`,
  `test/update_unreadable_files_test.dart`, `test/support/unreadable_files.dart`
- [x] 2. `update` skips an unreadable generated file and exits 1:
  `update_command.dart`; `test/update_unreadable_files_test.dart`
- [x] 3. `doctor` keeps going: `project_inspector.dart`;
  `test/doctor_unreadable_files_test.dart`
- [x] 4. `doctor --fix` leaves out what it cannot do: `project_inspector.dart`,
  `doctor_command.dart`; `test/doctor_unreadable_files_test.dart`
- [x] 5. `package-name` stops or reports: `app_id_utils.dart`,
  `package_name_command.dart`; `test/package_name_unreadable_files_test.dart`
- [x] 6. The `.moarch.yaml` message: `project_manifest.dart` and every command
  that prints it; `test/manifest_encoding_message_test.dart`
- [x] 7. The docs and agent files (asked for by the user during build):
  `README.md`, `AGENTS.md`, `GLOSSARY.md`, `.agents/skills/add-template`,
  `.agents/skills/add-init-option`, and the generated update skill and README
  (`skills_templates.dart`, `readme_templates.dart`);
  `test/unreadable_file_guides_test.dart`

## Decisions made while building
- Two ways to read: `readProjectFile` throws, and `UnreadableFiles.read`
  returns an empty string and keeps the file, so a command can name all of
  them. Spec: unchanged.
- `WidgetVariants.detect` still reads every option at once, so `create widget`
  and `create feature` stop before writing as they do today; `update`, `doctor`
  and `create theme` use the new `detectLazily`, which opens only what a
  template asks for. Spec: unchanged.
- `package-name` now stops on a file it cannot open (locked, or no
  permission). It used to skip such a file without a word, so a rename could
  be half done. Spec: unchanged (it says the other commands stop on one).
- An undecodable file is searched for the old id as Latin-1 and as UTF-16 in
  both byte orders, with the same rules as the real rename. The decoded text is
  thrown away. Spec: unchanged.
- When a file that declares the ids is unreadable, `package-name` names every
  one of those and stops; the rest of the project is searched only once they
  are readable, because the old ids are not known before. Spec: unchanged.
- A binary property list is told to convert with `plutil`, in `doctor` as well
  as in `package-name`. Spec: unchanged.
- A fix that alone needs an unreadable file is left out, the file is named, and
  `doctor --fix` exits 1. Spec: unchanged.
- The message about an unrecorded manifest, printed by the `create` commands,
  `api` and `init`, says the same true reason as `doctor` and `update`.
  Spec: unchanged.
- Generated projects change in what they say: the update skill and the README's
  troubleshooting table explain the message. Spec: changes Shape; asked for by
  the user 2026-12-29 and recorded in its Decisions.

## Other features touched
- `create widget`, `create feature`, `create table`, `create tests`: they read
  options through the changed classes. Kept working by
  `test/create_feature_not_utf8_test.dart`,
  `test/create_feature_unreadable_file_message_test.dart`,
  `test/unreadable_manifest_test.dart`,
  `test/unreadable_manifest_adopted_message_test.dart` (all unchanged), and the
  new `test/option_file_stops_command_test.dart`.
- `api`, `init`: check the files they need before the first write (see Fix
  rounds). `create flavors`: only the manifest warning's text can change.

## Noticed, not touched
- `lib/src/utils/project_manifest.dart`: an unreadable manifest switches off
  the check for projects from an older major (already under Later in the
  initiative's plan).
- `create feature` reports a failed run through the spinner, on stdout, while
  the other commands use the logger's error channel.

## How to see it
In a project moarch generated, save `lib/config/theme/app_theme.dart` as UTF-16
in an editor, then run `moarch doctor`, `moarch update`, `moarch create theme
--dark` and `moarch package-name com.acme.shop --dry-run`.

## Fix rounds
- 2026-12-29, from review (R1 to R9, R11, and the attack's A5). Premise that did
  not hold: "a command that reads its files early has read all of them". `init`
  and `api generate` read some again, or for the first time, after writing.
  - R1/A1, R3/A2: `init` and `api generate` read every file they need before
    the first write and name all the unreadable ones:
    `test/init_unreadable_files_test.dart`, `test/api_unreadable_files_test.dart`.
    A Latin-1 `.gitignore`, `README.md` or `project.pbxproj`, which already
    stopped `init` halfway on `main`, now stops it before it writes too.
  - R2/A3: a binary `project.pbxproj` is named on every run, with advice that
    works for it, and never answered with "Already" or "No app":
    `test/package_name_unreadable_files_test.dart`, the binary format group.
  - R4/A4, R8, A5: a locked `.env.example` leaves out only its own fix, `.fvmrc`
    and `l10n.yaml` are both named, and adding a Firebase package no longer
    waits for `main.dart`: `test/doctor_unreadable_files_test.dart`.
  - R5: `test/option_file_stops_command_test.dart` gains `create model`,
    `create bloc`, `create scope`, `create flavors` and `l10n extract`.
  - R6: `test/unreadable_file_guides_test.dart`. R7, R9, R11: comments, shared
    test helpers and the "up to date" line, covered by the suite.
  Files: `lib/src/commands/{init,api,package_name,doctor,update}_command.dart`,
  `lib/src/utils/{project_file,app_id_utils,project_inspector}.dart`,
  `lib/src/templates/misc/skills_templates.dart`, `README.md`, `AGENTS.md`,
  `test/support/unreadable_files.dart` and the `test/*unreadable*_test.dart`
  files. Proved on: Windows. Unproved on Linux until CI runs.
  After the second test round: `doctor --fix` copies `.env.example` byte for
  byte again, as on `main` (`test/doctor_unreadable_files_test.dart`).
- 2026-12-29, from the second attack (A7, A8, A9). Premise that did not hold:
  "the list of files read up front matches what the run reads later". Both now
  come from one condition.
  - A7: `init` asks one question, `_googleSignIn`, before reading
    `GoogleService-Info.plist` up front and before patching `Info.plist`:
    `test/init_unreadable_files_test.dart`, "init with Google sign-in on …".
  - A8: `api generate` also renders the API skill up front, from the same list
    it writes, and names a datasource it cannot read instead of failing after
    the work is done: `test/api_unreadable_files_test.dart`.
  - A9: `package-name` names a binary property list beside the file that stops
    it: `test/package_name_unreadable_files_test.dart`.
  Files: `lib/src/commands/{init,api,package_name}_command.dart`,
  `lib/src/utils/app_id_utils.dart` and those three test files. Proved on:
  Windows. Unproved on Linux until CI runs.
  - A10, found in what this round changed: `api generate` checks only the skill
    files it will write, and `init` reads the Google plist only when there is an
    `Info.plist` to patch: "is not stopped by" in both test files.
- 2026-12-29, from the second review: R5, R12, R13 and R14, in tests, doc
  comments and docs only; no code path changed. Files:
  `test/option_file_stops_command_test.dart`,
  `test/api_unreadable_files_test.dart`, `AGENTS.md`, `spec.md`, and comments in
  `project_inspector.dart` and `api_command.dart`. Proved on: Windows.
  Left as they are: A11 (it happens on `main` too), R10 (a hint's wording) and A6 (the advice for a UTF-8 file
  that holds a NUL).
