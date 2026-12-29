# Project file reads

Initiative: [harden-core](../harden-core/plan.md), brief B2
Issue: none

## Problem

A Flutter developer can have a project file that is not UTF-8: a Latin-1
`build.gradle.kts`, a README an editor saved as UTF-16. Today moarch handles
it unevenly:

- `doctor` stops at the first such file and runs none of its other checks.
- `package-name` skips the file silently, so it can keep the old id while the
  sources around it move, and the app no longer builds.
- `update` stops at one bad file it was only going to refresh.
- UTF-16 without a byte-order mark decodes as valid text in which nothing
  matches, so options read as absent.

## Behaviour

An **unreadable file** is a file moarch reads as text whose bytes are not
UTF-8, or contain a NUL byte. A UTF-8 byte-order mark is fine. moarch never
converts or rewrites an unreadable file: it names it by its path in the
project and says to save it as UTF-8 text. `.moarch.yaml` has its own rule,
below.

A **detection file** is one a run reads to learn the project's options, through
`ScaffoldContext`, `WidgetVariants` or `StateManagement`. Those reads are lazy:
`pubspec.yaml` is always read, and others (such as `app_theme.dart` or
`flavorizr.yaml`) only when a requested template depends on them. Only the
files a run needs can stop it.

- **`doctor`** reports each unreadable file it reads as one error, however many
  checks read it, and exits 1. A check function that needs the file is
  skipped, never answered with a guess; every other one runs. `--fix` applies
  only the fixes that need no unreadable file, and none at all when
  `pubspec.yaml` is unreadable.
- **`package-name`** stops before writing, and exits 1, when an unreadable
  file is one it would have to change:
  - it declares the id: a file `AppIdUtils.detect` reads;
  - it is a text file, by the extensions the command already scans, in the
    package folder being moved;
  - its bytes contain an old id. Decoded as Latin-1, UTF-16 little-endian or
    UTF-16 big-endian, `AppIdUtils.rename` would change it.

  When a declaring file is unreadable the old id may be unknown, so the run
  stops there, naming every unreadable declaring file. Any other unreadable
  text file is named in a warning, and the rename finishes and exits 0. A
  Firebase config is never edited, so an unreadable one always gets the
  warning. A binary property list (it starts with `bplist`) is not text: it
  never blocks, and its warning says to convert it to XML with
  `plutil -convert xml1`. When there is no id to replace, no file is searched, as today.
- **`update`** leaves an unreadable generated file alone, even with `--force`,
  refreshes the other requested files, names it, and exits 1, also when
  nothing else needed a refresh. An unreadable detection file stops the run
  before anything is written; a generated file that is also a detection file
  counts as one.
- **`create theme`** stops before writing when a detection file or any file it
  would rewrite is unreadable, because its files change together.
- **Several unreadable files** are all named in one run, with `--dry-run` as
  without: a run looks at every file it needs before it stops.
- **A file that cannot be opened** (locked by an editor, no permission) is
  reported by `doctor` like an unreadable one, with the system's reason. The
  other commands stop on it, as today.
- **An unreadable `.moarch.yaml`** is handled as today (never overwritten, the
  run continues, the exit code does not change), but the message says it is not
  UTF-8 instead of suggesting a merge conflict.

There is no loading or offline state: the commands read local files only.

## Acceptance criteria

Each is proved with a Latin-1 file holding a non-ASCII byte, a UTF-16 file with
a byte-order mark, and one without. "Names" means the path and the advice to
save it as UTF-8 text.

- **AC1**: When a file `doctor` reads, `pubspec.yaml` included, is unreadable
  or cannot be opened,
  `doctor` shall name it in exactly one error, report the findings of the check
  functions that do not read it, and exit 1.
- **AC2**: When `doctor --fix` runs with an unreadable file, it shall apply
  the fixes that do not need the file, apply none when the file is
  `pubspec.yaml`, leave the file's bytes unchanged, and exit 1.
- **AC3**: When an unreadable file that is neither a Firebase config nor a
  binary property list declares the
  app id, is a text file in the package folder being moved, or contains an old
  id, `package-name` shall name it, change no file, and exit 1.
- **AC4**: When an id is being replaced and the only unreadable text files are
  Firebase configs, binary property lists or files AC3 does not cover, `package-name` shall complete
  the rename, name each in a warning, and exit 0.
- **AC5**: When a generated file that `update` was asked to refresh is
  unreadable and is not a detection file of that run, `update` shall refresh
  the other requested files, leave that file's bytes unchanged with and without
  `--force`, name it, and exit 1.
- **AC6**: When a detection file of the run is unreadable, `update` and
  `create theme` shall change no file and exit 1; `create theme` shall do the
  same for a file it would rewrite.
