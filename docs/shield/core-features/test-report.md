# Core features: test report

Date: 2026-12-03. Round 12: the user's change, in which `api generate --from` takes only a file.

Verified on: local tests and the real CLI (compiled) on Windows 11. CI on `ubuntu-latest` was not run. The address refusal is a regex on the raw argument and does not depend on the platform.

| Command | Result |
|---|---|
| `dart test`, before the new tests | 1955 passed, 0 failed |
| `dart analyze --fatal-infos` | no issues |
| `dart format --output=none --set-exit-if-changed .` | 276 files, 0 changed |
| Version gate | 11.7.0 in both |
| `git diff main -- lib/src/runner.dart` | identical to `main` |
| A grep for the fetch and redaction code | none left in the CLI; the `HttpClient` matches are the generated app's Dio templates |
| The 2 new test files, 3 runs | 11/11 every run |
| The real CLI: 11 address spellings, plus `--help` | `evidence/from-file-only-cli.log` |

| Criterion | Proved by | Result |
|---|---|---|
| C1 An address is refused (exit 1) with the `curl` line, and nothing is written | `test/api_spec_from_file_test.dart`: "an address given to --from is refused before anything is read or written"; `test/api_from_address_refused_cli_test.dart` (8 tests, real CLI) | pass |
| C2 The refusal never prints the value: `--from x`, `--from=x`, `-f x`, `-fx`, an unclosed `[`, `ftp://`, `HTTPS://`, an unencoded `/` in a password | `test/api_from_address_refused_cli_test.dart`; evidence log | pass |
| C3 A spec file is still copied to `api/`, and the config points at it | `test/api_command_test.dart`: "saves the spec and points the config at it" | pass |
| C4 Validation and safe saving still hold for a file | `test/api_spec_from_file_test.dart`, `api_spec_read_only_test.dart`, `ultron_api_spec_kept_on_*_test.dart` | pass |
| C5 No network code is left, and the runner is back to `main` | the grep and the `git diff` | pass |
| C6 The help and the invocation say `<path>` | `api_command_test.dart`; `--help` in the evidence log | pass |
| C7 The generated docs give `--from` a file, never an address | `test/api_from_file_only_docs_test.dart` (3 tests); `api_client_templates_test.dart` | pass |
| C8 README and CHANGELOG no longer describe fetching, a timeout, a size limit or redaction | the diffs, read | pass |
| V1-d (round 10's failure) | `api_from_address_refused_cli_test.dart`, the `-f` spellings, 3/3 | pass |
| V2, V3, V6, V7, V14, B1 and U1-U45: no regression | full suite: 1955 passed | pass |

## Failures
None.

**Noted, not counted:**
- **Malformed addresses with no `scheme://`** are read as file paths, and "Could not read the API spec from $from" prints them back whole: `http:/user:pass@…` (one slash), ` http://…` (a leading space), `http:\\…` and `//user:pass@host/…`. No request is made: it is the user's own input printed back, and the CHANGELOG no longer promises otherwise.
- **`file:///C:/…`** gets the message about downloading from the backend, which reads oddly for a local file URI.
- **Read failures are caught only as `FileSystemException`.** EDITH found no input that throws anything else.

## Added this round
- `test/api_from_address_refused_cli_test.dart`: "an address given as <spelling> is refused, its credentials are not printed, and the saved spec stays", 8 spellings through the real CLI. It adds about 90 s to the suite.
- `test/api_from_file_only_docs_test.dart`: "<doc> gives --from a file, never an address", 3 tests.
- `evidence/from-file-only-cli.log`

## Risk areas the changes touch
- **User input that reaches a file:** `lib/src/commands/api_command.dart`. The `--from` path is read, and its content is written into `api/`. The area is smaller than before: input from another system (HTTP) is gone.
- **None:** the template changes are doc text only, and `runner.dart` is back to `main`.
