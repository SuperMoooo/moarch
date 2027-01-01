import 'project_docs_templates.dart';

/// `docs/NATIVE.md`: calling Kotlin, Swift and platform SDKs from the app.
///
/// The generated bindings avoid `*.g.dart`: projects git-ignore that name and
/// CI only runs build_runner, so bindings named so would be missing there.
abstract final class NativeDocsTemplates {
  static const _inShort = '''
This app is written in Dart, but the phone itself speaks other languages: Kotlin
on Android, Swift on iPhone. Most days you never notice, because packages
translate for you.

**An example: you want to know how full the battery is.**

1. Look on [pub.dev](https://pub.dev) first. Somebody has probably made a package
   for it. Use it, and you are done.
2. Nobody has? Write down the question in Dart: "what is the battery level?".
3. A tool called **Pigeon** writes the translation for both phones.
4. You write the short answer in Kotlin and in Swift.
5. The rest of the app calls a normal Dart service, and never knows.

So this page is for step 2 onwards: the rare day when no package does what you
need.
''';

  /// The guide.
  static String guide(DocsOptions o) =>
      '''
${ProjectDocsTemplates.header('Native code', 'How to reach what only Android or iOS has.', _inShort)}
## Which tool

Take the first that fits:

| You want | Use |
|---|---|
| Something a maintained package already does | the package, from [pub.dev](https://pub.dev) |
| To write a little Kotlin and Swift of your own | [Pigeon](https://pub.dev/packages/pigeon): you declare the calls in Dart, it generates both sides, typed |
| To call an Android SDK or library class from Dart, with no Kotlin | [JNIgen](https://docs.flutter.dev/interop/jnigen) |
| To call an Apple framework from Dart, with no Swift | [FFIgen](https://docs.flutter.dev/interop/ffigen), on a Mac |

**Pigeon is the default.** It works the same on both platforms and Flutter
recommends it for ordinary calls. JNIgen and FFIgen are stable and skip the
channel, so calls are synchronous and fast, but you then handle threads and
native memory from Dart. Reach for them for a large SDK, heavy data or a call
that cannot be async.

Two things that are not ready: FFIgen on pure Swift (a class needs `@objc`),
and Pigeon's own native interop mode, which is a preview.

## Where it goes

- The generated bindings and the service over them: `lib/core/services/`, or
  the feature's `data/datasources/` when one feature owns it.
- **Never import bindings from a screen${o.bloc ? ', a bloc' : ', a notifier'} or a repository.** Wrap them in
  a service, register it in `lib/config/di/core_module.dart` and use that: it
  can be mocked in a test, and it is the one place that knows the platform.
- **Name generated files `*.pigeon.dart`, `*.jni.dart` or `*.objc.dart`,
  never `*.g.dart`.** `*.g.dart` is git-ignored here and CI only runs
  build_runner, so the bindings would be missing there. Commit them.
- Run `fvm dart format .` after generating.
- A permission or a usage description goes in `AndroidManifest.xml` and
  `Info.plist`, as for any plugin.

## Pigeon: your own Kotlin and Swift

```bash
fvm flutter pub add dev:pigeon
```

**1. Declare the calls**, in `pigeons/battery_api.dart`:

```dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/core/services/battery_api.pigeon.dart',
    kotlinOut: 'android/app/src/main/kotlin/battery/BatteryApi.pigeon.kt',
    kotlinOptions: KotlinOptions(package: 'battery'),
    swiftOut: 'ios/Runner/BatteryApi.pigeon.swift',
  ),
)
@HostApi()
abstract class BatteryApi {
  /// The charge in percent.
  int level();
}
```

**2. Generate both sides**, and again after every change to that file:

```bash
fvm dart run pigeon --input pigeons/battery_api.dart
fvm dart format .
```

**3. Android** — `android/app/src/main/kotlin/battery/Battery.kt`:

```kotlin
package battery

import android.content.Context
import android.os.BatteryManager

class Battery(private val context: Context) : BatteryApi {
    override fun level(): Long {
        val manager = context.getSystemService(BatteryManager::class.java)
        return manager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY).toLong()
    }
}
```

and in `MainActivity.kt` (add the override if it is not there):

```kotlin
override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    BatteryApi.setUp(flutterEngine.dartExecutor.binaryMessenger, Battery(applicationContext))
}
```

**4. iOS** — `ios/Runner/Battery.swift`:

```swift
import UIKit

class Battery: BatteryApi {
  func level() throws -> Int64 {
    UIDevice.current.isBatteryMonitoringEnabled = true
    return Int64(UIDevice.current.batteryLevel * 100)
  }
}
```

and in `AppDelegate.swift`, inside `didInitializeImplicitFlutterEngine`:

```swift
BatteryApiSetup.setUp(
  binaryMessenger: engineBridge.applicationRegistrar.messenger(),
  api: Battery()
)
```

Add both Swift files to the **Runner** target in Xcode (right-click `Runner` →
**Add Files to "Runner"…**). A file that is only in the folder is not compiled.

**5. The service**, the only file that imports the bindings:

```dart
import 'battery_api.pigeon.dart';

/// The phone's battery.
class BatteryService {
  final BatteryApi _api = BatteryApi();

  /// The charge in percent.
  Future<int> level() => _api.level();
}
```

An error thrown in Kotlin or Swift arrives as a `PlatformException`: catch it
in the service. Changing Kotlin or Swift needs a full restart, not a hot
reload.

## JNIgen: an Android class from Dart

```bash
fvm flutter pub add jni dev:jnigen
```

It needs JDK 17 to 21, and on Windows the JDK's `bin\\server` folder on `PATH`.
List the classes in `tool/jnigen.dart`:

```dart
import 'dart:io';

import 'package:jnigen/jnigen.dart';

Future<void> main() async {
  final root = Platform.script.resolve('../');
  await JniGenerator(
    input: Input(
      classes: ['android.os.Build'],
      androidSdk: AndroidSdk(addGradleDeps: true, androidExample: root),
    ),
    output: Output(
      dart: DartOutput(
        path: root.resolve('lib/core/services/android_build.jni.dart'),
        structure: OutputStructure.singleFile,
      ),
    ),
  ).generate();
}
```

```bash
fvm dart run tool/jnigen.dart
fvm dart format .
```

Then call it from a service, behind a platform check:

```dart
import 'dart:io';

import 'package:jni/jni.dart';

import 'android_build.jni.dart';

/// What phone this is.
class DeviceModelService {
  /// The Android model name, or null on iOS.
  String? get model => Platform.isAndroid
      ? Build.MODEL?.toDartString(releaseOriginal: true)
      : null;
}
```

- `addGradleDeps` also finds the classes of any library in
  `android/app/build.gradle.kts`.
- A Java object stays in memory until it is released: `releaseOriginal: true`,
  `.release()` or `.use()`.
- Calls run on the calling thread. One that touches views goes through
  `runOnPlatformThread` from `dart:ui`.
- With R8 on, keep the classes you call in `android/app/proguard-rules.pro`:
  it cannot see a call made from Dart.

## FFIgen: an Apple framework from Dart

```bash
fvm flutter pub add objective_c dev:ffigen
```

It reads the headers in Xcode's SDK, so it only runs on a Mac. In
`tool/ffigen.dart`, include just the classes you use, or the output is huge:

```dart
import 'dart:io';

import 'package:ffigen/ffigen.dart';

Future<void> main() async {
  final root = Platform.script.resolve('../');
  await FfiGenerator(
    input: Input(
      entryPoints: [
        Uri.file(
          '\$iosSdkPath/System/Library/Frameworks/AVFAudio.framework/Headers/AVAudioPlayer.h',
        ),
      ],
    ),
    objectiveC: const ObjectiveC(),
    visitors: [
      Visitor(
        objCInterface: (node) {
          if (node.name == 'AVAudioPlayer') node.isIncluded = true;
        },
      ),
    ],
    output: Output(
      dart: DartOutput(
        path: root.resolve('lib/core/services/audio_player.objc.dart'),
      ),
    ),
  ).generate();
}
```

```bash
fvm dart run tool/ffigen.dart
fvm dart format .
```

Call it behind `Platform.isIOS`. UI classes only work on the main thread, and
a Dart closure handed to Objective-C can leak what it captures: the
[FFIgen guide](https://docs.flutter.dev/interop/ffigen) covers both.
''';
}
