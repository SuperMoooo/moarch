import '../../utils/state_management.dart';

/// The procedures a coding agent follows for the tasks it gets asked most.
///
/// `AGENTS.md` states the rules; a skill is the step-by-step for one task —
/// add a feature, add an action, add an env key — with the moarch command
/// that starts it and the files it has to reach. Agents load a skill's body
/// only when its description matches the task, so this is where the detail
/// lives that would make `AGENTS.md` too long to read on every turn.
///
/// Each skill is written once, to `.agents/skills/<name>/SKILL.md`: the
/// directory Codex, Cursor, Gemini CLI and Copilot read. Claude Code reads
/// only `.claude/skills/`, so it gets [claudeSkill] — the same name and
/// description over a pointer to the `.agents` copy, the way `CLAUDE.md`
/// imports `AGENTS.md` — rather than a second body that drifts.
abstract final class SkillsTemplates {
  /// Every skill a project ships, in the order `AGENTS.md` lists them.
  ///
  /// The first one is how a project is recognised as having the skills
  /// (`ScaffoldContext.hasAgentSkills`), so a new skill goes after it.
  static const List<AgentSkill> all = [
    AgentSkill._(
      'add-feature',
      'Add a new feature to this moarch Flutter project — a screen backed by '
          'its own data. Scaffolds every layer with `moarch create feature`, '
          'then fills in the model, the data layer, the state and the screen. '
          'Use when asked to add a feature, module, section or screen that '
          'needs its own data.',
    ),
    AgentSkill._(
      'plan-feature',
      'Plan a feature in this moarch project before any code is written, by '
          'interviewing the user until every decision is settled. Asks about '
          'the data, the screens and their states, the actions, the route and '
          'the platform needs in rounds, each question with a recommended '
          'answer, then lists the moarch commands and skills that build it. '
          'Use only when the user asks to plan, scope, design or be grilled '
          'on a feature — never for a change that is already specified.',
    ),
    AgentSkill._(
      'add-endpoint',
      'Add or change a backend call in this moarch project: the datasource '
          'method and the repository method that calls it. Use when '
          'a feature needs to fetch, create, update or delete something it '
          'does not yet reach.',
    ),
    AgentSkill._(
      'add-action',
      'Add a user action to an existing screen in this moarch project — a '
          'save, delete, submit, refresh or toggle — through the state '
          "holder's runAction, with its loading, toast and navigation. Use "
          'when a button or gesture has to do something.',
    ),
    AgentSkill._(
      'add-model',
      'Add or change a freezed model in this moarch project, from a sample '
          'JSON payload or by hand, and regenerate its code. Use when a '
          'feature needs a new data type or a field added, renamed or '
          'retyped.',
    ),
    AgentSkill._(
      'build-screen',
      'Build or change a screen in this moarch project from the UI kit and '
          'design tokens, with its skeleton, its route and its strings. Use '
          'for any UI work: a new view, a layout change, a widget, a sheet or '
          'a dialog.',
    ),
    AgentSkill._(
      'preview-widget',
      'Preview a widget or a part of a screen in this moarch project with '
          "Flutter's widget previewer (`@Preview`), in both themes and at the "
          'sizes that matter, without running the app. Use when building or '
          'restyling UI, or when asked for a preview of a widget.',
    ),
    AgentSkill._(
      'add-env-key',
      'Add a configuration value or secret (API key, URL, feature flag) to '
          'this moarch project through .env and AppEnv. Use whenever code '
          'needs a value that differs per environment or must not be '
          'committed.',
    ),
    AgentSkill._(
      'native-code',
      'Call Android or iOS code from this moarch project: your own Kotlin and '
          'Swift through Pigeon, or a platform SDK straight from Dart with '
          'JNIgen and FFIgen. Picks the tool, generates the bindings and '
          'wraps them in a service. Use when a feature needs something only '
          'the platform has and no maintained package covers it.',
    ),
    AgentSkill._(
      'write-tests',
      'Write or update tests in this moarch project: generate them with '
          '`moarch create tests`, then complete them. Use when asked for '
          'tests, after adding a state-holder method or an endpoint, or when '
          'a generated test fails.',
    ),
    AgentSkill._(
      'fix-bug',
      'Find and fix a bug in this moarch project by reproducing it first. '
          'Finds the layer that owns the symptom, writes a test or a command '
          'that fails because of it, fixes the cause there and keeps the '
          'test. Use when something is broken, throws, shows the wrong data '
          'or state, or fails for a reason that is not obvious.',
    ),
    AgentSkill._(
      'update-scaffold',
      "Refresh this project's moarch-generated files against newer moarch "
          'templates and fix what `moarch doctor` reports, without losing '
          'local edits. Use when asked to update moarch, sync the scaffold, '
          'or when a generated file looks out of date.',
    ),
    AgentSkill._(
      'review',
      "Review a change in this moarch project against the project's "
          'architecture rules (layers, state, DI, UI kit, tokens, codegen) '
          'and report every violation with file and line. Use when asked to '
          'review a diff, a branch or a PR, and before calling your own '
          'change done.',
    ),
    AgentSkill._(
      'make-readable',
      'Make code in this moarch project easier to read without changing what '
          'it does: names that say what a variable, function or class is, '
          'functions that do one thing, and comments cut to the few facts '
          'the code cannot carry. Use when asked to clean up, '
          'clarify, rename, document or comment code, or when code is hard '
          'to follow.',
    ),
    AgentSkill._(
      'explain',
      'Explain what code in this moarch project does, step by step, and '
          'teach the Flutter and Dart behind it with the project\'s own code '
          'as the example: traces a launch, a tap or a request through every '
          'layer, names each concept with a short explanation and a link to '
          'the official docs, and ends with a way to see it happen. Use when '
          'asked how something works, why it is written that way, what '
          'happens when…, or to learn Flutter.',
    ),
    AgentSkill._(
      'api',
      'Work with the API client generated from the API spec in this moarch '
          'project: regenerate lib/core/api/ after the backend changes, and '
          'reach a new endpoint from a feature through its datasource and '
          'repository. Use when the backend API changed, an endpoint is '
          'missing from the app, or a call does not match the server.',
      apiClientOnly: true,
    ),
  ];

  /// The skills a project with or without the API client ships: [all], less
  /// the ones only the API client makes sense of.
  static List<AgentSkill> forProject({required bool withApiClient}) => [
    for (final skill in all)
      if (withApiClient || !skill.apiClientOnly) skill,
  ];

  /// The skill named [slug] (`add-feature`), or `null`.
  static AgentSkill? bySlug(String slug) {
    for (final skill in all) {
      if (skill.slug == slug) return skill;
    }
    return null;
  }

  /// Returns `.agents/skills/<name>/SKILL.md` for [skill].
  static String skill(AgentSkill skill, SkillOptions o) {
    final body = switch (skill.slug) {
      'add-feature' => _addFeature(o),
      'plan-feature' => _planFeature(o),
      'add-endpoint' => _addEndpoint(o),
      'add-action' => o.bloc ? _addActionBloc(o) : _addActionRiverpod(o),
      'add-model' => _addModel(o),
      'build-screen' => _buildScreen(o),
      'preview-widget' => _previewWidget(o),
      'add-env-key' => _addEnvKey(o),
      'native-code' => _nativeCode(o),
      'write-tests' => _writeTests(o),
      'fix-bug' => _fixBug(o),
      'update-scaffold' => _updateScaffold(),
      'review' => _review(o),
      'make-readable' => _makeReadable(o),
      'explain' => _explain(o),
      'api' => _apiClient(o),
      _ => throw ArgumentError.value(skill.slug, 'skill', 'unknown skill'),
    };
    return '${_frontmatter(skill)}\n$body';
  }

  /// Returns `.claude/skills/<name>/SKILL.md` for [skill]: the name and
  /// description Claude Code matches on, over a pointer to the one body in
  /// `.agents/skills/`.
  static String claudeSkill(AgentSkill skill) =>
      '''
${_frontmatter(skill)}
Read `${skill.agentsPath}` and follow it.

<!-- The steps live in .agents/skills/, which every other coding agent reads;
     Claude Code only looks in .claude/skills/, so this file points there.
     Both are generated by moarch — `moarch update ai` refreshes them, and
     never overwrites one you have edited. -->
''';

  /// Returns `.claude/settings.json`: the checks every change runs, allowed
  /// without a prompt, and the files the project's rules say never to touch,
  /// denied — so the rule is enforced rather than only stated.
  ///
  /// [withApiClient] denies edits to `lib/core/api/`, which
  /// `moarch api generate` rewrites on every run.
  static String claudeSettings({
    required bool bloc,
    bool withApiClient = false,
  }) =>
      '''
{
  "\$schema": "https://json.schemastore.org/claude-code-settings.json",
  "permissions": {
    "allow": [
      "Bash(fvm flutter pub get)",
      "Bash(fvm flutter analyze *)",
      "Bash(fvm flutter test *)",
      "Bash(fvm dart format *)",
      "Bash(fvm dart run build_runner build *)",${bloc ? '\n      "Bash(bloc lint *)",' : ''}
      "Bash(moarch create widget --list)",
      "Bash(moarch update --list)",
      "Bash(moarch doctor)"
    ],
    "deny": [
      "Read(./.env)",
      "Edit(**/*.g.dart)",
      "Edit(**/*.freezed.dart)",${withApiClient ? '\n      "Edit(./lib/core/api/**)",' : ''}
      "Edit(./.moarch.yaml)"
    ]
  }
}
''';

  /// Returns `.mcp.json`, which starts the Dart MCP server for Claude Code:
  /// the tools that launch the app, hot reload it and read its runtime errors
  /// and widget tree. Through `fvm`, so the server is the pinned SDK's.
  static String mcpJson() =>
      '''
{
  "mcpServers": $_dartMcpServer
}
''';

  /// Returns `.gemini/settings.json`, which points Gemini CLI at `AGENTS.md`
  /// — it reads only `GEMINI.md` unless told otherwise — and starts the same
  /// Dart MCP server as [mcpJson].
  static String geminiSettings() =>
      '''
{
  "context": {
    "fileName": ["AGENTS.md", "GEMINI.md"]
  },
  "mcpServers": $_dartMcpServer
}
''';

