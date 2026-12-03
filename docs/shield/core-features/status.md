# core-features: status

Branch: `feature/core-features` from `main`. B1 of the harden-core initiative (`../harden-core/plan.md`).

| Date | Station | Result | Next |
|---|---|---|---|
| 2026-12-01 | Ultron | out of order, at the user's request: no spec, no build notes; attacking the existing core commands in the working tree (base: main, uncommitted changes included) | - |
| 2026-12-01 | Ultron | broke it: U1, U2, U3, U4, U5, U6 (high); U7-U15 medium and U16-U19 low also open | JARVIS |
| 2026-12-01 | JARVIS | fixed Ultron's findings: U1-U15, U16, U19 (partly); U17, U18 open | EDITH |
| 2026-12-01 | EDITH | passed (16/16 criteria); Ultron for: user input to disk and generated source, file writing and rollback, manifest and update safety, process execution; CI gate publish --dry-run fails (docs/ folder), user to decide | Ultron |
| 2026-12-01 | Ultron | broke it: U20, U21, U22 (high); U23-U26 medium, U27-U28 low also open; round-1 U1, U2, U5, U6, U8, U11 defeated in part | JARVIS |
| 2026-12-02 | JARVIS | fixed Ultron's findings: U20-U28; U17, U18, U19 (rest) still open | EDITH |
| 2026-12-02 | EDITH | failed: U24 (create widget says files are recorded after warning they cannot be); 26/27 criteria pass; CI gate publish --dry-run still exit 65, user to decide | JARVIS |
| 2026-12-02 | JARVIS | fixed EDITH's findings: U24 (create widget no longer claims files are recorded after a skipped save) | EDITH |
| 2026-12-02 | EDITH | passed (27/27 criteria); Ultron for: user input to disk and generated source, input from another system (fetch size unbounded), file writing and rollback, manifest safety, process execution; CI gate publish --dry-run still exit 65, user to decide | Ultron |
| 2026-12-02 | Ultron | broke it: U29, U30, U31 (high); U32-U34 medium, U35-U38 low also open; U17, U18, U19 (rest) still open; U20-U28 held | JARVIS |
| 2026-12-02 | JARVIS | fixed Ultron's findings: U29-U38; U17, U18, U19 (rest) still open | EDITH |
| 2026-12-02 | EDITH | passed (10/10 criteria, U1-U28 no regression); Ultron for: user input to generated source and disk, input from another system, file writing and rollback, manifest safety, process execution; CI gate publish --dry-run still exit 65, user to decide | Ultron |
| 2026-12-02 | Ultron | broke it: U39 (high); U40-U41 medium, U42-U45 low also open; U17, U18, U19 (rest) still open; U29-U38 held | JARVIS |
| 2026-12-02 | JARVIS | fixed Ultron's findings: U39-U45; U17, U18, U19 (rest) still open | EDITH |
| 2026-12-02 | EDITH | failed: U41 (partly: app_routes.dart, api_constants.dart, pubspec.yaml not UTF-8 still crash before the try); 6/7 criteria pass; CI gate publish --dry-run still exit 65, user to decide | JARVIS |
| 2026-12-02 | JARVIS | fixed EDITH's findings: U41 (a read failure before the first write is reported, exit 1, nothing written) | EDITH |
| 2026-12-02 | EDITH | passed (U41 now passes; U1-U45 no regression); Ultron for: user input to generated source and disk, input from another system, file writing and rollback, manifest safety, process execution; CI gate publish --dry-run still exit 65, user to decide | Ultron |
| 2026-12-03 | Fury | plan harden-core approved; this feature is its B1. Before Vision, three tasks: (1) a `.pubignore` that leaves out `docs/` and repeats every `.gitignore` rule, so `dart pub publish --dry-run` exits 0 and lists no `.iml`, `build/`, `coverage/` or `docs/` file; (2) exclude `docs/**` from the analyzer in `analysis_options.yaml`; (3) fold 11.7.1 back into 11.7.0: one 11.7.0 entry in CHANGELOG.md, and `pubspec.yaml` and `lib/src/version.dart` at 11.7.0 (overrides the release skill's bump-again rule for this release; see `../harden-core/plan.md`). U17, U18, U19 (rest) move to B15 | JARVIS |
| 2026-12-03 | JARVIS | built Fury's B1 tasks: `.pubignore`, analyzer exclude for `docs/**`, 11.7.1 folded into 11.7.0 | EDITH |
| 2026-12-03 | EDITH | passed (4/4 B1 criteria, U1-U45 no regression); Ultron not needed: the fix touched only packaging config, the changelog and the version string, no risk area; flaky: generated_format_test.dart near its 30 s timeout under load | Vision |
| 2026-12-03 | Vision | not worthy: V1 (U43 partly fixed); also sent back, at the user's choice: V2, V3, V6, V7, V14; V4, V5, V8-V13, V15, V16 accepted to harden-core's Later | JARVIS |
| 2026-12-03 | JARVIS | fixed Vision's findings: V1, V2, V3, V6, V7, V14 | EDITH |
| 2026-12-03 | EDITH | failed: V1-b (a --from URL with no host prints its credentials through an ArgumentError); V1, V2, V3, V6, V7, V14 pass | JARVIS |
| 2026-12-03 | JARVIS | fixed EDITH's findings: V1-b (fetchOverHttp turns HttpClient's ArgumentError into a credential-free HttpException) | EDITH |
| 2026-12-03 | EDITH | failed: V1-c (an http address the URL parser refuses prints its credentials as a file path); V1-b now passes | JARVIS |
| 2026-12-03 | JARVIS | fixed EDITH's findings: V1-c, by closing the kind: the runner's RedactingLogger removes --from credentials from every printed line | EDITH |
| 2026-12-03 | EDITH | failed: V1-d (credentials print when --from is spelled -f); V1-c passes for --from and ftp:// | JARVIS |
| 2026-12-03 | JARVIS | fixed EDITH's findings: V1-d (the runner registers the parser's own from values); a password with an unencoded / is redacted too | EDITH |
| 2026-12-03 | EDITH | stopped: round 11 tested code the user's change removes | JARVIS |
| 2026-12-03 | JARVIS | built the user's change: api generate --from takes only a file (no network); V1-V1-d's fetch and redaction code removed | EDITH |
| 2026-12-03 | EDITH | passed (8/8 criteria; V1-d passes; no regression); Ultron not needed: the change removes the network input, and the file input it touches was attacked in earlier rounds (U2) | Vision |
| 2026-12-03 | Vision | worthy; V17-V21 accepted by the user (ship when Vision passes), in harden-core's Later; retro at the initiative's end | FRIDAY |
| 2026-12-03 | FRIDAY | shipped: pushed to main as 11.7.0 (no pull request, the user's ship decision), published to pub.dev once CI on main passed | /steward |
