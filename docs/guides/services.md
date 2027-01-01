# Services and gates

The optional parts `init` offers, and how each behaves.

## Security and product features

Two checklists follow *What to generate*. Each service is one file under
`lib/core/`, registered in the core module, with what it needs declared in
`AndroidManifest.xml` and `Info.plist`, and a row in `docs/SERVICES.md`.

| Option | Writes | Notes |
| --- | --- | --- |
| Device integrity | `security/device_integrity_service.dart` | `isCompromised()` (root, jailbreak, emulator) and `attest()`: Play Integrity / App Attest, checked by your backend. Needs Dio. Its iOS half still needs CocoaPods. |
| Screenshot block | `security/screen_security_service.dart` | `protect()` / `release()`, app-wide or per screen (FLAG_SECURE on Android, a blurred app switcher). |
| Session lock | `security/session_lock_service.dart` | `lockRequired` after more than 5 min away; `unlock()` with biometrics when ticked. Adds the lifecycle service. |
| Certificate pinning | `network/certificate_pins.dart` | The Dio client accepts only the SHA-256 fingerprints you list. Empty pins nothing. Needs Dio. |
| Onboarding | `shared/widgets/onboarding_gate.dart` | First-launch pages over the app, seen once (saved in `PreferencesService`). |
| Report & block | `services/moderation_service.dart` | Required by both stores for user-generated content. Firestore with Firebase Auth, otherwise the REST API. |
| Share sheet | `services/share_service.dart` | Text, links and files. |
| Review prompt | `services/review_service.dart` | The store's own rating prompt. Call `recordSuccess()` when something went well: it asks after 5 of them and 7 days, at most every 120 days. |
| App info from the backend | `services/app_info_service.dart` | Reads overrides for `AppInfo` at launch; the built-in values stay the fallback. Needs Dio or Firestore. |
| Location | `services/location_service.dart` | `current()`, `watch()`, permission on demand. |
| Scanner | `services/scanner_service.dart` | `await scan(context)` returns the first barcode or QR code. |
| Health data | `services/health_service.dart` | Apple Health and Health Connect, steps to start. Adds the HealthKit entitlement and Health Connect's manifest entries, and raises Android `minSdk` to 26. |
| Purchases | `services/purchase_service.dart` | in_app_purchase. A purchase is delivered only after your backend verifies the receipt (a TODO without Dio), and stays unfinished until it answers. |
| Realtime | `services/realtime_service.dart` | One WebSocket at `BASE_URL` + `/ws`, reconnecting with backoff. |
| On-device voice | `services/voice_service.dart` | Whisper speech-to-text and a Matcha voice. Needs on-device AI. |
| On-device search | `services/knowledge_index.dart` | EmbeddingGemma and a SQLite vector store, to ground the model in your own text. Needs on-device AI. |
| Signature pad | `shared/widgets/inputs/app_signature_pad.dart` | A kit widget; the PNG goes in a proof of delivery. Also `moarch create widget signature-pad`. |

The endpoints these services call (`/integrity/*`, `/moderation/*`,
`/purchases/verify`, `/ws`) are in `ApiConstants`, and your backend
implements them. `moarch update <name>` refreshes each file (`--list` shows
the names).

## On-device AI