  /// The one server entry [mcpJson] and [geminiSettings] share.
  static const _dartMcpServer = '''
{
    "dart": {
      "command": "fvm",
      "args": ["dart", "mcp-server"]
    }
  }''';

  /// The `AGENTS.md` section listing the skills, for agents that do not
  /// discover them on their own.
  static String agentsMdSection({bool withApiClient = false}) {
    final rows = [
      for (final skill in forProject(withApiClient: withApiClient))
        '| [`${skill.name}`](${skill.agentsPath}) | ${skill.summary} |',
    ].join('\n');
    return '''
## Skills

Step-by-step procedures for the common tasks live in `.agents/skills/`
(Claude Code: `.claude/skills/`, which point there). Agents that support
skills load them on their own; otherwise, read the matching `SKILL.md` before
starting the task.

| Skill | For |
|---|---|
$rows

Generic skills can be installed beside these: Flutter ones (for example
`flutter-fix-layout-issues` from `flutter/skills`) and process ones (for
example `grill-me`, `domain-modeling` and `handoff` from `mattpocock/skills`).
Where one disagrees with this file — a ViewModel on `ChangeNotifier`,
hand-written `fromJson`, `http` instead of the project's client, a
model-to-entity mapper, a `domain/` layer, a repository interface with an
`_impl` — this file wins.
''';
  }

  static String _frontmatter(AgentSkill skill) =>
      '''
---
name: ${skill.name}
description: ${_yaml(skill.description)}
---
''';

  /// [value] as a double-quoted YAML scalar. A description holds `: ` and
  /// backticks, which a plain scalar cannot, and an agent that fails to parse
  /// the frontmatter drops the skill without a word.
  static String _yaml(String value) =>
      '"${value.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';

  /// The header every body opens with.
  static String _intro(String title) =>
      '''
# $title

Generated by moarch; `moarch update ai` refreshes it. Every rule in
`AGENTS.md` applies — this is the procedure, not a replacement for them.
''';

  static String _done(SkillOptions o) =>
      '''
## Done when

```bash
fvm dart format .
fvm flutter analyze
fvm flutter test
```${o.bloc ? '\n\nand `bloc lint .` reports nothing new.' : ''}
''';

  static const _buildRunner = 'fvm dart run build_runner build';

  // ── make-readable ──────────────────────────────────────────────────────────

  static String _makeReadable(SkillOptions o) {
    final holder = o.bloc ? 'bloc' : 'notifier';
    return '''
${_intro('Make code readable')}
The goal is code someone new can follow on the first read. Behaviour does not
change: the same inputs give the same outputs, and every test that passed
before passes after.

## 0. Before touching anything

- Read the code **and its callers** (search for each name you might change).
- Run the checks once, so you know what "still passes" means:
  `fvm flutter analyze` and `fvm flutter test`.
- Keep a readability change apart from a behaviour change. If you find a bug
  on the way, say so and fix it separately (`moarch-fix-bug`).

## 1. Names

A name should say **what the thing is in this app's words**, not how it is
stored or that it is a variable.

| Instead of | Write | Why |
|---|---|---|
| `data`, `info`, `item`, `obj`, `temp`, `value`, `result` | `order`, `unpaidInvoices`, `signedInUser` | Says what it holds |
| `list`, `orderList`, `ordersMap` | `orders`, `ordersById` | Plural for collections; no type in the name |
| `flag`, `check`, `status` (a `bool`) | `isLoading`, `hasMorePages`, `canSubmit` | A `bool` reads as a yes/no question |
| `handle()`, `process()`, `doStuff()`, `manage()` | `submitOrder()`, `retryUpload()` | A function is a verb for what it does |
| `onTap` doing three things | `onTap: _openOrder` | The handler's name says the outcome |
| `getData()` that also saves | `fetchAndCacheOrders()` | No hidden side effects in a name |
| `t`, `d`, `x`, `cb`, `ctx` | `timeout`, `duration`, `callback`, `context` | No abbreviations (`id`, `url`, `json` are fine) |
| `timeout = 30` | `timeoutSeconds = 30` or a `Duration` | Units in the name, or in the type |
| `notDisabled`, `!isNotValid` | `isEnabled`, `isValid` | No double negatives |
| `OrderManager`, `OrderHelper`, `OrderUtils` | What it really is: `OrderRepository`, `OrderPriceCalculator` | "Manager" and "helper" hide the job |

Use the project's own vocabulary so the same thing has the same name
everywhere: `<Name>Model`, `<Name>Repository`, `<Name>RemoteDataSource`, the
$holder, `<Name>View`${o.bloc ? ', `<Name>Page`, events in the past tense (`OrderDeleted`)' : ''}.
Dart style: `UpperCamelCase` types, `lowerCamelCase` members, `snake_case`
files, a leading `_` for anything used only inside its file. Single letters
only for a loop index (`i`) or a short lambda (`(e) => e.id`).

**Renaming safely:**
- Rename with the editor's rename refactor (F2 in VS Code), which updates
  every reference, then search for the old name to catch strings and docs.
- **A freezed model's field is its JSON key.** Renaming `fullName` changes
  what is read from the API. Keep the wire name with
  `@JsonKey(name: 'full_name')`, then run `$_buildRunner`.
- Never edit `*.g.dart` or `*.freezed.dart`; regenerate them.
- Renaming inside a file moarch generated is fine, but `moarch update` will
  then treat the file as edited and leave it alone.

## 2. Structure

- **One job per function.** If you need "and" to describe it, or it is
  longer than ~30 lines, split it into functions whose names say each step.
- **Return early** instead of nesting: handle the empty, error and
  not-allowed cases first, then the main path without indentation.
- **Name complex conditions:**

  ```dart
  // Hard to read:
  if (user != null && !user.isBlocked && cart.items.isNotEmpty && !isLoading) …

  // Easy to read:
  final canCheckout =
      user != null && !user.isBlocked && cart.items.isNotEmpty && !isLoading;
  if (canCheckout) …
  ```

- **No magic numbers:** a spacing or radius is an `AppDesign` token, any
  other number a named `const` (`const maxRetries = 3;`).
- **Widgets:** a section of a screen becomes a public class in its own file
  in the screen's `widgets/` folder (`order_header.dart` →
  `OrderHeader`), never a private `_Header` class in the view or a
  `_buildHeader()` method — the class gets its own rebuilds and its name
  shows in DevTools.
- Delete commented-out code and unused imports; git keeps the history.

## 3. Comments

Aim for almost none: a comment is a claim nothing checks, and it drifts while
the code moves on. Take each comment you touch through the first move that
fits:

1. **Restates the code or narrates history** (`// loop over orders`,
   `// now uses the cache`) → delete it.
2. **Explains what the code does** → make the code say it (a name, a
   widget, a constant), then delete it. A business rule becomes a named
   function plus a test: `canShipAlone(order)`, not `// under 10 € ships
   with another order`.
3. **Explains a design** → move it to `docs/` if the docs lack it, then
   delete it.
4. **Vouches for the code** (`best approach`, `do not change`) → delete it;
   when a real constraint stands behind it, write the test that fails when it
   breaks.
5. **Keep** one line only for what a reader would otherwise break:

| Kept | Example |
|---|---|
| A workaround for an outside bug | `// The API sends "null" as a string (ticket #123).` |
| A platform or library quirk | `// iOS ignores this below 15.` |
| A regex's format | `// PT postcode: 4 digits, a dash, 3 digits.` |

- **Doc comments (`///`)**: one line on every public class and method,
  saying what it is for or what a caller must know (what it throws, what
  null means).
- A `// TODO:` carries a ticket or a condition: `// TODO(#123): page past 100 orders.`

## 4. Report

Finish with:

1. The renames, as `old → new`, with one line on why for any that is not
   obvious.
2. What you split or moved, and the comments you deleted, moved to docs or
   kept, by `path:line`.
3. Anything you left alone on purpose, and why (a public API, a generated
   file, a name the backend dictates).

${_done(o)}''';
  }

  // ── explain ────────────────────────────────────────────────────────────────

