import 'project_docs_templates.dart';

/// `docs/STORE_RELEASE.md` — from an app that builds to one on both stores.
abstract final class StoreReleaseTemplates {
  static const _inShort = '''
Publishing is less about code and more about forms, accounts and waiting. Start
early: some steps take weeks, and none of them can be rushed.

**An example: a first release, from today.**

1. **Today**: open the two developer accounts. A company needs a D-U-N-S number,
   which can take weeks.
2. **While you wait**: write the privacy policy page, and choose the app id. The
   id can never change after the first upload.
3. **Then**: upload a build and let a few people test it. A new personal Google
   account must run a test with 12 people for 14 days first.
4. **Last**: fill in the store page, and send it for review.

If the review refuses it, they say why. You fix that and send it again.

Follow the sections below in order, one store at a time.
''';

  /// The guide.
  static String doc(DocsOptions o) {
    final sdks = [
      if (o.withFirebase) 'Firebase',
      if (o.withMixpanel) 'Mixpanel',
      if (o.withSentry) 'Sentry',
    ];
    final deletion = o.withAuthFeature
        ? '''
- **Account deletion.** The app has it (the auth feature). Google also asks for
  a web address where someone without the app can request it: the privacy
  page's "deleting your data" section will do.
'''
        : '';
    final site = o.withLandingSite
        ? '''
`site/` has a landing page, a privacy policy and terms, as drafts:

1. Replace everything in `[[double brackets]]`. The policy already lists what
   this project's code collects; it is a starting point, not legal advice.
2. GitHub → **Settings → Pages → Source → GitHub Actions**.
3. **Actions → Publish site → Run workflow**. It refuses while a bracket is
   left. On a free plan, Pages needs a public repository; any static host takes
   the folder as it is.
'''
        : '''
Someone has to publish a privacy policy page, and terms if you have them. Ask
whoever owns the website, or tick the landing site option in `moarch init`.
''';
    final infoSource = o.services.contains('app-info-service')
        ? 'The backend can override any of it (`AppInfoService`), so an address '
              'can change\nwithout a release.'
        : 'Read it with `getIt<AppInfo>()`.';
    final info = o.withAppInfo
        ? '''

Then put the addresses in `lib/core/constants/app_info.dart`, the one place the
app reads them from. $infoSource
'''
        : '';
    return '''
${ProjectDocsTemplates.header('Publishing to the stores', 'From an app that builds to one on both stores.', _inShort)}
The order that works, for a first release. Building the files is
`docs/BUILD_AND_RELEASE.md`. Store rules change: where a line links to a page,
the page wins.

## Before either store

- An app id you will keep: `moarch package-name <id>`. Neither store lets you
  change it after the first upload.
- Accounts. [Apple](https://developer.apple.com/programs/) is \$99 a year,
  [Google](https://play.google.com/console) \$25 once. An organization needs a
  D-U-N-S number for both, which can take weeks.
- A public privacy policy, a support address, and the app icon.
- Release builds of both, tried on real phones.

### The public pages

$site$info
## App Store Connect

1. **Certificates, IDs & Profiles → Identifiers**: the App ID, with the
   capabilities the app uses${o.withFirebaseNotifications ? ' (Push Notifications)' : ''}${o.withAppleSignIn ? ' (Sign in with Apple)' : ''}.
2. **App Store Connect → Apps → +**: the app, with that bundle id.
3. Upload a build (**Actions → Build IOS IPA**, export method `app-store`, or
   Transporter). It shows under **TestFlight** once processed.
4. **TestFlight**: up to 100 internal testers get it at once. External testers
   need a short review of the first build.
5. Fill in the version: screenshots, description, keywords, support and privacy
   URLs, age rating.${o.withStoreScreenshots ? ' `docs/SCREENSHOTS.md` makes the screenshots.' : ''}
6. **App Privacy**: what the app collects, including what its SDKs do${sdks.isEmpty ? '' : '\n   (${sdks.join(', ')} each publish what to declare)'}.
7. **Digital Services Act**: to sell in the EU you must say whether you are a
   *trader*. A trader's address, phone and email are shown on the store page.
   Without an answer the app is not available in the EU.
8. **App Review Information**: ${o.withAuthFeature ? 'a demo account that works, ' : ''}notes on anything
   the reviewer cannot guess, then **Submit for Review**.

### Privacy manifest

Apple wants a reason for some system APIs. Plugins carry their own
`PrivacyInfo.xcprivacy`. If your **own** Swift code uses one of them
([the list](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)),
add the file in Xcode: **Runner → New File → App Privacy**. An email from Apple
that says `ITMS-91053` names the API that is missing.

## Google Play Console

1. **Create app**, then work through **Dashboard → Set up your app**: privacy
   policy, app access${o.withAuthFeature ? ' (a demo account)' : ''}, ads, content rating, target audience.
2. **Data safety**: the same answers as Apple's App Privacy.
3. Upload the **first** bundle by hand, to **Testing → Internal testing**. The
   upload API only works for an app that has one. Accept **Play App Signing**:
   Google keeps the signing key and yours becomes the upload key, which can be
   reset if you lose it.${o.withRegisteredFingerprint ? ' Add **its** SHA-256 (**Test and release → App\n   integrity**) wherever you registered yours.' : ''}
4. After that, **Actions → Build Android App Bundle** uploads to the internal
   track. Until the app has been published once, choose the `draft` status.
5. Move the release up: internal → closed → production. Release to a share of
   users first (20%), and watch crashes before the rest.

> **A personal account created after 13 November 2023** cannot go to production
> until at least 12 testers have been opted in to a **closed** test for 14 days
> in a row. Start it early and invite more than 12: one who leaves does not
> count. ([Google's page](https://support.google.com/googleplay/android-developer/answer/14151465))

$deletion- **Target API level.** Google raises the minimum every August:
  [the current one](https://developer.android.com/google/play/requirements/target-sdk).
  Flutter's default follows it, so staying on a recent Flutter is enough.

## What gets apps rejected

- It crashes, or a screen is unfinished: placeholder text, a dead button.
- The reviewer cannot sign in.
- A permission whose text does not say what it is for (`Info.plist`).
- Digital goods sold outside the store's own purchases.
- Sign-in with Google or Facebook and no equally private option: on iOS, offer
  Sign in with Apple beside them.
- Screens where users see each other's content, without report and block.
- App Privacy or Data safety answers that do not match what the app sends.

A rejection is a message, not a verdict: answer in the same thread, and say what
you changed.

## After it is out

${[if (o.withCrashlytics || o.withSentry) '- Watch ${o.withSentry ? 'Sentry' : 'Crashlytics'} for the first days, per version.', if (o.withUpdateGate) '- Raise `latest_version` in the backend **after** the version is live in both\n  stores: older apps then suggest it. Raise `min_version` only when an old\n  version must stop working.', if (o.services.contains('review-service')) '- `ReviewService.recordSuccess()` asks for a rating at a good moment. Call it\n  where something went well.', '- Answer reviews. Both stores show the answer.', '- Tag the commit (`v1.4.2`), and keep that build\'s symbols: without them its\n  crashes cannot be read.', if (o.withCodePush) '- A Dart-only fix can skip the review: `docs/CODE_PUSH.md`.'].join('\n')}
''';
  }
}