**On-device AI (Gemma 4 via LiteRT-LM)**, under *Backend / networking*,
writes `core/services/llm_service.dart`: an `LlmService` running Gemma 4 E2B
on the phone through [flutter_edge_ai](https://pub.dev/packages/flutter_edge_ai)
and its LiteRT-LM engine (formerly flutter_gemma). Prompts and replies never
leave the device. There is no screen: the service is registered in the core
module, and your features call it.

```dart
final llm = getIt<LlmService>();
if (!await llm.isInstalled()) {
  await llm.install(onProgress: (percent) => ...);   // ~2.6 GB, once
}
final chat = await llm.openChat();                  // one per conversation
await for (final piece in llm.reply(chat, 'Hello')) { ... }
```

The model is not bundled. `install` downloads a catalog build pinned to a
Hugging Face commit and checked against its size. It is Apache 2.0 and needs
no token. On Android the download runs as a foreground service, so it
outlives the 9 minutes Android gives a background one. `init` declares that
service and its permissions in `AndroidManifest.xml` and raises `minSdk` to
30, the floor LiteRT-LM runs on. Only arm64 devices run it. On iOS, add the
`com.apple.developer.kernel.increased-memory-limit` entitlement to the Runner
before loading a model this size. The Simulator runs it on the CPU only.

## Maintenance gate

A kill switch your backend owns. `MaintenanceGate` watches a flag and, while it
is on, replaces the entire app with a screen carrying whatever title and message
the backend sent — so the team taking the API down can empty the app without an
app release, and change the wording without one either.

```dart
MaterialApp.router(
  builder: (context, child) => MaintenanceGate(child: child!),
  routerConfig: router,
)
```

It goes in `MaterialApp.builder`, which wraps the Navigator — so it sits above
every route the router can reach, including anything pushed after the flag
flips. And it *replaces* the app rather than covering it: with no Navigator
mounted there is nothing left to tap, nothing for the back button to pop, and no
route that can push itself on top of the gate.

**It fails open.** While the first read is in flight, and if the flag cannot be
read at all — offline, endpoint down, Firestore rules denied — the app runs
normally. A fault in the check itself must not be able to lock out every user at
once. The trade-off runs the other way: a backend that is completely unreachable
shows your usual error states rather than the maintenance screen.

The source follows the backend you picked. Firestore gets a live `snapshots()`
listener on `config/maintenance`, so flipping the flag empties every open app
within a second. Dio gets the endpoint polled every five minutes and again on
resume. With neither, you get a stub provider to point at whatever you use.
Either way it is one provider, and the gate above it is identical:

```json
{ "active": true, "title": "Back at 14:00", "message": "Upgrading the database." }
```

> Whichever source you use, make it readable **without a token**. A signed-out
> user, or one whose session expired during the outage, still has to be told the
> app is down — and a permission denial fails open.

```bash
moarch create widget maintenance-gate   # or take it in the init checklist
```

## Update gate

The maintenance gate's sibling for a minimum version. `UpdateGate` compares the
installed version (`package_info_plus`) with the minimum your backend sends and,
while the app is older, replaces it with an "update required" screen whose
button opens the store. Mounted in `MaterialApp.builder` too, inside the
maintenance gate, so an outage is announced before an update is asked for:

```dart
builder: (context, child) => MaintenanceGate(child: UpdateGate(child: child!)),
```

`min_version` blocks. `latest_version`, optional, only suggests: a card over the
running app, which the user can dismiss once per version. Shared keys apply
everywhere and a platform object overrides them, since store
review can leave one platform a release behind:

```json
{
  "min_version": "2.4.0",
  "latest_version": "2.6.0",
  "android": { "store_url": "https://play.google.com/store/apps/details?id=com.example.app" },
  "ios": { "min_version": "2.3.0", "store_url": "https://apps.apple.com/app/id0000000000" }
}
```

It fails open the same way. Until both the installed version and the policy are
known, or if either cannot be read or parsed, the app runs. The source follows
the backend: a live `config/app_version` document on Firestore, or
`GET /config/app-version` on Dio at launch and on every resume (no timer, since a
minimum changes with a release, not by the minute).

```bash
moarch create widget update-gate   # or take it in the init checklist
```

## Offline screen and reconnect

Tick **Offline screen + reconnect hook** in `init` and `OfflineGate` covers the
app with a "You're offline" screen while the device has no connection, and
lifts it the moment the connection is back. It is mounted in
`MaterialApp.builder` with the other gates, innermost:

```dart
builder: (context, child) => MaintenanceGate(child: UpdateGate(child: OfflineGate(child: child!))),
```

It **covers** rather than replaces. The maintenance gate unmounts the app on
purpose; being offline is no reason to lose the screen the user was on or the
form they were half way through, so the app stays mounted underneath. It fails
open, like the other gates.

What should happen when the connection returns goes through
`ConnectivityService.onReconnect`, which fires only on the way back from
offline, never at start-up. `main.dart` gets the app-wide hook:

```dart
getIt<ConnectivityService>().onReconnect(() async {
  // TODO: sync what changed while offline.
});
```

A feature that owns its own sync subscribes the same way and cancels the
subscription in `close()` / `dispose()`. Screens can watch the connection too:
`hasInternetProvider` on Riverpod, `context.watch<ConnectivityCubit>()` on bloc
(the gate provides it above the navigator). If parts of your app work offline,
take the gate out of `main.dart` and show an `AppBanner` there instead.

## Feature flags

Tick **Feature flags** and `lib/core/services/feature_flags.dart` reads a map of
switches from where the gates read theirs: the `config/flags` document, live,
with Firestore; `GET /config/flags` (`ApiConstants.configFlags`) at first use,
every 15 minutes and on resume, with Dio. Each flag is a getter on
`FeatureFlags` with the value it has until the backend answers, so an
unreachable backend leaves the app as it shipped:

```dart
// TODO in the generated class: one getter per flag.
bool get newCheckout => flag('new_checkout', fallback: false);
```

Screens read them through `featureFlagsProvider` on Riverpod, or a
`FeatureFlagsCubit` on bloc. A read that fails keeps the flags already there.
Like the gates, the source is read signed in or not: add the endpoint to
`_kPublicEndpoints`, or allow unauthenticated reads of the document.

## Analytics

Tick **Firebase Analytics** (it needs `flutterfire configure`, like
Crashlytics) and the app logs through `AnalyticsService`
(`lib/core/services/analytics_service.dart`): `logEvent`, `setUser`,
`logScreen`. Its implementation is on Firebase Analytics, so another
provider is a second class registered in `core_module.dart`, and nothing that
logs changes. **Mixpanel**, a second option, is that class ready made: every
event goes to both (`--dart-define=MIXPANEL_TOKEN=…`). Nothing is collected until
the user agrees: `AnalyticsConsentGate` asks once over the app, and
`AnalyticsConsentSwitch` goes in your settings screen. With the router, `AnalyticsRouteObserver` logs a screen view for
every page under its route's name or path pattern (`/orders/:id`), so no id
ends up in a screen name.

## Deep links

Tick **Deep links** in `init` (it needs the router) and `https://<your
domain>/orders` opens the app on `AppRoutes.orders`, on Android (App Links) and
iOS (Universal Links). GoRouter does the routing — Flutter hands it the link's
path — so there is no package and no Dart to write. `init` adds the
`autoVerify` intent filter to `MainActivity` with `example.com` as the domain,
and `docs/DEEP_LINKS.md` covers what no file in the repository can do: the
`assetlinks.json` and `apple-app-site-association` your domain serves (filled in
with the project's application id and bundle id), the iOS Associated Domains
capability, and the commands that check it all. `moarch doctor` notes the
placeholder domain until you replace it.

With the auth feature, a link survives sign-in. The router's redirect carries
where the user was going as `?from=` through the splash route (a cold start
while the session is restored) and through login, and continues there
afterwards, so a signed-out user who opens a link lands on it after signing in.
Only in-app paths are followed. This is in every project with the auth feature,
deep links or not — a notification tap that opens a route needs it too.

A route a link can open gets only its URL, so everything its screen loads has to
be in the path or the query (`/orders/42`), never in `extra`. `AGENTS.md` says
so when the option is on.

## Releasing

Every project gets `docs/STORE_RELEASE.md`: App Store Connect and Google Play in
the order that works. Three more options in `moarch init`, all off by default:

- **Landing page, privacy policy and terms** writes `site/`, plain HTML, and a
  workflow that publishes it on GitHub Pages. The policy lists what the project's
  code collects. The pages are drafts, not legal advice: the workflow refuses to
  publish while a `[[placeholder]]` is left. Leave it off when a web team makes
  these pages.
- **Store screenshots** writes a [Maestro](https://docs.maestro.dev) flow and
  [Fastlane](https://docs.fastlane.tools) lanes that take the screenshots on your
  emulator or simulator and upload them (`docs/SCREENSHOTS.md`).
- **Code push** writes a [Shorebird](https://docs.shorebird.dev) workflow for
  Android and `docs/CODE_PUSH.md`. It needs a Shorebird account.
