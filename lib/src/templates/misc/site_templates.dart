/// What the privacy policy draft has to mention, read off the project.
class SiteOptions {
  /// Creates the options.
  const SiteOptions({
    required this.projectName,
    this.withAccounts = false,
    this.withAnalytics = false,
    this.withMixpanel = false,
    this.withCrashlytics = false,
    this.withSentry = false,
    this.withPush = false,
    this.withLocation = false,
    this.withHealth = false,
  });

  /// The pubspec name, which the pages show as words until it is replaced.
  final String projectName;

  /// Users sign in.
  final bool withAccounts;

  /// Firebase Analytics.
  final bool withAnalytics;

  /// Mixpanel.
  final bool withMixpanel;

  /// Crashlytics.
  final bool withCrashlytics;

  /// Sentry.
  final bool withSentry;

  /// Push notifications.
  final bool withPush;

  /// The device's position.
  final bool withLocation;

  /// Apple Health or Health Connect.
  final bool withHealth;

  /// `shop_app` as `Shop app`.
  String get appName {
    final words = projectName.split('_').where((word) => word.isNotEmpty);
    final name = words.join(' ');
    return name.isEmpty
        ? 'App'
        : '${name[0].toUpperCase()}${name.substring(1)}';
  }
}

/// The app's public pages, as plain HTML: a landing page, a privacy policy
/// and terms. What the developer has to write is in `[[double brackets]]`,
/// and the workflow that publishes them refuses to while any is left.
abstract final class SiteTemplates {
  /// `site/style.css`.
  static String css() => '''
:root {
  color-scheme: light dark;
  /* Your brand color. It is only used for links and the store buttons. */
  --accent: light-dark(oklch(0.45 0.09 200), oklch(0.8 0.08 200));
  --on-accent: light-dark(oklch(0.99 0 0), oklch(0.2 0.02 200));
  --background: light-dark(oklch(0.99 0.002 200), oklch(0.19 0.01 200));
  --text: light-dark(oklch(0.24 0.015 200), oklch(0.93 0.005 200));
  --muted: light-dark(oklch(0.48 0.015 200), oklch(0.72 0.01 200));
  --line: light-dark(oklch(0.88 0.006 200), oklch(0.33 0.012 200));
  --display: "Iowan Old Style", "Palatino Linotype", Palatino, "Noto Serif", serif;
  --body: "Seravek", "Gill Sans Nova", Ubuntu, Calibri, "Noto Sans", sans-serif;
}

* {
  box-sizing: border-box;
}

::selection {
  background: var(--accent);
  color: var(--on-accent);
}

body {
  margin: 0;
  min-height: 100dvh;
  display: grid;
  grid-template-rows: auto 1fr auto;
  background: var(--background);
  color: var(--text);
  font: 1.0625rem/1.6 var(--body);
}

header,
main,
footer {
  width: min(100% - 2.5rem, 68rem);
  margin-inline: auto;
}

header,
footer {
  display: flex;
  flex-wrap: wrap;
  gap: 0.25rem 1.5rem;
  padding-block: 1.25rem;
}

header a:first-child {
  margin-inline-end: auto;
  color: inherit;
  font-weight: 600;
  text-decoration: none;
}

a {
  color: var(--accent);
  text-underline-offset: 0.2em;
}

header a,
footer a {
  padding-block: 0.5rem;
}

:focus-visible {
  outline: 3px solid var(--accent);
  outline-offset: 3px;
}

h1,
h2 {
  font-family: var(--display);
  font-weight: 600;
  line-height: 1.12;
  text-wrap: balance;
}

h1 {
  margin: 0 0 1.25rem;
  font-size: clamp(2.25rem, 1.4rem + 3.6vw, 4rem);
  letter-spacing: -0.015em;
}

h2 {
  margin: 2.5rem 0 0.5rem;
  font-size: 1.375rem;
}

.landing {
  display: grid;
  gap: 3rem;
  align-items: center;
  padding-block: clamp(2rem, 7vw, 6rem);
}

.landing p {
  max-width: 34rem;
  margin: 0 0 2rem;
  color: var(--muted);
  font-size: 1.25rem;
}

.stores {
  display: flex;
  flex-wrap: wrap;
  gap: 0.75rem;
}

.stores a {
  padding: 0.75rem 1.25rem;
  border-radius: 0.375rem;
  background: var(--accent);
  color: var(--on-accent);
  font-weight: 600;
  text-decoration: none;
}

.stores a:hover {
  background: color-mix(in oklab, var(--accent), var(--text) 18%);
}

.screenshot {
  width: min(100%, 19rem);
  height: auto;
  border: 1px solid var(--line);
  border-radius: 1.75rem;
}

@media (min-width: 52rem) {
  .landing:has(.screenshot) {
    grid-template-columns: 1fr auto;
  }
}

.document {
  max-width: 42rem;
  margin-inline: max((100% - 68rem) / 2, 1.25rem) auto;
  padding-block: 2rem 4rem;
}

.document h1 {
  font-size: clamp(2rem, 1.5rem + 2vw, 2.75rem);
}

.document .date {
  color: var(--muted);
}

footer {
  border-top: 1px solid var(--line);
  color: var(--muted);
}
''';