  static String _explain(SkillOptions o) {
    final stateConcepts = o.bloc
        ? '''
| `Bloc`, events and `emit` | A screen sends an event (`OrderDeleted`); the bloc handles it and `emit`s a new state; the UI redraws from that state. | [bloclibrary.dev](https://bloclibrary.dev/bloc-concepts/) |
| `BlocProvider` / `context.read` | Puts a bloc in the widget tree so the widgets below can find it. | [flutter_bloc](https://bloclibrary.dev/flutter-bloc-concepts/) |
| `BlocConsumer`: `builder` vs `listener` | `builder` draws for every state; `listener` runs once per change, for toasts and navigation. | [flutter_bloc](https://bloclibrary.dev/flutter-bloc-concepts/#blocconsumer) |
| `Equatable` | Two states with the same fields are equal, so bloc skips a redraw that would change nothing. | [equatable](https://pub.dev/packages/equatable) |'''
        : '''
| `AsyncNotifier` and `AsyncValue` | The notifier loads and changes the data; the state is loading, data or error, and the screen draws whichever it is. | [riverpod.dev](https://riverpod.dev/docs/essentials/first_request) |
| `ref.watch` vs `ref.read` | `watch` in `build` redraws when the value changes; `read` in a callback reads it once. | [riverpod.dev](https://riverpod.dev/docs/essentials/combining_requests) |
| `ConsumerWidget` | A widget that can reach providers through `ref`. | [riverpod.dev](https://riverpod.dev/docs/concepts2/refs) |''';
    final runIt = o.withDartMcp
        ? 'With the Dart MCP server (`.mcp.json`) you can run the app, hot '
              'reload it and read its widget tree yourself — do, and show the '
              'user what you saw.'
        : 'Ask the user to run it (`fvm flutter run`) and tell you what they '
              'see.';
    return '''
${_intro('Explain the code and teach the Flutter behind it')}
The user should leave knowing **what happens, in what order, and why** — and
the next time, need you a little less. Do not change code while explaining
unless asked; if the code is what makes it hard to follow, say so and offer
`moarch-make-readable`.

## 1. Answer first, then show the path

Start with the answer in one or two plain sentences. Then trace it through
the files, in the order it runs, quoting the few lines that matter as
`path:line`. Number the steps.

Where things start in this project:

| What happens | Starts at | Then |
|---|---|---|
| The app opens | `lib/main.dart` | `setupInjector()` (`lib/config/di/`) registers every service, then `runApp`${o.withRouter ? ', then the router (`lib/config/router/`) picks the first screen' : ''} |
| A screen appears | its route${o.withRouter ? ' in the feature\'s `presentation/<feature>_routes.dart`' : ''} | ${o.bloc ? 'the page creates the bloc and adds the first event; the view draws its states' : 'the view `watch`es its notifier, whose `build()` loads the data'} |
| The user taps something | the view's `onPressed` | the ${o.bloc ? 'bloc gets an event' : 'notifier method runs'} → `runAction` → the repository → the datasource${o.withDio ? ' → Dio → the API' : ''}${o.withFirestore ? ' / Firestore' : ''}${o.withLocalCache ? ' (and the local cache)' : ''} → a new state → the view redraws |
| Something fails | the datasource throws an `AppException` | `runAction` turns it into the state's error, and the view shows a toast or the error screen |

For anything with more than three steps, draw it:

```
OrdersListView ──tap──▶ ${o.bloc ? 'OrdersListBloc (OrderDeleted)' : 'OrdersListNotifier.deleteOrder'}
                      │ runAction
                      ▼
               OrdersRepository.delete ──▶ OrdersRemoteDataSource ──▶ API
                      │
                      ▼
              new state (success / error) ──▶ OrdersListView redraws, toast
```

## 2. Name every concept you pass

The first time a concept comes up, stop for one plain sentence on what it
is, why it is used here, and the official link. Do not assume the user knows
it; do not lecture past what the question needs.

| Concept | In one sentence | Read more |
|---|---|---|
| Widget, `build` and rebuilds | A widget describes part of the screen; Flutter calls `build` again whenever what it depends on changes. | [docs.flutter.dev](https://docs.flutter.dev/ui) |
| `StatelessWidget` / `StatefulWidget` | Stateless draws only from its inputs; stateful keeps values (a controller, a counter) between rebuilds. | [docs.flutter.dev](https://docs.flutter.dev/ui/interactivity) |
| `BuildContext` | The widget's place in the tree — how it finds the theme, the navigator and the state above it. | [api.flutter.dev](https://api.flutter.dev/flutter/widgets/BuildContext-class.html) |
| `const` widgets | Built once and reused, so Flutter skips rebuilding them. | [docs.flutter.dev](https://docs.flutter.dev/perf/best-practices) |
| `initState` / `dispose` | Run once when a stateful widget appears and when it goes; controllers are created and closed there. | [api.flutter.dev](https://api.flutter.dev/flutter/widgets/State-class.html) |
| `Future`, `async`, `await` | Work that finishes later (a request); `await` waits without freezing the screen. | [dart.dev](https://dart.dev/libraries/async/async-await) |
| `Stream` | Values that arrive over time (live data, connectivity). | [dart.dev](https://dart.dev/libraries/async/using-streams) |
| `mounted` | After an `await` the screen may be gone; check before using its `context`. | [api.flutter.dev](https://api.flutter.dev/flutter/widgets/State/mounted.html) |
$stateConcepts
| get_it (`getIt<T>()`) | One place that builds each service once and hands it to whoever asks — the files in `lib/config/di/`. | [get_it](https://pub.dev/packages/get_it) |
| freezed models and `build_runner` | You write the fields; code generation writes `copyWith`, equality and JSON (`*.freezed.dart`, `*.g.dart`). | [freezed](https://pub.dev/packages/freezed) |${o.withRouter ? '\n| GoRouter | Maps a path (`/orders/7`) to a screen, and redirects (signed out → login). | [go_router](https://pub.dev/packages/go_router) |' : ''}${o.withDio ? '\n| Dio and interceptors | The HTTP client; interceptors add the token and retry before a request leaves. | [dio](https://pub.dev/packages/dio) |' : ''}

Link the concept to *this* code: "here, ${o.bloc ? 'the `builder` of the `BlocConsumer` on line 14' : '`ref.watch` on line 14'} is why the
list redraws after a delete". If you are not sure how a package behaves,
read its source or docs before answering — never guess an API.

## 3. Let them see it happen

Give one small thing to try, so the explanation becomes something they saw:

- add a `debugPrint('deleteOrder: id=\$id');` at a step and watch the
  console as they tap;
- change a value and hot reload (`r` in the terminal running the app);
- open DevTools (`fvm dart devtools`, or the link `fvm flutter run`
  prints): the Widget Inspector shows the tree, "Highlight repaints" and the
  rebuild counts show what redraws, the Network tab shows each request.

$runIt

## 4. Check, then go one step further

End with one short question that checks the key idea (${o.bloc ? '"what would happen if the toast were shown in `builder` instead of `listener`?"' : '"what would happen if the view used `read` instead of `watch` here?"'}) or a prediction to test, and
offer the next thing worth learning from this code. Match the user's level:
if they already know a concept, skip it; if a word confused them, explain it
again differently, with a smaller example.

## After changing code

Whenever you change code for this user — in this skill or any other — end
with a recap in plain words:

1. **What changed:** the files, and what each change does.
2. **What happens now:** the path through the app, step by step, as above.
3. **New concepts:** any Flutter or Dart idea the change used, one sentence
   and a link each.
4. **See it yourself:** where to tap, or what to run, to watch it work.
''';
  }

  // ── add-feature ────────────────────────────────────────────────────────────

  static String _addFeature(SkillOptions o) {
    final holder = o.bloc
        ? '`<name>_list_bloc.dart` (+ `_event`, `_state`), '
              '`<name>_list_page.dart`'
        : '`<name>_list_notifier.dart`, `<name>_list_state.dart`';
    final scaffold = o.withDio && o.withFirestore
        ? '''

   It asks which layers to generate on stdin. This project has both Dio and
   Firestore; the first item is the Dio datasource:

   ```bash
   echo | moarch create feature <name>              # Dio datasource
   printf '2\\n\\n' | moarch create feature <name>   # Firestore datasource
   ```'''
        : '''

   It asks which layers to generate on stdin; an empty line takes the
   defaults (${o.withLocalCache && !o.withDio && !o.withFirestore ? 'local datasource' : 'remote datasource${o.withLocalCache ? ', local cache datasource' : ''}'}, repository, ${o.bloc ? 'bloc' : 'notifier'}, view):

   ```bash
   echo | moarch create feature <name>
   ```
${o.withLocalCache ? '''
   With the local datasource, the repository caches: `fetchAll` saves the
   API's list to `LocalCache` and answers from it offline, and `watchAll`
   follows it. Once the model has its fields, `moarch create table <name>`
   gives the feature a drift table of its own, for screens that filter or
   search offline.${o.withSync ? """ Its `create` / `update` / `delete` change the cache and queue
   the `SyncRequest` the remote datasource describes; point those at the
   real API.""" : ''}

   Unticking the remote datasource and keeping the local one makes a feature
   with no API: the repository reads and writes `LocalCache` alone
   (`create` / `update` / `delete` included)${o.bloc ? ', and the bloc loads it through `fetchAll`' : ', and the screen follows `watchAll`'}.''' : '''
   `--all` also adds a local cache datasource.'''}''';
    final stateFields = o.bloc
        ? 'the constructor, `copyWith` and `props`'
        : 'the constructor and `copyWith` (with `?? this.x`)';
    return '''
${_intro('Add a feature')}
A feature is one folder under `lib/features/<name>/` with every layer in it.
If the feature already exists, use `moarch-add-endpoint`, `moarch-add-action`
or `moarch-build-screen` (`moarch create screen`) instead. If the user asked to plan it first,
`moarch-plan-feature` comes before this.

## Steps

1. **Scaffold it** — never create the folders by hand. `<name>` is
   snake_case (`order_history`).
$scaffold

   It writes `data/models/<name>_model.dart`, `data/repositories/<name>_repository.dart`,
   the datasource(s) and the first screen in `presentation/list/` ($holder,
   `<name>_list_view.dart`; `--screen <folder>` names it otherwise), and registers the data layer in `lib/config/di/data_module.dart`${o.bloc ? ' and the bloc\n   in `presentation_module.dart`' : ''} above `// moarch:registrations`.${o.withRouter ? '\n   It adds the route too: `AppRoutes.<name>` and a `GoRoute` to the\n   ${o.bloc ? 'page' : 'view'} in `presentation/<name>_routes.dart`, above `// moarch:routes`.' : ''}${o.withDio ? '\n   With a Dio datasource, the endpoint goes into `ApiConstants` above\n   `// moarch:endpoints`.' : ''}
   Read what it printed before going on.

2. **The model** — fields on `data/models/<name>_model.dart`, then
   `$_buildRunner`. Follow `moarch-add-model`.

3. **The data layer** — the repository hands `fetchAll` on to the remote
   datasource, whose request is a placeholder (without a remote datasource,
   the repository throws `UnimplementedError`). The ${o.bloc ? 'bloc calls it on `Started`' : "notifier's `build` calls it"}, so
   the screen fails until it is real. Point it at the real endpoint, and add
   any other call, with `moarch-add-endpoint`.

4. **The state** — add what the screen draws to the state class: $stateFields.
   ${o.bloc ? 'Set it in `_onStarted`.' : 'Return it from `build()`.'}

5. **The screen** — `_body` in the view, from the UI kit, and the loading
   skeleton in `list/widgets/<name>_list_skeleton.dart`. Follow
   `moarch-build-screen`.

6. **The other screens** — `moarch create screen <name> <screen>` for each
   (`create`, `detail`…). Every screen has its own folder and its own
   ${o.bloc ? 'bloc' : 'notifier'}; what several use goes in `presentation/shared/`.

7. **Actions** — every button that does something: `moarch-add-action`.

8. **Tests** — `moarch create tests <name>`, then `moarch-write-tests`.

${_done(o)}''';
  }

