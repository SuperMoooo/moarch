import 'project_docs_templates.dart';

/// `docs/CODE_PUSH.md` — Dart fixes sent to installed apps through Shorebird.
/// Its workflow is `WorkflowTemplates.shorebird`.
abstract final class CodePushTemplates {
  static const _inShort = '''
Normally a fix has to go through the stores: you upload, wait for the review, and
wait for people to update. Code push skips that for small fixes.

**An example: a typo in the price screen.**

1. You fix the line of Dart.
2. You send a **patch** to the version people already have.
3. Their phones download it quietly while they use the app.
4. The next time they open the app, the typo is gone.

It only works for Dart code: a bug, a text, a layout. A new icon, a new
permission or a new plugin still goes through the store.

And it only works for a version that was *built* with Shorebird, so set it up
before the release you may want to fix.
''';

  /// The guide.
  static String doc(DocsOptions o) {
    final flag = o.flavors.isEmpty ? '' : ' --flavor ${o.flavors.last}';
    final defines = [
      if (o.withSentry) r'--dart-define=SENTRY_DSN=$SENTRY_DSN',
      if (o.withMixpanel) r'--dart-define=MIXPANEL_TOKEN=$MIXPANEL_TOKEN',
    ];
    final arguments = '$flag${defines.map((define) => ' $define').join()}';
    return '''
${ProjectDocsTemplates.header('Code push (Shorebird)', 'Dart fixes, without a store review.', _inShort)}
[Shorebird](https://docs.shorebird.dev) sends a Dart fix to phones that
already have the app, without a store review. It is a paid service with a free
tier, and only a build **made by Shorebird** can be patched.

## What a patch can and cannot change

| Change | How it ships |
|---|---|
| Dart code: a bug fix, a layout, a text | a patch |
| A new or upgraded plugin, Kotlin or Swift | a store release |
| Assets, icons, permissions, the Flutter version | a store release |

Both stores allow it for fixes. Neither allows it to change what the app is for,
or to get around a review.

## Set up once

1. Install the CLI: <https://docs.shorebird.dev/getting-started>.
2. In the project: `shorebird login`, then `shorebird init`. It writes
   `shorebird.yaml` and adds it to the assets; commit both.${o.flavors.isEmpty ? '' : ' With flavors it\n   makes one Shorebird app per flavor.'}
3. In the Shorebird console, create a service account with the **Developer**
   role and an API key under it. Store the key as the `SHOREBIRD_TOKEN` GitHub
   secret.

## Android: from GitHub

**Actions → Shorebird (Android) → Run workflow.**

- **release** builds a signed bundle with Shorebird and keeps it as an
  artifact. Upload that file to Google Play; a bundle from `build_aab.yml`
  cannot be patched later.
- **patch** sends the Dart changes on the chosen branch to the release you
  name (`1.4.2+37`, or `latest`). Start from the release's tag, so the patch
  holds the fix and nothing else.

It signs with the same secrets as `build_aab.yml`
(`docs/STEPS_FOR_WORKFLOW.md`).

## iOS: from a Mac

```bash
shorebird release ios$arguments
shorebird patch ios$arguments --release-version 1.4.2+37
```

Upload the IPA from `build/ios/ipa/` with Transporter. Patch with the Xcode
version the release was made with.

## Rules that save a bad day

- A patch needs the same `--flavor` and `--dart-define` values as its release.
- Try it on the **staging** track first (`--track=staging`, then
  `shorebird preview`).
- A phone downloads the patch while the app runs and applies it on the **next
  launch**. For a fix that cannot wait, raise the minimum version in the
  backend instead.
- A bad patch is rolled back from the Shorebird console.
''';
  }
}
