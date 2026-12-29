# Project file reads: review

Date: 2026-12-29. Round 3.
Verdict: worthy
Reviewed changes: `3ab872435e4c8734`

## Must fix
None.

## Should fix
- **R21** (spec) `spec.md`: the up-front check of `init` and `api generate`, and the Xcode advice, were decided during build. Both were reported to the user, who asked for the commit and push once review was green; no separate approval of the two is on record.
- **R15** (smell, not fixed): the loop that prints unreadable files is in five commands, and one message is written twice.

## Nits
- **R10** `project_inspector.dart:533`: with `pubspec.yaml` unreadable, the hint still offers `--fix` for `.env`.
- **R16** `update_command.dart:376`: skipped files are listed under the message about option files.
- **R17** `update_command.dart:236`: `return exitCode` is always 0 there.
- **R18** `init_command.dart:2272`: two getters called only for their side effect.
- **R19** `test/manifest_encoding_message_test.dart:32`: splitting on spaces breaks in a temp folder with one.
- **R20**: ".fvmrc and l10n.yaml" is tested twice.
- **R22** `test/option_file_stops_command_test.dart:86`: the `l10n extract` case has no `.arb` file, so only its check for the file's name proves anything.

R5, R12, R13 and R14 from round 2 are resolved. R15 and the nits ship unfixed and
are on the initiative's Later list.

## Open attack findings
- **A6** (low): can be accepted. The spec defines a NUL byte as unreadable with this advice.
- **A11** (low): can be accepted. It needs a hand-added file in a folder swagger_parser owns, nothing is half-written, and `main` does the same.

## What is good
`init` and `api generate` use one condition for the up-front check and the later
read, so the two cannot drift apart. `doctor`'s `check` wrapper drops the
findings of a check whose file was unreadable.