  // ── plan-feature ───────────────────────────────────────────────────────────

  static String _planFeature(SkillOptions o) {
    final holder = o.bloc ? 'bloc' : 'notifier';
    final source = o.withDio && o.withFirestore
        ? '''
- **Where the data lives** — this project has both a REST client (Dio) and
  Firestore, and `moarch create feature` asks which one. For REST: each
  endpoint's method, path and payload. For Firestore: the collection, the
  document's shape, and whether the screen watches it live or fetches once.'''
        : o.withDio
        ? '''
- **The endpoints** — each call's method, path, parameters and payload. Paths
  end up in `ApiConstants`.'''
        : o.withFirestore
        ? '''
- **The collection** — its path, the document's shape, and whether the screen
  watches it live (`watchAll`) or fetches it once.'''
        : '''
- **Where the data comes from** — the project has no generated client, so
  which SDK or API the datasource calls, and what it returns.''';
    final navigation = o.withRouter
        ? '''
- **The route** — its path (`/orders`, `/orders/:id`) and what opens it.
  `moarch create feature` adds the feature's own route; every other screen
  needs one added by hand.
- **What a screen needs to load** — an id in the path, a query. Where
  `AGENTS.md` says any route can be opened from a link, that is all a screen
  may load from: never `extra`, never what the previous screen left behind.'''
        : '''
- **How the user gets there** — what opens each screen, and what it is
  passed.''';
    final scope = o.bloc
        ? '''

- **Who else needs the bloc** — a sheet, dialog or pushed route that reads
  the screen's bloc needs a scope (`moarch create scope <feature> <name>`). A
  second independent screen gets its own bloc (`moarch create bloc`).'''
        : '';
    final strings = o.withLocalization || o.withEasyLocalization
        ? '\n- **Strings** — every label and message is a key in every language '
              'file; ask\n  for the wording in each language the project ships.'
        : '';
    return '''
${_intro('Plan a feature')}
An interview that ends in a plan — no code is written here. Use it when the
user asks to plan, scope or be grilled on a feature. A change that is already
specified goes straight to `moarch-add-feature`.

## How to ask

The decisions form a tree: some can only be put once others are settled.
Work it in rounds.

- **A round is every question that can be answered now.** Number them, and
  give each your recommended answer with its reason in one line, so the user
  can reply `1 yes, 2 no — …`. A question that hangs off one still open waits
  for the next round.
- **Facts are yours to find; decisions are the user's.** What `lib/` already
  has, how a similar feature did it, what a sample payload in the repo holds:
  read it, do not ask. What the feature should do: ask, do not assume.
- **The architecture is not a question.** The layers, the state holder, the
  locator, the UI kit and the tokens are settled in `AGENTS.md`. Never offer
  an entity layer, a use case, another state library or a second HTTP client
  as an option.
- **Skip what the user already said**, and what does not apply.
- **Done when no question is left.** Then write the plan and wait for the
  user to confirm it before building anything.

## The decisions

In the order they unblock each other.

### What it is

- **The name** — snake_case, the folder under `lib/features/`
  (`order_history`).
- **New feature, or part of one** — read `lib/features/` first. A feature
  owns its data; a second screen or a new action on data an existing feature
  already owns is not a new feature.
- **What is out** — what this deliberately does not do yet.

### The data

$source
- **A sample payload** — ask for a real one. The model is generated from it
  (`moarch-add-model`), which beats guessing the fields.
- **The model** — which fields can be missing, which are nested objects or
  lists, which are dates or enums.
- **A local cache** — whether the data is kept on the device
  (`moarch create feature --all` adds the local datasource), and what is
  shown when it is stale.

### The screens

For each screen:

- **What it shows**, and which kit widgets carry it (`docs/UI_KIT.md`).
- **Its four states** — loading (the skeleton in
  the screen's `widgets/` folder), empty (what the text says,
  and whether there is a call to action), error (retry?), and data.
- **Refresh and paging** — pull to refresh, load more, or neither.$strings

### The actions

For each button or gesture that changes something:

- **What it calls**, and what changes in the state when it succeeds.
- **What the user sees** — the success message, the error message if the
  backend's is not good enough, and whether it needs a confirmation first.
- **Where it goes after** — stays, closes a sheet, navigates.${o.bloc ? '\n- **A second tap while the first runs** — ignored or restarted.' : ''}

Each one becomes a $holder ${o.bloc ? 'event and handler' : 'method'} through `runAction`.

### Navigation

$navigation$scope
- **Who may see it** — signed-in users only, a role, everyone.

### Platform and configuration

- **Device capabilities** — camera, photos, location, notifications,
  biometrics. Each needs a declaration in `AndroidManifest.xml` and a usage
  description in `Info.plist`, and a decision on what the screen shows when
  the user refuses.
- **New packages** — name them; check the project does not already have a
  service for it in `lib/core/services/`.
- **Configuration and secrets** — keys, URLs, flags: they go through `AppEnv`
  (`moarch-add-env-key`), and the user supplies the values.
- **Offline** — what the feature does without a connection.

## The plan

Reply with it; write it to a file only if the user asks. It holds:

1. **The decisions**, one line each, in the order above.
2. **What is still unknown** and who can answer it — never a guess dressed
   as a decision.
3. **The build order**, as the skills that do each step:
   `moarch-add-feature` (which runs `moarch create feature <name>`), then
   `moarch-add-model`, `moarch-add-endpoint`, `moarch-build-screen`,
   `moarch-add-action` for each action, and `moarch-write-tests`.

Stop there. Building starts when the user says the plan is right.
''';
  }

  // ── add-endpoint ───────────────────────────────────────────────────────────

  static String _addEndpoint(SkillOptions o) {
    final apiClient = o.withApiClient
        ? '''
**The API client.** An endpoint in the API spec is already a method on its
tag's client in `lib/core/api/` (`moarch-api`): never write the request by
hand. If the method is not there, the spec does not have it yet — regenerate
after the backend adds it. Add a datasource method that calls it inside
`safeApiCall`, with the client's own name and parameters:

```dart
Future<Order> getOrder({required int orderId}) {
  return safeApiCall(apiCall: () => _client.getOrder(orderId: orderId));
}
```

Its types are the API models, imported from `core/api/api.dart`.

For a call the spec does not describe (a third-party service, a route kept
out of it), use Dio as below.

'''
        : '';
    final dio = o.withDio
        ? '''
**Dio.** Declare the path in `ApiConstants`
(`core/constants/api_constants.dart`) above `// moarch:endpoints` —
`static const orders = '/orders';` — never as a string in the datasource.
Wrap the call in `safeApiCall` (`core/network/safe_api_call.dart`), which
turns every transport error into an `AppException`:

```dart
Future<List<OrderModel>> fetchAll() {
  return safeApiCall<List<OrderModel>>(
    apiCall: () async {
      final response = await _dio.get(ApiConstants.orders);
      return (response.data as List)
          .map((json) => OrderModel.fromJson(json as Map<String, dynamic>))
          .toList();
    },
  );
}
```

The path is relative: the base URL is `AppEnv.baseUrl`, set on the client in
`core/network/`. Auth headers and refresh are the client's interceptors' job,
not the datasource's.
'''
        : '';
    final firestore = o.withFirestore
        ? '''
**Firestore.** Wrap the call in `safeFirebaseCall` (streams:
`safeFirebaseStream`) from `core/network/safe_firebase_call.dart`, and build
models with `Model.fromDoc(doc)` so the id comes from the document, not the
payload. A screen that shows a collection watches it (`watchAll`) rather
than fetching it once.
'''
        : '';
    final neither = !o.withDio && !o.withFirestore
        ? '''
The datasource is where the bytes come from. Whatever it calls, it throws only
`AppException` (`core/errors/`): catch the client's own errors there and
rethrow them as one.
'''
        : '';
    return '''
${_intro('Add a backend call')}
Two files, always in this order, both under `lib/features/<feature>/data/`.

## 1. The datasource — `data/datasources/<feature>_remote_datasource.dart`

$apiClient$dio$firestore$neither
The datasource returns the feature's freezed model(s) from `data/models/`.
There is no separate DTO and no mapper — if the payload has a shape the model
does not, change the model (`moarch-add-model`).

## 2. The repository — `data/repositories/<feature>_repository.dart`

One concrete class: add the method to it, with a doc comment saying what it
does. There is no interface to declare it on and no `_impl`. It takes and
returns models and plain Dart types — never a ${o.withDio ? 'Dio `Response`' : 'client type'}${o.withFirestore ? ' or a Firestore snapshot' : ''}.

Delegate to the datasource. If the feature has a local datasource, this is
where cache-then-network is decided.${o.withLocalCache ? '''

A read the screen should have offline follows `fetchAll`: save the result
through the local datasource, and on `NetworkException` read it back from
there. A filtered or sorted read offline is a query on the local datasource,
once the feature has its own table (`moarch create table <name>`).${o.withSync ? '''

A write goes through the queue: the remote datasource returns a
`SyncRequest` (method, path, body) instead of calling Dio, and the repository
changes the cache (`_local.save` / `_local.remove`) then calls
`_sync.enqueue(collection, request, recordId: item.id)`. `SyncService` sends
it and refetches.''' : ''} Otherwise, do **not** catch here: the''' : ''' Do **not** catch here: the'''}
`AppException` the datasource throws goes up to `runAction`, which shows it.

## After

- A new datasource or repository class (not a method) is registered in
  `lib/config/di/data_module.dart`, above `// moarch:registrations`.
- The state holder calls the new method — `moarch-add-action`.
${o.withDio ? '- `moarch create tests <feature>` adds an integration test for each GET a\n  Dio datasource makes; it calls the real API at `BASE_URL`.' : '- `moarch create tests <feature>` covers the state holder that calls it.'}

${_done(o)}''';
  }

  // ── add-action ─────────────────────────────────────────────────────────────