- **AC7**: When two files a run needs are unreadable, `doctor`,
  `package-name`, `update` and `create theme` shall each name both, with
  `--dry-run` where the command has it as without.
- **AC8**: When `.moarch.yaml` is unreadable, `doctor`, `update` and
  `create theme` shall say it is not UTF-8 text, and shall mention neither a
  merge conflict nor a missing file.

## Out of scope

- `create table`: reading every file before its first write, and a warning
  that names a file its scan for names cannot decode. Both move to brief B3.
- Criteria for the other commands. They keep the message `MoarchRunner`
  prints, and gain only what the shared readers give them.
- Converting files to UTF-8.
- Undoing a run that fails for another reason (a read-only file, a full disk).

## Shape

- New `lib/src/utils/project_file.dart`: reads one project file as text, or
  throws an exception that carries its path. The exception is a
  `FileSystemException` without an `osError`, which `MoarchRunner.explain`,
  `create feature`, `create widget` and `api` already recognise. A caller that
  must name several files collects them before it stops.
- `scaffold_catalog.dart` (`ScaffoldContext`), `widget_catalog.dart`
  (`WidgetVariants`), `state_management.dart` and `project_manifest.dart` read
  through it.
- `project_inspector.dart` and `doctor_command.dart`: each check reports its
  own unreadable file.
- `app_id_utils.dart` and `package_name_command.dart`: the plan carries the
  unreadable files, split into blocking and skipped.
- `update_command.dart`, `create_theme_command.dart`.
- Generated projects change only in what they say: the update skill and the
  README's troubleshooting table explain the "is not UTF-8 text" message.
  Released after 12.0.1, which shipped first.

Runs on: Windows, and Linux through CI.

Other features: every command that uses `ScaffoldContext`, `WidgetVariants` or
`StateManagement` (`create feature`, `create table`, `create widget`, `api`)
must keep the outcome it has today for a Latin-1 or UTF-16 detection file.
`init`, `l10n`, `create model`, `create tests`, `create flavors`,
`create bloc` and `create scope` read through the same classes, so for them
too a file with NUL bytes now fails where it used to be read.
`create feature`'s own message for such files
(`test/create_feature_not_utf8_test.dart`,
`test/create_feature_unreadable_file_message_test.dart`) and the manifest
tests (`test/unreadable_manifest_test.dart`,
`test/unreadable_manifest_adopted_message_test.dart`) must keep passing.

## Decisions

- **Stop rather than guess** when a detection file is unreadable: a guess
  could write Riverpod code into a Bloc project. Files the run does not need
  never stop it, so `moarch update validation` keeps working.
- **The search for an old id in undecodable bytes only detects.** Rewriting a
  file in a guessed encoding could damage it.
- **`update` refreshes the rest, `create theme` does not**: one stray file
  should not block unrelated refreshes, but a half-changed theme would not
  compile.
- **NUL bytes count as unreadable**: no text file moarch reads contains one.
  Property lists stay in the search because Flutter still builds iOS apps from
  `ios/Runner/Info.plist` and writes it as XML; only the built app holds a
  binary copy, so a binary source file was converted by hand.
- **An unreadable `.moarch.yaml` still switches off the version check** (the
  project counts as supported). Changing that is noted under Later in the
  initiative's plan.
- **`create table` moves to B3**, which already rewrites how that command
  plans its edits. Keeping it here would exceed the size limit.

- **The docs and agent files describe this** (asked by the user during build,
  2026-12-29): the README, `AGENTS.md`, `GLOSSARY.md`, the repo's skills, and
  the generated update skill and README, which the plan had left unchanged.

- **`init` and `api generate` check their files before the first write**
  (added during build, 2026-12-29, after the attack and the review showed they
  could stop halfway; reported to the user the same day). They gain more than
  "what the shared readers give them", as Out of scope puts it.
- **A binary `project.pbxproj` gets its own advice**, to change any setting in
  Xcode, because converting it to XML would leave an id moarch cannot find
  (added during build, 2026-12-29, reported to the user the same day).

## Risk

Attack: yes. The commands read files other systems wrote and then rewrite the
developer's project. The attack should look at `init` meeting a file with NUL
bytes partway through, at false alarms that block a rename, and at scripts that
relied on `update` exiting 0.

## Tasks

1. The reader and its exception, used by `ScaffoldContext`, `WidgetVariants`
   and `StateManagement`; `create theme` and `update` stop on a detection
   file, naming all of them, and `create theme` on a file it would rewrite
   (covers AC6, AC7)
2. `update` skips an unreadable generated file and exits 1 (covers AC5, AC7)
3. `doctor` keeps going around an unreadable file (covers AC1, AC7)
4. `doctor --fix` leaves out the fixes that need one (covers AC2)
5. `package-name` stops on or reports unreadable files (covers AC3, AC4, AC7)
6. The `.moarch.yaml` message (covers AC8)
