import 'project_docs_templates.dart';

/// Store screenshots: a Maestro flow that takes them, and Fastlane lanes that
/// run it and upload the result to both stores.
abstract final class ScreenshotTemplates {
  /// `.maestro/screenshots.yaml`.
  static String maestroFlow({required bool withAuth}) =>
      '''
# Takes the store screenshots: fastlane passes APP_ID. See docs/SCREENSHOTS.md.
appId: \${APP_ID}
---
- launchApp:
    clearState: true
- waitForAnimationToEnd
${withAuth ? '''
# TODO: sign in to a demo account, then take one per screen worth showing.
# - tapOn: "Email"
# - inputText: \${DEMO_EMAIL}
# - tapOn: "Password"
# - inputText: \${DEMO_PASSWORD}
# - tapOn: "Login"
''' : '''
# TODO: walk through the app and take one per screen worth showing.
'''}- takeScreenshot: 01_home
# - tapOn: "Orders"
# - waitForAnimationToEnd
# - takeScreenshot: 02_orders
''';

  /// `Gemfile`, which pins Fastlane for everyone who runs the lanes.
  static String gemfile() => '''
source "https://rubygems.org"

gem "fastlane", "~> 2.230"
''';

  /// `fastlane/Fastfile`. The ids are the ones the stores have: production's,
  /// when there are flavors.
  static String fastfile({
    required String androidApplicationId,
    required String iosBundleId,
  }) =>
      '''
# Store screenshots only: builds are uploaded by the GitHub workflows. See docs/SCREENSHOTS.md.

require "fileutils"
require "tmpdir"

ANDROID_APP_ID = "$androidApplicationId"
IOS_APP_ID = "$iosBundleId"
LOCALE = ENV.fetch("SCREENSHOT_LOCALE", "en-US")
PROJECT_ROOT = File.expand_path("..", __dir__)
IOS_SCREENSHOTS = File.join(PROJECT_ROOT, "fastlane", "screenshots", LOCALE)
ANDROID_IMAGES = File.join(PROJECT_ROOT, "fastlane", "metadata", "android", LOCALE, "images")

# Runs the Maestro flow on the running device and returns what it took, in order.
def take_screenshots(app_id)
  results = Dir.mktmpdir
  sh("maestro", "test", "--test-output-dir=#{results}", "-e", "APP_ID=#{app_id}",
     File.join(PROJECT_ROOT, ".maestro", "screenshots.yaml"))
  shots = Dir.glob(File.join(results, "**", "takeScreenshot", "**", "*.png")).sort_by { |path| File.basename(path) }
  UI.user_error!("The flow took no screenshots.") if shots.empty?
  shots
end

platform :ios do
  desc "Take screenshots on the running simulator (device:iphone or device:ipad)"
  lane :capture do |options|
    device = options[:device] || "iphone"
    app_id = options[:app_id] || IOS_APP_ID
    FileUtils.mkdir_p(IOS_SCREENSHOTS)
    take_screenshots(app_id).each do |shot|
      # JPEG has no alpha channel, which App Store Connect refuses.
      target = File.join(IOS_SCREENSHOTS, "#{device}_#{File.basename(shot, ".png")}.jpg")
      sh("sips", "-s", "format", "jpeg", "-s", "formatOptions", "best", shot, "--out", target)
    end
  end

  desc "Replace the App Store screenshots with the ones in fastlane/screenshots"
  lane :upload do
    api_key = app_store_connect_api_key(
      key_id: ENV.fetch("APP_STORE_CONNECT_KEY_ID"),
      issuer_id: ENV.fetch("APP_STORE_CONNECT_ISSUER_ID"),
      key_filepath: ENV.fetch("APP_STORE_CONNECT_KEY_PATH")
    )
    upload_to_app_store(
      api_key: api_key,
      app_identifier: IOS_APP_ID,
      screenshots_path: File.dirname(IOS_SCREENSHOTS),
      overwrite_screenshots: true,
      skip_binary_upload: true,
      skip_metadata: true,
      skip_app_version_update: true,
      run_precheck_before_submit: false,
      submit_for_review: false
    )
  end
end

platform :android do
  desc "Take screenshots on the running emulator (device:phone, device:tablet7 or device:tablet10)"
  lane :capture do |options|
    folders = { "phone" => "phoneScreenshots", "tablet7" => "sevenInchScreenshots", "tablet10" => "tenInchScreenshots" }
    folder = File.join(ANDROID_IMAGES, folders.fetch(options[:device] || "phone"))
    app_id = options[:app_id] || ANDROID_APP_ID
    FileUtils.mkdir_p(folder)
    take_screenshots(app_id).each do |shot|
      FileUtils.cp(shot, File.join(folder, File.basename(shot)))
    end
  end

  desc "Replace the Google Play screenshots with the ones in fastlane/metadata/android"
  lane :upload do
    upload_to_play_store(
      package_name: ANDROID_APP_ID,
      json_key: ENV.fetch("PLAY_SERVICE_ACCOUNT_PATH"),
      metadata_path: File.join(PROJECT_ROOT, "fastlane", "metadata", "android"),
      skip_upload_apk: true,
      skip_upload_aab: true,
      skip_upload_metadata: true,
      skip_upload_changelogs: true,
      skip_upload_images: true
    )
  end
end
''';