  static String _addActionRiverpod(SkillOptions o) =>
      '''
${_intro('Add an action (Riverpod)')}
An action is one notifier method run through `runAction`, and the view
calling it. The one-shot `error` / `success` fields on the state do the rest.

## Steps

1. **The call** — if it needs one the repository does not have yet, add it
   first with `moarch-add-endpoint`.

2. **The method** — on the notifier in
   `presentation/<screen>/<feature>_<screen>_notifier.dart`:

   ```dart
   Future<void> deleteOrder({required int id}) => runAction(
     () => _repo.delete(id: id),
     onDone: (current, _) => current.copyWith(
       orders: current.orders.where((o) => o.id != id).toList(),
       success: 'Order deleted',
     ),
   );
   ```

   `runAction` (`ActionNotifierMixin`) sets `isLoadingAction` and catches
   `AppException` into `error`. `onDone` gets the state once the call is done,
   with whatever changed on it meanwhile, and what the call returned: build the
   next state from `current`, never from a state read before. Never write `try` / `catch` or `state = AsyncError(...)` here.

3. **The state** — a new field goes in the constructor and `copyWith` (with
   `?? this.x`). `error` and `success` are cleared by every
   `copyWith` on purpose: that is what makes a toast fire once.

4. **The view** — call it from a callback, never from `build`:

   ```dart
   AppButton(
     label: 'Delete',
     isLoading: state.isLoadingAction,
     onPressed: () =>
         ref.read(ordersListNotifierProvider.notifier).deleteOrder(id: order.id),
   )
   ```

   The toast comes from the `ref.listenAction(...)` already in the view. To
   navigate or close a sheet on success, pass `onSuccess:` to it — side
   effects go in the listener, not in `build` and not in the notifier.

5. **Tests** — `moarch create tests <feature>` picks up the new method; then
   `moarch-write-tests`.

${_done(o)}''';

  static String _addActionBloc(SkillOptions o) =>
      '''
${_intro('Add an action (Bloc)')}
An action is one event, one handler run through `runAction`, and the view
adding the event. The one-shot `errorMessage` / `successMessage` fields on the
state do the rest.

## Steps

1. **The call** — if it needs one the repository does not have yet, add it
   first with `moarch-add-endpoint`.

2. **The event** — in `presentation/<screen>/<feature>_<screen>_event.dart`, a
   `final class` in the sealed family, named for what happened:

   ```dart
   final class OrderDeleted extends OrdersListEvent {
     const OrderDeleted(this.id);

     final int id;

     @override
     List<Object?> get props => [id];
   }
   ```

3. **The handler** — in the bloc's constructor and body:

   ```dart
   on<OrderDeleted>(_onDeleted${o.blocConcurrency ? ', transformer: droppable()' : ''});

   Future<void> _onDeleted(OrderDeleted event, Emitter<OrdersListState> emit) =>
       runAction(
         emit,
         () => _repo.delete(id: event.id),
         onDone: (current, _) => current.copyWith(
           orders: current.orders.where((o) => o.id != event.id).toList(),
           successMessage: 'Order deleted',
         ),
       );
   ```

   `runAction` (`ActionBlocMixin`) moves the status and catches `AppException`
   into `errorMessage`. `onDone` gets the state once the call is done, with
   whatever changed on it meanwhile, and what the call returned: build the next
   state from `current`, never from a state read before. Never write `try` / `on AppException` in a handler.${o.blocConcurrency ? '\n   `transformer:` (bloc_concurrency) decides what a second tap does while the\n   first runs: `droppable()` ignores it, `restartable()` cancels the first\n   (`import \'package:bloc_concurrency/bloc_concurrency.dart\';`).' : ''}

4. **The state** — one `Equatable` class; a new field goes in the
   constructor, `copyWith`, `props` (or two states compare equal and the
   emit is dropped). Never split it into a sealed class per phase.

5. **The view** — add the event from a callback:

   ```dart
   onPressed: () => context.read<OrdersListBloc>().add(OrderDeleted(order.id)),
   ```

   The toast comes from the `BlocConsumer` listener already in the view. To
   navigate or close a sheet on success, extend that `listener` — never do it
   in `builder`.

6. **Another screen needs this bloc** — a pushed route, sheet or dialog
   cannot `context.read` it (they are siblings in the Navigator). Use
   `moarch create scope <feature> <name>` and pass the scope; never create a
   second instance. A bloc several screens share, with no screen of its own, is
   `moarch create bloc <feature> <name>`, in `presentation/shared/`.

7. **Tests** — `moarch create tests <feature>` picks up the new event; then
   `moarch-write-tests`.

${_done(o)}''';

  // ── add-model ──────────────────────────────────────────────────────────────

  static String _addModel(SkillOptions o) =>
      '''
${_intro('Add or change a model')}
A feature's data type is the freezed model in `data/models/`, used as-is by
the datasource, the repository, the state and the view. There is no domain
layer: never add `domain/`, an entity, a DTO, or `toEntity()` / `fromEntity()`.

## A new model

With a sample payload (preferred — the fields come out real):

```bash
moarch create model <feature> <name> --from-json sample.json${o.withFirestore ? '\n# Firestore: add --doc when the type is a document root (gets fromDoc and the id)' : ''}
```

Write the sample to a temporary file first and delete it afterwards. Without
a sample, `moarch create model <feature> <name>` writes the skeleton and you
add the fields.

## Changing fields

- Fields live in the `const factory` constructor. Optional fields are
  nullable or have `@Default(...)`.
- Check `build.yaml`: with `field_rename: snake`, `createdAt` reads
  `created_at` already — only a key that does not follow the rule needs
  `@JsonKey(name: ...)`.
- A nested object is its own freezed model with `fromJson`; a list of them is
  `List<ItemModel>`.${o.withFirestore ? '\n- A `DateTime` stored in Firestore is annotated `@TimestampConverter()`\n  (`core/network/timestamp_converter.dart`).' : ''}
- Something the screen needs derived from the fields is a getter on the
  model (the `const Model._();` constructor allows members), not a second
  class.
- Keep the `.empty()` factory in step with the fields.
  `moarch create empty-factories <feature>` adds missing ones.

## Then

```bash
$_buildRunner
```

Never edit `*.freezed.dart` or `*.g.dart`; they are gitignored and
regenerated. Fix every skeleton and test fixture the change broke.

${_done(o)}''';

  // ── build-screen ───────────────────────────────────────────────────────────

  static String _buildScreen(SkillOptions o) {
    final holderTarget = o.bloc ? 'page' : 'view';
    final route = o.withRouter
        ? '''

## The route

`moarch create feature` and `moarch create screen` add it: the path in
`lib/config/router/app_routes.dart`, and a `GoRoute` returning the
$holderTarget${o.bloc ? ' (which provides the bloc)' : ''} in the feature's
`presentation/<feature>_routes.dart`. `app_router.dart` only puts those lists
together. Never remove a `// moarch:routes` line.

- A screen that needs an id: make its constant a pattern (`'/orders/:id'`), add
  an `ordersDetailOf(id)` helper beside it that builds the location, and read
  `state.pathParameters['id']` in the builder (`docs/ROUTING.md`).
- Navigate with `context.go(AppRoutes.x)` / `context.push(...)` — never a
  raw string.
'''
        : '';
    final strings = o.withEasyLocalization
        ? '\n- Every user-facing string is a key in **every**\n  `assets/translations/*.json`, read with `\'key\'.tr()`.'
        : o.withLocalization
        ? '\n- Every user-facing string is a key in **every** `lib/l10n/app_*.arb`,\n  read with `AppLocalizations.of(context)`; `fvm flutter gen-l10n` after.'
        : '';
    final screenFiles = o.bloc
        ? 'state, event, bloc, page and view'
        : 'state, notifier and view';
    return '''
${_intro('Build a screen')}
A screen is one folder in its feature, `presentation/<screen>/`, with its
$screenFiles — or a view in `lib/shared/views/` when it belongs to no
feature. A new feature starts with `moarch-add-feature`. A new screen in an
existing feature is never written by hand:

```bash
moarch create screen <feature> <screen>     # orders create → presentation/create/
```

What several screens of the feature use goes in `presentation/shared/`.

## Building it

- **UI kit first.** Read `docs/UI_KIT.md`. Use `AppButton`, `AppInput`,
  `AppAppBar`, `AppToast`, `ErrorView`, `EmptyView`… over raw Material. A
  widget the kit lists but `lib/shared/widgets/` lacks is added with
  `moarch create widget <name>` (`--list` shows them) — never written from
  scratch.
- **Tokens, not numbers.** Spacing, padding, radii, icon sizes, opacities,
  durations and curves come from `AppDesign` (`space16`, `padding16`,
  `borderRadius12`, `disabledOpacity`, `duration300`…), shadows from
  `context.shadows`, and text sizes from `textTheme` roles — never a
  `fontSize`.
- **Shared options.** Every kit widget takes the same `AppVariant` (color
  role), `AppShape` (corners) and `AppSize`; a new widget does too.
- **One accent.** `primary` is for the screen's main action and for selected
  / focused states only. Supporting actions are `AppVariant.secondary`
  (tonal) or `.tertiary` (outlined); secondary text is
  `colorScheme.onSurfaceVariant`.
- **Theme, not colors.** Read `Theme.of(context).colorScheme`, and
  `context.statusColors` for success / warning / info. A literal `Color` is a bug${o.withDarkTheme ? ' in one of\n  the two themes' : ''}.
- **Split by section, not by widget.** Split the screen into its large
  parts — a header, a summary card, a list item, a form, a footer: a block
  with a name and a job of its own. Each is a public class in its own file in
  the screen's `widgets/` folder (`order_header.dart` → `OrderHeader`) —
  `presentation/shared/widgets/` once a second screen needs it, and
  `lib/shared/widgets/` for a screen in `lib/shared/views/` or once a second
  feature does. A single kit widget
  — one `AppInput`, one `AppButton`, a styled `Text` — stays inline in its
  section: wrapping it in a feature widget only moves a line to another
  file. Never a private `_Header` class in the view file, never a
  `Widget _buildHeader()` method. `const` wherever it compiles.
- **The space it gets, not the device.** Branch on a widget's own
  `LayoutBuilder` constraints, or `context.isTablet` for the whole screen —
  never on the platform or the orientation, and never lock the orientation.
  On a wide window a list or a form is centered in a
  `ConstrainedBox(constraints: BoxConstraints(maxWidth: …))` rather than
  stretched edge to edge. Long lists are `.builder`s.
- **The skeleton.** While loading, the view draws
  its `widgets/` skeleton: the same rows as `_body`, over
  fake models whose fields come from `BoneMock` (`BoneMock.name`,
  `BoneMock.words(3)`, `BoneMock.date`). A text's length sets its bone's width;
  an empty field shimmers as nothing.
- **Side effects** — toasts, navigation, dialogs — go in the ${o.bloc ? '`BlocConsumer`\n  `listener`' : '`ref.listenAction`\n  callbacks'}, never in `build`.$strings${o.withDio ? _pagingRule(o) : ''}
- **Sheets and dialogs** use the kit's helpers.${o.bloc ? ' One that needs the screen\'s\n  bloc gets it through a scope (`moarch create scope <feature> <name>`), not\n  `context.read` and not a second instance.' : ''}
$route
## Layout errors

Constraints go down, sizes go up, the parent sets the position. Read the
first layout error in the log — `RenderBox was not laid out` is a knock-on
of an earlier one, never the cause.

| Error | Cause | Fix |
|---|---|---|
| `Vertical viewport was given unbounded height` | A `ListView` / `GridView` inside a `Column` | Wrap it in `Expanded`, or make the whole screen one scroll view |
| `An InputDecorator…cannot have an unbounded width` | A text field inside a `Row` | Wrap the field in `Expanded` |
| `A RenderFlex overflowed by … pixels` | A `Row` / `Column` child bigger than the space | `Expanded` / `Flexible` on that child, `overflow:` on its text, or a scroll view for a form under the keyboard |
| `Incorrect use of ParentData widget` | `Expanded` outside a `Row` / `Column`, `Positioned` outside a `Stack` | Make it that parent's direct child |

Fix the constraint — never paper over it with a fixed `SizedBox` height.
${o.withDartMcp ? _seeItRun : ''}
${_done(o)}''';
  }