  /// `site/index.html`.
  static String landing(SiteOptions options) => _page(
    title: options.appName,
    description: '[[one sentence: what the app does, and for whom]]',
    appName: options.appName,
    main: '''
    <main class="landing">
      <div>
        <h1>[[what the app lets someone do, in under ten words]]</h1>
        <p>[[one or two sentences: who it is for, and how it helps them]]</p>
        <div class="stores">
          <a href="https://apps.apple.com/app/id[[App Store id]]">Get it on the App Store</a>
          <a href="https://play.google.com/store/apps/details?id=[[application id]]">Get it on Google Play</a>
        </div>
      </div>
      <!-- Add site/screenshot.png, then uncomment:
      <img class="screenshot" src="screenshot.png" width="1206" height="2622" alt="[[what the screen shows]]">
      -->
    </main>''',
  );

  /// `site/privacy.html`: a draft that lists what this project's code
  /// collects, for the developer to complete.
  static String privacy(SiteOptions o) {
    final collected = [
      if (o.withAccounts)
        '<strong>Your account:</strong> the email address and name you sign up with, so you can sign in.',
      if (o.withAnalytics)
        '<strong>How you use the app:</strong> the screens and features you use, a random identifier for the installation, and the model of your device. Only if you agree, and you can change your mind in the app\u2019s settings.',
      if (o.withCrashlytics || o.withSentry)
        '<strong>Crash reports:</strong> what went wrong, the app version and the model of your device, so we can fix it.',
      if (o.withPush)
        '<strong>A notification token:</strong> an identifier for your device, so we can send it notifications. Turn them off in the system settings.',
      if (o.withLocation)
        '<strong>Your location:</strong> while you use the app and only after you allow it, to [[what it is for]].',
      if (o.withHealth)
        '<strong>Health data:</strong> [[which data]], only after you allow it. We never use it for advertising or sell it.',
      '[[anything else you collect, and why]]',
    ];
    final processors = [
      if (o.withAnalytics || o.withCrashlytics || o.withPush)
        'Google (Firebase)',
      if (o.withMixpanel) 'Mixpanel',
      if (o.withSentry) 'Sentry',
      '[[your hosting provider]]',
    ];
    return _page(
      title: 'Privacy policy \u2013 ${o.appName}',
      description:
          'What ${o.appName} collects, why, and what you can do about it.',
      appName: o.appName,
      main:
          '''
    <main class="document">
      <!-- A draft, not legal advice: check every line against what the app really does, and have a lawyer read it. -->
      <h1>Privacy policy</h1>
      <p class="date">Last updated: [[date]]</p>
      <p>${o.appName} is made by [[company name and address]]. This page says what we collect, why, and what you can do about it.</p>

      <h2>What we collect</h2>
      <ul>
${collected.map((line) => '        <li>$line</li>').join('\n')}
      </ul>

      <h2>Why we may</h2>
      <p>We need it to provide the app you asked for, or you agreed to it. You can withdraw your agreement at any time.</p>

      <h2>Who else sees it</h2>
      <p>We do not sell your data. These companies process it for us: ${processors.join(', ')}. Some of them are outside your country; [[how those transfers are protected]].</p>

      <h2>How long we keep it</h2>
      <p>[[how long, for each kind of data]].</p>

      <h2 id="delete">Your rights, and deleting your data</h2>
      <p>${o.withAccounts ? 'You can delete your account and everything in it from the app: [[where]]. If you no longer have the app, write' : 'Write'} to <a href="mailto:[[support email]]">[[support email]]</a> to see, correct, export or delete your data. We answer within 30 days. You can also complain to your data protection authority.</p>

      <h2>Children</h2>
      <p>${o.appName} is not for children under [[age]].</p>

      <h2>Changes</h2>
      <p>If this policy changes, we update this page and its date, and tell you in the app when the change matters.</p>
    </main>''',
    );
  }

