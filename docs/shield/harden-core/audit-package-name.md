# Harden core: attack report, package-name and release

Date: 2026-12-02. Hardening mode, one round.

Base: `main`. The working tree is on `feature/core-features`, and its uncommitted changes were included.

Areas attacked:
- `moarch package-name` (alias `bundle-id`): `package_name_command.dart`, `app_id_utils.dart`, `project_manifest.dart`.
- `moarch release bump`: `release_command.dart`.

Of the other utils named for this area, `gradle_utils`, `kotlin_utils`, `plist_utils`, `swift_utils`, `file_utils` and `pubspec_utils` are not reached by either command.

Ultron numbered these findings U1-U16. They are renumbered P1-P16 here so they cannot be confused with core-features' U1-U45.

The proof tests for the high findings are in `proofs/package-name/`. They fail on the current code by design and are tagged `security`. The medium and low findings were proved with probe scripts, which were not kept.

## Findings

| # | Severity | Finding | Where | Proof | Status |
|---|---|---|---|---|---|
| P1 | high | A source file under a folder whose name is in `_skippedDirs` (`build`, `ephemeral`, `Pods`, `node_modules`…) is moved to the new package's folder, but its `package` line is not rewritten. The app crashes at launch with ClassNotFoundException, and the command exits 0. If the Kotlin source folder is a junction or link, the walk skips it but the moves follow it, so files outside the project root are deleted and written. Any `build/` folder at any depth (for example `lib/features/build/`) is never rewritten. | `app_id_utils.dart:139-144`, `:404`, `:452-456`, `:539-546` | `proofs/package-name/ultron_package_name_moved_source_package_test.dart`: 3 of 3 fail | fix |
| P2 | high | When both platforms share one old id and the new ids differ, every mention is renamed according to the folder it is in. Strings that must stay the same across platforms split: a MethodChannel name becomes `com.acme.shop/battery` in Dart and `com.acme.Shop/battery` in Swift, which gives MissingPluginException on iOS. Two other results: `DEEP_LINKS.md`'s `appIDs` and a root `fastlane/Appfile` get the Android id. | `app_id_utils.dart:412-420` | `proofs/package-name/ultron_package_name_shared_id_test.dart`: 2 of 2 fail | fix |
| P3 | high | Detected old ids are never validated, so any text the detection regexes match becomes a key for a find-and-replace across the whole project, with no confirmation. Three triggers are proved: a MainActivity comment line starting with `package for…` (every `for` in the project is renamed); Groovy's `hasProperty("namespace")` guard; and macOS `PRODUCT_BUNDLE_IDENTIFIER = $(BUNDLE_ID)`. | `app_id_utils.dart:243-247`, `:267-271`, `:290-295`, `:380-387` | `proofs/package-name/ultron_package_name_detected_ids_test.dart`: 3 of 3 fail | fix |
| P4 | medium | A move whose target is another file that has not moved yet overwrites that file. Its content is lost, and rollback cannot restore it. Proved on NTFS listing order. | `app_id_utils.dart:461-464`, `:534-547` | probe: 3 sources in, 2 out, exit 0 | later |
| P5 | medium | A rename interrupted after the declaring files were written cannot be finished. The re-run says "Already com.acme.shop — nothing to change", and files still on the old package break the build. | `app_id_utils.dart:528-547`; `package_name_command.dart:96-99` | probe that recreates the state an interrupted run leaves | later |
| P6 | medium | `release bump --changelog` writes the pubspec before the changelog. If the changelog cannot be read or written, the version is bumped anyway, and each retry bumps it again. | `release_command.dart:154-157`, `:176` | probe: Windows-1252 changelog, and a read-only one | fix |
| P7 | medium | In a CRLF changelog, the new entry is written above `# Changelog`, with LF line endings mixed in. The `^# .*\n+` pattern does not match `\r`. | `release_command.dart:182` | probe | fix |
| P8 | medium | Flavored Firebase options (`firebase_options_dev.dart`, `_prod.dart`) are rewritten without a report, which breaks the rule that Firebase configs are reported and never rewritten. | `app_id_utils.dart:130-134`, `:428` | probe | later |
| P9 | medium | A declaring platform file that is not UTF-8 crashes `package-name` and `doctor` with a raw `FileSystemException`. `doctor` then runs none of its other checks. | `app_id_utils.dart:225`, `:270`; `project_inspector.dart:216` | probe: Latin-1 comment in `build.gradle.kts` | fix |
| P10 | low | With an unreadable manifest, `package-name` rewrites moarch-generated files without the `unrecordedWarning` the other writing commands print. | `app_id_utils.dart:557-558` | probe: merge-conflicted `.moarch.yaml` | later |
| P11 | low | `ProjectManifest._render` escapes keys but not values. A value containing `'` makes the manifest unreadable after the next save. This is the same kind of bug as the key escaping fixed in core-features. | `project_manifest.dart:210` | probe: readable before, unreadable after | fix |
| P12 | low | Files that are not UTF-8 are skipped without a report, so a UTF-16 `Runner.rc` keeps `com.example`. | `app_id_utils.dart:407-411` | probe | fix |
| P13 | low | Build numbers have no bound. `+99999999999999999999` gives a raw `FormatException`, and `+2100000000` bumps past Google Play's `versionCode` maximum without a warning. | `release_command.dart:37-45`, `:57-63` | probe | later |
| P14 | low | A quoted `version: '1.2.0+14'`, which is valid YAML, is refused as not major.minor.patch+build. | `release_command.dart:132-145` | probe | later |
| P15 | low | In Kotlin, only `package` and `import` lines are backquoted. A fully qualified reference such as `in.acme.shop.BuildConfig` does not compile, because `in` is a keyword. | `app_id_utils.dart:354`, `:365-367` | probe | later |
| P16 | low | Ids in file names, and in `.desktop`, `.metainfo.xml` and flatpak files, are not renamed or reported. | `app_id_utils.dart:147-152` | probe | later |

## Suspected, not proved
- **The walk could hang on Linux and macOS.** `_textFiles` (`app_id_utils.dart:596-600`) reads any entry with a text extension that is not a directory, so a named pipe called `*.txt` would block `readAsStringSync`. Proving it needs a POSIX machine.
- **P4 on other file systems.** Whether data is lost depends on the order files are listed. On ext4 and APFS that order differs, so other names would trigger it.
- **P5 with a real kill.** It was proved by recreating the state an interrupted run leaves, not by killing the process.

## Tried and held
- **Id validation.** No path traversal is possible through `<id>` or `--ios-bundle-id`. Empty, one-segment, keyword, digit-first, `-` and unicode ids are all refused before anything is touched.
- **Escaping.** Regex metacharacters in detected ids are escaped.
- **Renaming in one pass.** A new id that contains the old one is not renamed twice. Suffixes are kept, and the organisation is replaced only where it stands alone.
- **Moves.** Package folders that are prefixes or suffixes of each other move cleanly, and so does a rename that only changes case. A real clash stops the run before anything is written.
- **Rollback.** After a failed move, every file was restored byte for byte, and the command exited 1.
- **Walk exclusions.** `.fvm`, `build/`, links and the manifest are left out of the text walk.
- **Manifest.** A merge-conflicted manifest is not overwritten. Files the manifest vouches for are re-recorded, and edited ones are left alone.
- **`release bump`.** CRLF is kept in the pubspec. `version:1.2.0` without a space, block scalars and trailing comments are handled. An unknown part is refused with exit 64, and a dry run writes nothing.