  /// The build-screen section for a project whose agents have the Dart MCP
  /// server (`.mcp.json`).
  static const _seeItRun = '''

## See it run

When the Dart MCP server is connected (`AGENTS.md`, "Running the app") and
the app is running, hot reload after each change to the screen and read the
runtime errors: an overflow or a constraint error shows up there before
anyone looks at the screen. The widget tree tells you which widget it is.
Hot restart instead when the change is to an initial state, `initState` or a
registration in `lib/config/di/`.
''';

  // ── preview-widget ─────────────────────────────────────────────────────────

  static String _previewWidget(SkillOptions o) {
    final previews = o.withDarkTheme
        ? '''
        Preview(theme: appPreviewTheme, brightness: Brightness.light),
        Preview(theme: appPreviewTheme, brightness: Brightness.dark),'''
        : '''
        Preview(theme: appPreviewTheme, brightness: Brightness.light),''';
    final strings = o.withEasyLocalization
        ? '\n- **`.tr()` shows its key.** easy_localization needs its async setup,\n  which a preview does not run. That is expected; check the copy in the app.'
        : o.withLocalization
        ? '\n- **Translated strings** need the delegates: add `localizations:` to\n  `AppPreview`\'s `Preview`s, a public top-level function returning\n  `PreviewLocalizationsData` with `AppLocalizations.localizationsDelegates`\n  and `AppLocalizations.supportedLocales`.'
        : '';
    return '''
${_intro('Preview a widget')}
Flutter's widget previewer renders every function annotated `@Preview` on
its own, outside the app, and redraws it on save — the way to see a widget
in ${o.withDarkTheme ? 'both themes' : 'the app theme'}, on a phone and a wide window, with long text and an
empty state, without navigating to it. The kit itself is shown by
`lib/shared/views/design_system_view.dart` (`moarch create widget
design-system`); previews are for the widgets this project writes.

## 1. The project's annotation, once

Without a theme a preview renders in Flutter's default one, which is not
this app. If `lib/shared/previews/app_preview.dart` does not exist, write it:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/widget_previews.dart';

import '../../config/theme/app_theme.dart';

/// The app's theme, for previews.
PreviewThemeData appPreviewTheme() => PreviewThemeData(
  materialLight: AppTheme.light,${o.withDarkTheme ? '\n  materialDark: AppTheme.dark,' : ''}
);

/// Previews a widget in the app's theme${o.withDarkTheme ? ', light and dark' : ''}.
final class AppPreview extends MultiPreview {
  /// Previews under [name], at [size] when the widget is unconstrained.
  const AppPreview({required this.name, this.group = 'App', this.size});

  /// What the preview is called in the previewer.
  final String name;

  /// The previewer's section for it, usually the feature.
  final String group;

  /// A fixed size, for a widget that would otherwise take all the space.
  final Size? size;

  @override
  List<Preview> get previews => const [
$previews
      ];

  @override
  List<Preview> transform() => [
        for (final preview in super.transform())
          (preview.toBuilder()
                ..name = '\$name — \${preview.brightness!.name}'
                ..group = group
                ..size = size)
              .toPreview(),
      ];
}
```

It is the project's file, not moarch's: edit it freely. `MultiPreview`,
`transform()` and `group` need Flutter 3.38 or later — if they do not
resolve, `fvm flutter --version` shows an older pin.

## 2. Write the preview

A preview is a public top-level function returning a `Widget`, annotated
`@AppPreview`. Give it the data a real screen would — the model's
`.empty()` plus `copyWith` — and add one for each case that changes the
layout: the longest text, an empty list, an error.

```dart
@AppPreview(name: 'OrderHeader', group: 'orders')
Widget orderHeaderPreview() => OrderHeader(
  order: OrderModel.empty().copyWith(
    title: 'A title long enough to wrap onto a second line',
  ),
);

@AppPreview(name: 'OrderHeader, wide', group: 'orders', size: Size(900, 120))
Widget orderHeaderWidePreview() => OrderHeader(order: OrderModel.empty());
```

Where it goes:

- **A widget the project owns** (a screen's `widgets/`,
  `lib/shared/views/`): below the class, in the same file.
- **A kit widget** (`lib/shared/widgets/`): in
  `lib/shared/previews/<widget>_preview.dart`. The kit files are moarch's,
  and an edit to one stops `moarch update` refreshing it.

## 3. What a preview cannot render

The previewer runs the widget on the web, alone:

- **No `dart:io`, no plugins.** The kit's date and time inputs, action sheet
  and file picker field branch on `Platform`, so they throw there. Preview
  the widget around them with a stand-in, or not at all.
- **No get_it, no ${o.bloc ? 'bloc' : 'provider'} above it.** A widget that takes its data
  in its constructor previews; a view that reads its ${o.bloc ? 'bloc' : 'notifier'} does not. That is
  one more reason a screen is split into widgets that take their data in —
  preview those, and check the view in the app or a widget test.
- **An unconstrained widget** (a list, anything that expands) gets a `size:`.$strings

## 4. Look at it

```bash
fvm flutter widget-preview start
```

It opens in Chrome; VS Code and Android Studio also show it in a "Flutter
Widget Preview" panel. You cannot see the previewer yourself: write the
previews, make sure they analyze, and tell the user which ones to open.
A preview asserts nothing — a widget whose behavior matters also gets a
widget test (`moarch-write-tests`).

${_done(o)}''';
  }

  /// The build-screen bullet for a list that loads in pages. Dio only, since
  /// `paginated.dart` and `paged_list.dart` are written with it.
  static String _pagingRule(SkillOptions o) {
    final mixin = o.bloc
        ? '`PagedBlocMixin`, with a "more requested" event whose handler is\n  `loadMore(emit)`'
        : '`PagedNotifierMixin`, whose `loadMore` the view calls';
    return '''

- **A list that pages** keeps a `PagedList<T>` (`core/utils/paged_list.dart`)
  in its state. The first page is the screen's normal load; the rest come
  from $mixin. The repository returns `Paginated<T>` and takes its `next` key
  back unopened — only the datasource knows if it is a page, an offset or a
  cursor. Draw it with `AppPagedList` / `AppPagedGrid` / `AppPagedSliver`
  (`moarch create widget paged-list`), never a hand-rolled scroll listener.''';
  }

  // ── add-env-key ────────────────────────────────────────────────────────────

  static String _addEnvKey(SkillOptions o) =>
      '''
${_intro('Add an env key')}
Configuration reaches code through one class: `AppEnv`
(`lib/config/env/app_env.dart`, envied). Never read `.env` any other way,
never hard-code the value, never log it.

## Steps

1. **`.env`** (gitignored — ask the user for the real value, do not invent
   one) and **`.env.example`** (committed — the key with an empty or dummy
   value). Both get the key, and so does every `.env.<flavor>` if the project
   has flavors (`moarch env <flavor>` then makes one active):

   ```
   PAYMENTS_KEY=
   ```

2. **`AppEnv`** — a field per key:

   ```dart
   @EnviedField(varName: 'PAYMENTS_KEY', obfuscate: true)
   static final String paymentsKey = _AppEnv.paymentsKey;
   ```

   `static final`, not `const`: an obfuscated value is decoded at runtime.

3. **Generate** — `$_buildRunner`.
   `app_env.g.dart` is gitignored; until it is generated the project does not
   analyze.${o.withWorkflows ? '''

4. **CI** — the workflows in `.github/workflows/` write `.env` from GitHub
   secrets before building. Add the key to every `cat <<EOF > .env` block, as
   `PAYMENTS_KEY=\${{ secrets.PAYMENTS_KEY }}`, and tell the user to create
   the secret.''' : ''}

${_done(o)}''';

  // ── native-code ────────────────────────────────────────────────────────────

