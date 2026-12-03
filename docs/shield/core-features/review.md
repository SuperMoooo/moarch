# Core features: review

Date: 2026-12-03. Round 2.
Verdict: worthy

The user's change, in which `--from` takes only a file, removes the code behind V1. Every finding sent back in round 1 is resolved:

- **V1:** resolved, by removal. An address is refused at `api_command.dart:248` with fixed text, and the value is never printed. `runner.dart` is identical to `main`.
- **V2:** resolved. The README and AGENTS diffs are only the ADR link and the `api generate` lines.
- **V3:** resolved. `name_check_test.dart:215` covers `empty-factories`.
- **V6:** resolved, by removal. No test starts a server any more.
- **V7:** resolved. `_SpecNotSaved` and `_InvalidSpec` each have their own doc line.
- **V14:** resolved. `.pubignore` says `/docs/`, and the test is named for what it checks.

## Must fix
None.

## Should fix
- **V17** (tests; accepted by the user 2026-12-03, "ship when Vision passes"; in harden-core's Later list) `test/api_from_address_refused_cli_test.dart:62-99`: each of the 8 spellings launches the CLI in a child process that compiles `bin/main.dart` from scratch. The file takes 75 s, and it is the last to finish in the full run, which adds load where `generated_format_test.dart` is known to flake. Keep one child-process case, and move the address shapes into `api_spec_from_file_test.dart`, which runs in-process.
- **V18** (rules: test names; accepted, as V17) `test/ultron_api_spec_kept_on_bad_fetch_test.dart:67`, `:78`: the test is still named for a URL and a bad fetch, but it now passes a saved file. Rename it to "…when the file given is not one".

## Nits
- **V19** (accepted, as V17) `api_command.dart:1` and `api_spec_from_file_test.dart:1`: `import 'dart:async';` is left over from the removed fetch and server code.
- **V20** (accepted, as V17; same kind as V16) The doc comment of `_saveSpec` (`api_command.dart:240-243`) wraps unevenly and runs to 104 columns. `api_spec_read_only_test.dart:57` runs to 86 columns.
- **V21** (accepted, as V17) The download step has two rough edges:
  - `README.md:542` and `skills_templates.dart:1580-1581` download `openapi.json` into the project root, which leaves a second copy beside `api/openapi.json`.
  - On Windows PowerShell 5.1, `curl -o` fails, because there `curl` is `Invoke-WebRequest`. `curl.exe` works in both shells.

## Ultron's open findings
- **U43** (low): resolved. The network input it attacked no longer exists.
- **U40-U42, U44, U45:** fixed in round 1, and still green.
- **U17, U18, U19 (rest)** (low): can be accepted for B1. The approved harden-core plan moves them to B15.
- Not re-running Ultron is acceptable. The change shrinks the attack surface, and the file input it touches was attacked as U2.

## What is good
- **The kind was closed by removing it:** after four returns of U43, the user's choice took out the whole input that kept leaking, instead of patching a fifth print.
- **Docs are tested like code:** `api_from_file_only_docs_test.dart` checks every generated document that names the command. The next feature should copy both.
