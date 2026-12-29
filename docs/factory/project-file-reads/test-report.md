# Project file reads: test report

Date: 2026-12-29. Round 3.
Verified on: local tests and the compiled CLI on a real `flutter create` project (Windows 11, Dart 3.14.0). Linux not run: nothing is pushed yet, CI covers it.

| Command | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | 307 files, 0 changed |
| `dart analyze --fatal-infos` | no issues |
| `dart test` (in parallel parts) | 2341 passed, 0 failed |
| `dart pub publish --dry-run` | only warning: uncommitted files |

| Criterion | Proved by | Result |
|---|---|---|
| AC1 `doctor` names the file once and goes on | `test/doctor_unreadable_files_test.dart`, `test/unreadable_file_scope_test.dart` | pass |
| AC2 `doctor --fix` | `test/doctor_unreadable_files_test.dart`: the "--fix" tests | pass |
| AC3 `package-name` stops | `test/package_name_unreadable_files_test.dart`: the "stops when" tests | pass |
| AC4 `package-name` warns | `test/package_name_unreadable_files_test.dart`: "renames the app around" tests | pass |
| AC5 `update` skips the file | `test/update_unreadable_files_test.dart` | pass |
| AC6 an option file stops the run | `test/update_unreadable_files_test.dart`, `test/create_theme_unreadable_files_test.dart` | pass |
| AC7 every file is named | the "names both" tests in the four files above | pass, see Borderline |
| AC8 `.moarch.yaml` message | `test/manifest_encoding_message_test.dart` | pass |

The compiled CLI also went through 66 scenarios covering all 8 criteria in the
three encodings. The transcripts are in `evidence/`, which stays on the machine
that ran them: `.gitignore` leaves `*.log` out.

## Failures
None.

## Borderline
- **AC7**: four pairs name only the first file, because the check that reads the
  second cannot run without the first: `pubspec.yaml` with `l10n.yaml`, with
  `.fvmrc` or (bloc) with `presentation_module.dart`, and `.moarch.yaml` with
  `app_theme.dart`. The run does not need the second file, so AC7 passes. Every
  other pair names both. `.fvmrc` with `l10n.yaml`, open in round 1, is fixed.

## Notes
- `create table` with `app_database.dart` in UTF-16 without a mark now writes
  one file and stops; `main` finished. It fits the NUL rule, and the half write
  belongs to brief B3.
- Breaking five of the fix round's fixes one at a time turned its tests red
  every time.
- `init`: 756 runs on a real project with one unreadable file; none stopped
  after its first write. `main` does in 9.
- `doctor --fix` had stopped copying a Latin-1 `.env.example`; put back after
  this round, with a test.

- Round 3: undoing the fix for A7, A8 or A9 in a scratch copy turns its test
  red, and so does breaking each criterion's code.

## Added by the tester, rounds 1 and 2
- `test/unreadable_file_scope_test.dart`: 63 tests, the last 3 "names both .fvmrc and
  l10n.yaml" (AC7)

## Risk areas the changes touch
- Input from other systems reaching files: `lib/src/utils/{project_file,app_id_utils,project_inspector,project_manifest,scaffold_catalog,widget_catalog,state_management}.dart`, `lib/src/commands/{package_name,update,doctor}_command.dart`, `lib/src/commands/create/create_theme_command.dart`