  static String _nativeCode(SkillOptions o) =>
      '''
${_intro('Call native code')}
`docs/NATIVE.md` has a complete example of each tool. Read the one you need
before writing anything.

## Steps

1. **Look for a package first** on pub.dev: maintained, Android and iOS. If
   one does the job, use it and stop here.
2. **Pick the tool.** Pigeon by default: a little Kotlin and Swift of your own,
   called with types. JNIgen (Android) or FFIgen (iOS, on a Mac) to call an
   existing SDK from Dart, for a large API, heavy data or a call that cannot
   be async. Do not write a `MethodChannel` by hand.
3. **Generate the bindings** into `lib/core/services/`, named `*.pigeon.dart`,
   `*.jni.dart` or `*.objc.dart`. Never `*.g.dart`: it is gitignored and CI
   only runs build_runner. Commit them, and never edit them: change the
   declaration and generate again.
4. **Write the native side** for both platforms, or say which one lacks it.
   Register it in `MainActivity.kt` and `AppDelegate.swift`. A new Swift file
   has to be added to the Runner target in Xcode: tell the user, a file only
   in the folder is not compiled.
5. **Wrap it in a service** in `lib/core/services/`, the only file that imports
   the bindings. Check `Platform.isAndroid` / `Platform.isIOS` there, catch
   `PlatformException` there, and register it in
   `lib/config/di/core_module.dart`.
6. **Permissions** go in `AndroidManifest.xml` and `Info.plist`.
7. **Test** the code that uses the service with a mock of the service. The
   native side itself needs a device: run the app (a full restart, hot reload
   does not reload Kotlin or Swift) and say so if you could not.

${_done(o)}

and the app builds for each platform you changed: `fvm flutter build apk
--debug`, and `fvm flutter build ios --debug --no-codesign` on a Mac.
''';

  // ── write-tests ────────────────────────────────────────────────────────────

  static String _writeTests(SkillOptions o) {
    final widget = o.bloc
        ? '''
A view reads its bloc from context, so a widget test provides a mock:

```dart
class MockOrderBloc extends MockBloc<OrdersListEvent, OrdersListState>
    implements OrdersListBloc {}

await tester.pumpWidget(MaterialApp(
  home: BlocProvider<OrdersListBloc>.value(value: bloc, child: const OrderView()),
));
```'''
        : '''
A notifier reads its repository with `getIt<T>()`, so a widget test registers
a mock there and lets the real notifier run:

```dart
setUp(() => getIt.registerSingleton<OrderRepository>(repository));
tearDown(getIt.reset);

await tester.pumpWidget(
  const ProviderScope(child: MaterialApp(home: OrderView())),
);
```''';
    return '''
${_intro('Write tests')}
Generate first, then complete. The generator reads the project's own source,
so re-running it after adding methods is how the new ones get covered.

## Generate

```bash
moarch create tests [feature]      # --dry-run to preview
```

- `test/unit/` — one test file per ${o.bloc ? 'bloc and cubit' : 'notifier'}, with `mocktail`${o.bloc ? ' and\n  `bloc_test`' : ''}, mocking the repository class.
${o.withDio ? '- `test/integration/` — one test per GET in each Dio datasource. These\n  call the real API at `BASE_URL` from `.env`.' : ''}

A generated test you edited is kept on the next run (`--force` overwrites
it — only when the user agrees).

## Complete

- Read each generated file and fill in what it marks `TODO`: fixtures built
  from the model's `.empty()` + `copyWith`, and the expected states.
- Test through the public surface: ${o.bloc ? 'events in, states out (`blocTest`)' : 'notifier methods in, state out'}.
  Cover the success path and the `AppException` path of every action.
- Mock the repository (`class MockXRepository extends Mock implements
  XRepository`), never a datasource.

## Widget tests

$widget

${_done(o)}''';
  }

  // ── fix-bug ────────────────────────────────────────────────────────────────

  static String _fixBug(SkillOptions o) {
    final holder = o.bloc ? 'bloc' : 'notifier';
    final boundary = [
      if (o.withDio) '`safeApiCall`',
      if (o.withFirestore) '`safeFirebaseCall`',
    ].join(' / ');
    final stateRows = o.bloc
        ? '''
| An action does nothing, or the screen does not rebuild | The state: a field missing from `props` makes two states equal, and the emit is dropped |
| A toast fires twice or never; loading never ends | The handler: it must go through `runAction`, and the `listenWhen` on the message fields |
| `ProviderNotFoundException` for a bloc | A sheet, dialog or pushed route reading the opener's bloc: it needs a scope |'''
        : '''
| An action does nothing, or the screen does not rebuild | The notifier: the method must go through `runAction` and return a new state from `copyWith` |
| A toast fires twice or never; loading never ends | The state's `copyWith` (it clears `error` / `success`) and the view's `ref.listenAction` |
| The screen rebuilds too often or not at all | `ref.read` in `build`, or `ref.watch` in a callback |''';
    final holderLoop = o.bloc
        ? '''
   ```dart
   blocTest<OrdersListBloc, OrdersListState>(
     'a failed delete keeps the order',
     setUp: () => when(() => repository.delete(id: 7))
         .thenThrow(const ServerException(message: 'Order is locked')),
     build: () => OrdersListBloc(repository),
     seed: () => loaded, // a state holding the order, built in the test
     act: (bloc) => bloc.add(const OrderDeleted(7)),
     verify: (bloc) => expect(bloc.state.orders, loaded.orders),
   );
   ```'''
        : '''
   ```dart
   test('a failed delete keeps the order', () async {
     when(() => repository.fetchAll()).thenAnswer((_) async => [order]);
     when(() => repository.delete(id: 7))
         .thenThrow(const ServerException(message: 'Order is locked'));
     await container.read(ordersListNotifierProvider.future);

     await container.read(ordersListNotifierProvider.notifier).deleteOrder(id: 7);

     final state = container.read(ordersListNotifierProvider).requireValue;
     expect(state.orders, [order]);
   });
   ```''';
    return '''
${_intro('Fix a bug')}
Reproduce before you theorise. One command that fails *because of this bug*,
and will pass once it is fixed, finds the cause faster than reading code —
and without it a fix is a guess nobody can check.

## 1. Find the layer that owns it

Each layer has one job, so the symptom usually names it:

| Symptom | Look at |
|---|---|
| An error toast or error screen with a message | The datasource: the message is the `AppException` it threw${boundary.isEmpty ? '' : ' through $boundary'} |
| A raw exception on screen, or a crash on a failed request | A call that is not translated into `AppException` in the datasource |
| `type 'Null' is not a subtype…`, a field that is always null or empty | The model: its field names against the real payload, and `build.yaml`'s `field_rename` |
| Code that ignores a field you just added | Stale generated code: run `$_buildRunner` |
$stateRows
| A skeleton with blank lines where content should be | The feature's `<name>_skeleton.dart`: a field its rows read has no `BoneMock` value |
| An overflow or an unbounded-height error | The view's constraints — `moarch-build-screen`, "Layout errors" |
| get_it says a type `is not registered` | The module in `lib/config/di/` that should register it |
| It only happens on a device, after a restart or from a link | Platform setup, permissions or lifecycle — step 2, the last loop |

Read the failing layer's file and the one below it. Do not start changing
things yet.

## 2. Make it fail on command

Take the first loop that can reach the bug:

1. **A unit test on the $holder** (`test/unit/`) — mock the repository so
   it returns the payload, or throws the `AppException`
   (a concrete one: `ServerException`, `NetworkException`…), that sets the
   bug off, then assert on the state:

$holderLoop

   The generated tests in `test/unit/` already set up the mocks${o.bloc ? '' : ' and the\n   container'}; add the case beside them, with fixtures built from the
   model's `.empty()` + `copyWith`. Run only it:

   ```bash
   fvm flutter test test/unit/<file>_test.dart --plain-name 'a failed delete'
   ```

2. **A model test** — `OrderModel.fromJson(<the real payload>)` in a plain
   `test(...)`. Paste the payload that breaks it, with tokens and personal
   data replaced first.

3. **A widget test** — pump the view with the state that breaks it
   (`moarch-write-tests` shows how the ${o.bloc ? 'bloc' : 'repository'} is provided). For a layout
   bug, set the size that shows it:
   `await tester.binding.setSurfaceSize(const Size(320, 568));`
${o.withDio ? '''

4. **An integration test** (`test/integration/`) — when the suspicion is that
   the backend answers something the app does not expect. These call the
   real API at `BASE_URL`.
''' : ''}
${o.withDio ? '5' : '4'}. **On a device** — for what no test reaches: a permission, a platform
   channel, a notification, a deep link, the app coming back from the
   background. Add temporary `debugPrint` lines with one tag (`[bug]`) at
   each layer's edge.${o.withDartMcp ? '''
 With the Dart MCP server connected, launch the app on a
   device or simulator the user has running, reproduce it, and read the
   runtime errors and the log yourself. What needs a person — a system
   prompt, a notification, a link opened from another app — still goes to
   the user as exact steps.''' : '''
 You cannot run this yourself: give the user the exact steps,
   and ask for the log from `fvm flutter run`.'''}

Run it and watch it fail **with the symptom the user described** — a
different failure nearby is a different bug. If nothing you build makes it
fail, stop and say so: what you tried, and what you need (a payload, the
steps, a log). Do not ship a fix you could not see fail.

## 3. Fix the cause, where it lives

- One hypothesis at a time: say what you expect to see, change one thing,
  run the loop again.
- Fix it in the layer that owns it. A `try` / `catch` in the $holder, a
  null check in the view hiding a model that parsed wrong, or a second copy of
  the data in the widget is the bug moved, not fixed.
- A wrong `*.g.dart` or `*.freezed.dart` is fixed at its source, then
  regenerated.
- When the cause is in a file moarch generated (`lib/core/`, `lib/config/`,
  `lib/shared/widgets/`), look at
  `moarch update <name> --dry-run --diff` first: a newer template may already
  fix it (`moarch-update-scaffold`).

## 4. Keep the proof

The test that failed stays in the suite, now passing. Remove every
temporary log line. Tell the user the cause in one sentence, and whether the
same mistake can exist elsewhere.

${_done(o)}''';
  }

  // ── update-scaffold ────────────────────────────────────────────────────────

