# Harden core: attack report, doctor and update

Date: 2026-12-02. Hardening mode, one round.

Base: `main`. The working tree is on `feature/core-features`, and its uncommitted changes were included.

Areas attacked:
- **`moarch doctor`**, with and without `--fix`: every check in `ProjectInspector.inspect`, applying a fix and rolling it back, and re-running after a half-applied fix.
- **`moarch update`:**
  - names, groups and `all`;
  - `--list`, `--diff`, `--force`, `--yes` and `--dry-run`;
  - status decisions;
  - the write, move and rollback loop;
  - `movedFrom` relocation.
- **The manifest:** load, save, hashing, and unreadable, missing and hostile manifests.
- **The patch utils doctor reaches:** plist, Android manifest, Swift, Gradle, pubspec.
- **`ScaffoldContext` detection.**

The attacker numbered these findings U1-U14. Here they are D1-D14.

The proof tests for the high findings are in `proofs/doctor-update/`. They fail on the current code by design and are tagged `security`. The medium and low findings were proved with CLI runs and probe scripts.

## Findings

| # | Severity | Finding | Where | Proof | Status |
|---|---|---|---|---|---|
| D1 | high | `doctor --fix` moves an AppDelegate to UIScene even when its launch method reads `window?.rootViewController as! FlutterViewController`, Flutter's own platform-channel example before UIScene. Under UIScene, `window` is nil at launch, so the app crashes (https://docs.flutter.dev/release/breaking-changes/uiscenedelegate). | `swift_utils.dart:71-104` (the shape checks at `:78-86`); reached from `project_inspector.dart:161`, `:187-202` | `proofs/doctor-update/ui_scene_fix_migrates_only_safe_app_delegates_test.dart` ("…reads the FlutterViewController while launching…") | fix |
| D2 | high | The plugin-registration callback is inserted before the last lone `}` in the file. A type declared after AppDelegate gets it instead, so plugins are never registered, or the file does not compile. | `swift_utils.dart:83`, `:97` | same file ("…registers the plugins from AppDelegate, not from a type declared after it") | fix |
| D3 | high | When `CFBundleURLTypes` is an empty `<array/>`, `ensureUrlScheme` puts the Google sign-in URL type into the next `<array>` in the file (orientations). Sign-in never returns to the app, and the next `doctor` reports the project clean. | `plist_utils.dart:123-126`; `project_inspector.dart:1536-1553` | `proofs/doctor-update/google_sign_in_scheme_lands_in_url_types_test.dart`; CLI run | fix |
| D4 | high | Any indented `flutter_bloc:` line in the pubspec (under `dependency_overrides`, `dev_dependencies`…) flips a Riverpod project to the bloc stack. `update --yes` then rewrites 45 untouched files with the bloc templates, and the project no longer compiles. | `state_management.dart:24-36`; `scaffold_catalog.dart:80`, `:91`; `update_command.dart:524` | `proofs/doctor-update/update_keeps_riverpod_stack_with_flutter_bloc_override_test.dart` | fix |
| D5 | medium | A failed `doctor --fix` deletes the files its fixes created, but the manifest keeps their records. Doctor then reads them as deleted on purpose and never offers them again. Files edited in place are not restored. | `doctor_command.dart:107-122`; manifest saves that bypass `FileUtils` at `project_inspector.dart:336-346`, `:817-834`, `:888-890`, `:1745-1767` | CLI run: a merge-conflicted pubspec | later |
| D6 | medium | On a project with no manifest, `update`, every `create` command and doctor's fixes create one stamped `generated_with: <running version>`. Doctor then stops offering AGENTS.md and the skills to the old projects those offers exist for. | `project_manifest.dart:29`, `:178-180`; every `loadOrCreate` caller | CLI run | later |
| D7 | medium | `update` writes a moved file's new path before deleting the old one. If the delete fails, the rollback keeps the new copy, and the project ends up with two copies for good. | `update_command.dart:336-349`, `:370-378` | CLI run: a read-only legacy file | later |
| D8 | medium | `update` and `doctor` stop with a raw `Unexpected error` on any project file they read that is not UTF-8, for example a UTF-16 README or Info.plist. Same kind as P9 and core-features' U41. | `update_command.dart:473`; every `readAsStringSync` in `ScaffoldContext`; `project_inspector.dart:142`, `:563-565`, `:1489`… | CLI run | fix |
| D9 | medium | Doctor reads pubspec entries by substring. A commented-out `# cloud_firestore:` produces Firebase errors, and `--fix` adds `firebase_core` to a project that removed Firebase. Same kind as D4. | `project_inspector.dart:1237-1261`, `:1348-1356`, `:1565-1566`, `:1781` | CLI run | fix |
| D10 | medium | `ManifestUtils` assumes the formatting `flutter create` writes. Single-quoted or spaced `android:name` attributes get a second `<uses-permission>`. Tags sharing a line get receivers inserted outside `<manifest>`. | `manifest_utils.dart:23`, `:82-89` | probe script | later |
| D11 | low | `ensureArrayValues` treats `<key>UIBackgroundModes</key><array/>` as already declared, so the background modes are never added. Same kind as D3. | `plist_utils.dart:61-64` | probe script | fix |
| D12 | low | The `dart.flutterSdkPath` regex matches a commented-out entry in `.vscode/settings.json` first. That gives a false error, and `--fix` rewrites the comment. | `project_inspector.dart:947-949`, `:977`, `:1002-1007` | probe | later |
| D13 | low | A hostile `.moarch.yaml` can make `load` hang or run out of memory, because YAML aliases are expanded when each value is turned into a string. | `project_manifest.dart:105-115` | probe: 413 bytes gave a 52 MB value | later |
| D14 | low | `update` ignores `save()` returning false, so with an unreadable manifest and `--force` it does not print `unrecordedWarning`. | `update_command.dart:359` | CLI run | fix |

## Suspected, not proved
- **A `.env` symlink lets `doctor --fix` write outside the project.** The fix copies `.env.example` to a dangling `.env` link (`project_inspector.dart:928`), and `File.copy` follows the link. Proving it needs symlink rights.
- **D10's duplicate permission breaks the Gradle build.** The AGP manifest merger was not run.
- **D2 fails to compile, or compiles without registering plugins.** Swift was not compiled.
- **Terminal escape injection** through `update --diff` and doctor messages, which print file content raw. This was not tried.

## Tried and held
- **Hash normalization.** CRLF and BOM are handled, and a lone `\r` reads as an edit.
- **Edited files.** None is overwritten without `--force`, and an unreadable manifest is never overwritten.
- **Catalog paths.** The 240 paths across both catalogs do not collide, even ignoring case.
- **Shared files.** Rolling back a refresh keeps CRLF. Fixes that share Info.plist or the pubspec re-read the file.
- **Half-applied fixes.** They are offered again and complete. The platform, l10n, compileSdk, routes and FVM fixes are idempotent.
- **compileSdk.** The patch keeps every Kotlin form tried valid.
- **Removed permissions.** `tools:node="remove"` is respected.
- **Paths.** No manifest key or CLI value reaches a write outside the project.