  /// `site/terms.html`, a draft too.
  static String terms(SiteOptions o) => _page(
    title: 'Terms of service \u2013 ${o.appName}',
    description: 'The terms for using ${o.appName}.',
    appName: o.appName,
    main:
        '''
    <main class="document">
      <!-- A draft, not legal advice: have a lawyer in your country read it. -->
      <h1>Terms of service</h1>
      <p class="date">Last updated: [[date]]</p>
      <p>These terms are between you and [[company name and address]]. By using ${o.appName} you accept them.</p>

      <h2>Using the app</h2>
      <p>You may use ${o.appName} for yourself, within the law. You may not try to break it, get into other people\u2019s data, or use it to harm anyone.</p>
${o.withAccounts ? '''

      <h2>Your account</h2>
      <p>Keep your password to yourself. You can delete your account at any time. We may close an account that breaks these terms.</p>
''' : ''}
      <h2>What you put in it</h2>
      <p>What you create stays yours. You let us store and show it only as far as the app needs to work.</p>

      <h2>Payments</h2>
      <p>[[prices, renewals and refunds, or remove this section]]</p>

      <h2>What we do not promise</h2>
      <p>We work to keep the app available and correct, but it may be interrupted or have errors. [[limits of liability, as your country allows]]</p>

      <h2>Law</h2>
      <p>These terms follow the law of [[country]].</p>

      <h2>Contact</h2>
      <p><a href="mailto:[[support email]]">[[support email]]</a></p>
    </main>''',
  );

  static String _page({
    required String title,
    required String description,
    required String appName,
    required String main,
  }) =>
      '''
<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>$title</title>
    <meta name="description" content="$description">
    <link rel="stylesheet" href="style.css">
  </head>
  <body>
    <header>
      <a href="./">$appName</a>
      <a href="mailto:[[support email]]">Contact</a>
    </header>
$main
    <footer>
      <a href="privacy.html">Privacy policy</a>
      <a href="terms.html">Terms of service</a>
    </footer>
  </body>
</html>
''';

  /// `.github/workflows/site.yml`: publishes `site/` on GitHub Pages.
  static String workflow() => r'''
# Publishes site/ on GitHub Pages. First: Settings → Pages → Source → GitHub Actions.

name: Publish site

on:
    workflow_dispatch: {}

permissions:
    contents: read

concurrency:
    group: site
    cancel-in-progress: false

jobs:
    publish:
        runs-on: ubuntu-latest
        timeout-minutes: 10
        permissions:
            contents: read
            pages: write
            id-token: write
        environment:
            name: github-pages
            url: ${{ steps.deployment.outputs.page_url }}

        steps:
            - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
              with:
                  persist-credentials: false

            - name: Check nothing is left to fill in
              run: |
                  if grep -rn '\[\[' site/; then
                    echo "::error::Fill in the [[bracketed]] text above before publishing."
                    exit 1
                  fi

            - uses: actions/configure-pages@45bfe0192ca1faeb007ade9deae92b16b8254a0d # v6.0.0

            - uses: actions/upload-pages-artifact@184611a949513b20f61dfa428290541c8711cfdf # v5.0.1
              with:
                  path: site

            - name: Publish
              id: deployment
              uses: actions/deploy-pages@368f82528645a54fb793d4d04e342629a3f51346 # v5.0.1
''';
}