  static String _apiClient(SkillOptions o) =>
      '''
${_intro('Work with the API client')}
`lib/core/api/` is the API client: the backend's endpoints as Dart methods,
one client class per tag of the API spec, and its payloads as freezed API
models. `moarch api generate` writes it from the API spec in `api/` with
swagger_parser (configured in `swagger_parser.yaml`) and then runs
build_runner. It rewrites the whole folder on every run, so **never edit
anything under `lib/core/api/`**: change the spec and regenerate.

## The backend changed

1. Regenerate. `--from` takes a file, never an address: download the
   backend's spec first (a FastAPI backend serves it at `/openapi.json`), or
   use the file the user gave you:

   ```bash
   curl -o openapi.json <backend>/openapi.json
   moarch api generate --from openapi.json
   ```

   Without `--from` it regenerates from the spec already in `api/`. Do not
   guess the backend's address: ask for it.
2. Read the report. It lists, per feature, the endpoints in its tag that its
   datasource does not call yet. Add the ones a screen needs (below).
3. `fvm flutter analyze`. A renamed or removed endpoint, or a changed
   payload, shows up as errors in the datasources and the screens that use
   the model. Fix them there.
4. The spec and `lib/core/api/` are committed together, in the same commit.
   CI runs `dart run swagger_parser --check` and fails when they disagree.

## A feature needs an endpoint

1. **The datasource** — `data/datasources/<feature>_remote_datasource.dart`
   holds the tag's client as `_client`. Add a method with the endpoint's own
   name and parameters, calling it inside `safeApiCall`:

   ```dart
   Future<Order> getOrder({required int orderId}) {
     return safeApiCall(apiCall: () => _client.getOrder(orderId: orderId));
   }
   ```

2. **The repository** — a method that calls it, with a doc comment.
3. **The state holder** — `moarch-add-action`.

The types are the API models, imported from `core/api/api.dart`. A feature
on the API client has no `data/models/` and no mapping: the API model is its
model. Do not copy one into the feature.

## A new feature

`moarch create feature <name>` uses the spec's tag of the same name; pass
`--tag <tag>` when they differ. It writes one datasource method per endpoint
in the tag and wires `fetchAll()` to the tag's list endpoint.

## A call does not match the server

- The spec is the contract. If the server answers differently from its own
  spec, fix the backend's spec, then regenerate. Never patch the client.
- API models keep the spec's JSON keys. `build.yaml` builds `lib/core/api/`
  as a target of its own so the app's `field_rename: snake` does not reach
  them: keep that target.

${_done(o)}''';

  static String _updateScaffold() =>
      '''
${_intro('Update the scaffold')}
`.moarch.yaml` records a hash of every file moarch generated, so `moarch
update` can tell an untouched file (refreshed silently) from one someone
edited (never overwritten without `--force`). Never edit `.moarch.yaml`.

## Steps

1. **Where things stand:**

   ```bash
   moarch --version
   moarch update --list          # every refreshable file, and its state
   moarch doctor                 # known problems, and which have a fix
   ```

   Upgrading moarch itself (`dart pub global activate moarch`) changes the
   user's machine — ask first.

2. **Preview** — `moarch update <name|group|all> --dry-run --diff`. Groups
   are listed by `--list` (`core`, `config`, `widgets`, `docs`, `ai`…).

3. **Refresh the untouched files** — `moarch update <name|group|all> -y`.
   Without `-y` it prompts, which an agent cannot answer.

4. **Edited files** are reported, not overwritten. For each: read the
   `--diff`, then either port the template's change into the edited file by
   hand, or — only if the user agrees to lose the edit — `--force` it.

5. **Fixes** — `moarch doctor --fix` applies the ones that need no decision.
   Report the rest to the user.

6. **A file that "is not UTF-8 text"** — moarch never converts one. `update`
   refreshes the other files and exits 1, but writes nothing when a template
   needs an option from that file (`pubspec.yaml`, `app_theme.dart`…);
   `doctor` skips the checks that need it. Save the file as UTF-8 (`plutil -convert xml1 <file>` for a binary
   property list) and run the command again.

7. **After** — `fvm flutter pub get`, then
   `$_buildRunner`, then the checks below. A refreshed file can need
   imports or calls updated in code that uses it.

## Done when

```bash
fvm dart format .
fvm flutter analyze
fvm flutter test
```
''';

  // ── review ─────────────────────────────────────────────────────────────────

  static String _review(SkillOptions o) {
    final state = o.bloc
        ? '''
- [ ] Blocs import `package:bloc/bloc.dart`, never Flutter.
- [ ] Events are `final class`es in the sealed family, one per action.
- [ ] One `Equatable` state class with `AppStatus`; every field in the
      constructor, `copyWith` and `props`.
- [ ] Every handler goes through `runAction`; no hand-written
      `try` / `on AppException`.
- [ ] Only pages touch `getIt`; views read the bloc from context.
- [ ] Side effects in the `BlocConsumer` `listener` (with `listenWhen`), not
      in `builder`.
- [ ] Blocs are `registerFactory` in `presentation_module.dart`, never
      singletons; no second instance of a bloc a screen already has — a scope
      carries it.'''
        : '''
- [ ] State holders are `AsyncNotifier`s with `ActionNotifierMixin`; every
      action goes through `runAction`; no `try` / `catch` or
      `state = AsyncError(...)`.
- [ ] Every state field in the constructor and `copyWith`.
- [ ] `ref.watch` in `build`, `ref.read` in callbacks.
- [ ] Views draw through `AppAsyncView`; side effects in `ref.listenAction`,
      not in `build`.
- [ ] Notifiers are not registered in get_it.''';
    return '''
${_intro('Review a change')}
Read the diff (`git diff`, `git diff main...HEAD`, or the PR), then check it
against every item below. Report each violation as `path:line — rule — what
to do instead`, most serious first. Do not fix anything unless asked.

## Architecture

- [ ] No `domain/` layer: no entities, DTOs, `toEntity()` / `fromEntity()`,
      or a class mirroring a model. No use-case classes.
- [ ] No repository interfaces: `data/repositories/<x>_repository.dart` is
      one concrete class, with no `_impl`.
- [ ] `data/` imports no Flutter and nothing from `presentation/`.
- [ ] State holders depend on the repository, never a datasource.
- [ ] Transport errors become `AppException` in the datasource; nothing
      catches and swallows, nothing shows a raw exception.
- [ ] New classes are registered in the right `lib/config/di/` module; the
      `// moarch:registrations` anchors are untouched.
- [ ] Config comes from `AppEnv`; `.env` is not committed, and a new key is
      in `.env.example` too.
- [ ] Files that should come from moarch (`create feature/model/widget/bloc`)
      were not written by hand.
- [ ] New functions and methods take named `required` parameters
      (`delete({required int id})`, not `delete(int id)`), except where an
      override or typedef fixes the signature.

## State

$state

## UI

- [ ] Built from `lib/shared/widgets/` before raw Material.
- [ ] No magic numbers — `AppDesign` tokens; no literal `Color`s.
- [ ] Screens split by section into public classes, one per file, in
      the screen's `widgets/`; no private `_Header` classes in a view file,
      no `_buildX()` methods; `const` where it compiles.
- [ ] The skeleton draws the same rows as the view, with a `BoneMock` value
      for every field.${o.withLocalization || o.withEasyLocalization ? '\n- [ ] No hard-coded user-facing strings; every new key in every language.' : ''}

## Hygiene

- [ ] No edits to `*.g.dart`, `*.freezed.dart` or `.moarch.yaml`.
- [ ] Tests generated / updated for new state-holder methods and endpoints.
- [ ] `fvm dart format .`, `fvm flutter analyze` and `fvm flutter test`
      pass${o.bloc ? '; `bloc lint .` reports nothing new' : ''}.
''';
  }
}

/// One skill: its slug, and where its two files live.
class AgentSkill {
  const AgentSkill._(this.slug, this.description, {this.apiClientOnly = false});

  /// Short name, e.g. `add-feature`.
  final String slug;

  /// What the skill is for and when to use it — what an agent matches a task
  /// against to decide whether to load the body.
  final String description;

  /// Only a project with the API client gets it (`moarch api generate`
  /// writes it there): `init` and `doctor` leave it out everywhere else.
  final bool apiClientOnly;

  /// The skill's name, which is also its directory: `moarch-add-feature`.
  String get name => 'moarch-$slug';

  /// The first sentence of [description], for the `AGENTS.md` table.
  String get summary => description.split('. ').first;

  /// Where the skill's body lives, for every agent but Claude Code.
  String get agentsPath => '.agents/skills/$name/SKILL.md';

  /// Where Claude Code finds it: a pointer to [agentsPath].
  String get claudePath => '.claude/skills/$name/SKILL.md';
}

/// What a project has that changes what its skills say.
class SkillOptions {
  /// Creates the options.
  const SkillOptions({
    required this.stateManagement,
    this.withDio = false,
    this.withFirestore = false,
    this.withRouter = false,
    this.withLocalization = false,
    this.withEasyLocalization = false,
    this.withDarkTheme = false,
    this.withWorkflows = false,
    this.blocConcurrency = false,
    this.withLocalCache = false,
    this.withSync = false,
    this.withDartMcp = false,
    this.withApiClient = false,
  });

  /// Riverpod or bloc.
  final StateManagement stateManagement;

  /// The project talks to a REST API through Dio.
  final bool withDio;

  /// Features may keep their data in Firestore.
  final bool withFirestore;

  /// The GoRouter setup was generated.
  final bool withRouter;

  /// flutter_localizations (`.arb`) is installed.
  final bool withLocalization;

  /// easy_localization (JSON assets) is installed.
  final bool withEasyLocalization;

  /// The app has a dark theme.
  final bool withDarkTheme;

  /// The GitHub Actions workflows were generated.
  final bool withWorkflows;

  /// `bloc_concurrency` is installed, so a handler may use `droppable()`.
  final bool blocConcurrency;

  /// The offline-first cache (`lib/core/database/`) was generated.
  final bool withLocalCache;

  /// Offline sync (`lib/core/sync/`) was generated: writes are queued.
  final bool withSync;

  /// `.mcp.json` starts the Dart MCP server, so an agent can run the app,
  /// hot reload it and read its runtime errors.
  final bool withDartMcp;

  /// The API client is generated from the API spec into `lib/core/api/`.
  final bool withApiClient;

  /// Whether the project uses flutter_bloc.
  bool get bloc => stateManagement.isBloc;
}
