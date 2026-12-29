# Project file reads: attack report

Date: 2026-12-29. Round 3.
Areas attacked: input from other systems reaching files (`init`, `package-name`, `doctor`, `doctor --fix`, `update`, `create theme`, and the commands that share the readers)

| # | Severity | Finding | Where | Proof | Status |
|---|---|---|---|---|---|
| A1 | medium | `init` fails after its first writes when `build.gradle.kts` or `project.pbxproj` is UTF-16 without a byte-order mark, says it rolled back, and leaves its own `lib/main.dart` importing files that are gone. `main` exits 0 for these two files; it has the same hole for Latin-1 ones | `lib/src/commands/init_command.dart:1319`, `1378`, `1488`, `1496` | `flutter create` layout, save `android/app/build.gradle.kts` as UTF-16 without a mark, run `init --all --state riverpod` | fixed (round 1) |
| A2 | medium | `api generate` stops after some writes on an unreadable option file; after the repair, `.moarch.yaml` calls untouched files edited (same kind as A1) | `lib/src/commands/api_command.dart:460-470`, `488` | save `flavorizr.yaml` as UTF-16 without a mark, run `api generate --from openapi.json`, repair, run again | fixed (round 1) |
| A3 | medium | `package-name` says "Already com.acme.shop" and exits 0 while a binary `project.pbxproj` still holds the old id; `main` exits 1 and names it | `lib/src/utils/app_id_utils.dart:526-531`, `lib/src/commands/package_name_command.dart:93-111` | `project.pbxproj` starting with `bplist00`, run `package-name com.acme.shop` twice | fixed (round 1) |
| A4 | medium | A locked `.env.example` stops every fix of `doctor --fix` with a raw error | `lib/src/utils/project_inspector.dart:538`, `lib/src/commands/doctor_command.dart:114` | no `.env`, `.env.example` locked, two unrelated fixes pending | fixed (round 1) |
| A5 | low | `doctor --fix` leaves out "add firebase_core" when `lib/main.dart` is unreadable, though that fix does not need it | `_firebase` in `lib/src/utils/project_inspector.dart` | no `firebase_core` in the pubspec, `lib/main.dart` in Latin-1 | fixed (round 1) |
| A6 | low | A file that is valid UTF-8 but holds a NUL is told "Save it as UTF-8 text", which changes nothing | `lib/src/utils/project_file.dart:52`, `73` | a UTF-8 `docs/a.md` with one NUL and the old id, run `package-name` | open |
| A7 | medium | (bypass of A1) `init` with "Sign in with Google (REST auth)" fails after its first writes on an unreadable `GoogleService-Info.plist`; `main` does the same | `lib/src/commands/init_command.dart` | a Latin-1 plist, pick that option in the checklist | fixed (round 2) |
| A8 | medium | (bypass of A2) `api generate` stops partway on an option file only the API skill reads, and at the very end on a Latin-1 datasource | `lib/src/commands/api_command.dart` | delete `AGENTS.md`, save `.mcp.json` as UTF-16, run it | fixed (round 2) |
| A9 | low | (same kind as A3) `package-name` does not name a binary `project.pbxproj` when another file stops the run | `lib/src/utils/app_id_utils.dart`, `lib/src/commands/package_name_command.dart` | binary `project.pbxproj` and a Latin-1 `build.gradle.kts` | fixed (round 2) |
| A10 | low | (side effect of the A7 and A8 fixes) the up-front check stops `api generate` on a file only an API skill that is already written reads, and `init` on a Google plist with no `Info.plist` to patch; `main` finishes | `lib/src/commands/api_command.dart`, `lib/src/commands/init_command.dart` | run `api generate`, delete `AGENTS.md`, save `.mcp.json` as UTF-16, run again | fixed (round 3) |
| A11 | low | (same kind as A8) `api generate` fails at the very end on a hand-added `*_client.dart` under `lib/core/api/` that is not UTF-8; `main` does the same | `lib/src/api/api_client_reader.dart:189` | a Latin-1 `lib/core/api/legacy/legacy_client.dart` | open |

## Suspected, not proved
- None.

## Tried and held
- `doctor`: 224 files made unreadable one at a time; each named once, no guessed finding, no crash.
- `doctor --fix`: no wrong content written on either stack; nothing applied when `pubspec.yaml` is unreadable.
- `update` and `update --force`: refreshed files equal a clean run's; skipped files keep their bytes.
- `create theme`: all or nothing for every file, UTF-16 and locked.
- `package-name`: 464 runs, no file half renamed, every scanned file named or changed.
- Other commands: Latin-1 outcomes are identical to `main` on 16 option files.
- A 100 MB UTF-16 file takes 7.8 s and does not crash.
- Round 2, on the fixes only: 352 `init` cases, 886 `api generate` runs and 576
  `doctor` cases; nothing beyond A7 to A9.
- Round 3, on the last fixes only: 2,700 `api generate` runs, 248 `init` cases
  and 404 `package-name` combinations: no partial write, and every stop names
  its file.

By design: a UTF-16 log that mentions the old id blocks the rename; an old id in
UTF-32 or at an odd byte offset is only warned about.

`doctor` reads `l10n.yaml` whatever Flutter version is pinned, so an unreadable
one is reported below 3.50 too.

Not covered: Linux, `create table`, and the real swagger_parser.