  static const _inShort = '''
Both stores ask for pictures of your app, in several sizes and languages. Taking
them by hand again for every release is slow. Here, a script does it.

**An example: new pictures for version 2.**

1. You write down the tour once: open the app, go to *Orders*, take a picture, go
   to *Profile*, take a picture.
2. You start a phone on your computer and run one command.
3. The script taps through the app and saves the pictures in a folder.
4. You look at them. Then a second command uploads them to the store.

Use made-up names and orders in the pictures, never a real customer's.
''';

  /// `docs/SCREENSHOTS.md`.
  static String doc(DocsOptions o) =>
      '''
${ProjectDocsTemplates.header('Store screenshots', 'Taking the pictures both stores ask for, and uploading them.', _inShort)}
A [Maestro](https://docs.maestro.dev) flow walks through the app and takes the
screenshots, and [Fastlane](https://docs.fastlane.tools) sends them to both
stores. It runs on your machine: an emulator on a CI runner is slow, and
someone has to look at the pictures anyway. iOS needs a Mac.

## Set up once

1. Install Maestro: <https://docs.maestro.dev/get-started/quickstart>.
2. Ruby 3 or newer, then `bundle install` in the project.
3. Edit `.maestro/screenshots.yaml`: go to each screen worth showing and add a
   `takeScreenshot`. The names are the order in the store (`01_home`,
   `02_orders`). Maestro finds what a screen reader would: a visible text, or
   `Semantics(identifier: 'orders-tab')`.

Use a demo account with believable data, never a real person's.

## Take them

Start one device, install the app on it and run the flow:

```bash
# Android emulator
fvm flutter build apk --debug${o.flavors.isEmpty ? '' : ' --flavor ${o.flavors.last}'} && fvm flutter install --debug${o.flavors.isEmpty ? '' : ' --flavor ${o.flavors.last}'}
bundle exec fastlane android capture
bundle exec fastlane android capture device:tablet10

# iOS simulator, on a Mac
fvm flutter run${o.flavors.isEmpty ? '' : ' --flavor ${o.flavors.last}'}    # installs it; quit once it is up
bundle exec fastlane ios capture
bundle exec fastlane ios capture device:ipad
```

`app_id:<id>` runs it against another flavor. `SCREENSHOT_LOCALE=pt-BR` files
them under another language: switch the device to it first.

Which device to start:

| Store | Device | Needed |
|---|---|---|
| App Store | an iPhone whose size App Store Connect lists as required | always; smaller ones are scaled down from it |
| App Store | iPad 13-inch | if the app runs on iPad |
| Google Play | any phone, 1080 px wide or more | always (at least 2) |
| Google Play | 7-inch and 10-inch tablets | if the app is for tablets |

Apple changes its list: check
[the current sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
before a new set. The pixel size is what tells App Store Connect which device a
picture is for.

## Look at them, then upload

They land in `fastlane/screenshots/` (iOS) and `fastlane/metadata/android/`
(Android). Then:

```bash
export APP_STORE_CONNECT_KEY_ID=… APP_STORE_CONNECT_ISSUER_ID=…
export APP_STORE_CONNECT_KEY_PATH=~/keys/AuthKey_XXXX.p8
bundle exec fastlane ios upload

export PLAY_SERVICE_ACCOUNT_PATH=~/keys/play-service-account.json
bundle exec fastlane android upload
```

`docs/STEPS_FOR_WORKFLOW.md` says how to get both keys. Keep them outside the
project. An upload **replaces** the screenshots of that language. On iOS it
needs a version in "Prepare for Submission"; on Android, a first build uploaded
by hand.
''';
}
