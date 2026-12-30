/// Templates for the flutter_flavorizr configuration `create flavors` writes.
class FlavorTemplates {
  FlavorTemplates._();

  /// The `flavorizr.yaml` written at the project root.
  ///
  /// The `instructions` list is the point of this file: it runs only the
  /// processors that patch the native side, so flavorizr writes nothing under
  /// `lib/`. The project keeps its single entry point and reads the flavor
  /// off [appFlavor]. `ios:buildTargets` and `ios:schema` make the Xcode
  /// configurations and schemes `--flavor` looks for on iOS.
  ///
  /// [appTitle] is the display name flavors decorate (`MyApp Dev`), and
  /// [androidId] / [iosId] the base ids the non-production flavors suffix
  /// with their own name.
  static String flavorizrYaml({
    required String appTitle,
    required String androidId,
    required String iosId,
    required List<String> flavors,
  }) {
    final buffer = StringBuffer()
      ..writeln('# Written by moarch — flutter_flavorizr configuration.')
      ..writeln('# Docs: https://pub.dev/packages/flutter_flavorizr')
      ..writeln('#')
      ..writeln('# Apply it with:')
      ..writeln('#')
      ..writeln('#   dart run flutter_flavorizr')
      ..writeln('#')
      ..writeln(
        '# The `instructions` below keep flavorizr to the native side: it',
      )
      ..writeln('# writes nothing under lib/. Dart reads the flavor off')
      ..writeln('# lib/config/env/app_flavor.dart.')
      ..writeln('# The same processors, one part at a time:')
      ..writeln('#')
      ..writeln(
        '#   dart run flutter_flavorizr -p '
        'android:flavorizrGradle,android:buildGradle,android:androidManifest',
      )
      ..writeln(
        '#   dart run flutter_flavorizr -p '
        'ios:xcconfig,ios:buildTargets,ios:schema,ios:plist',
      )
      ..writeln()
      ..writeln('app:')
      ..writeln('  android:')
      ..writeln('    flavorDimensions: "flavor"')
      ..writeln()
      ..writeln('flavors:');

    for (final flavor in flavors) {
      final isProd = isProduction(flavor);
      // Production ships under the app's own name and id; every other
      // flavor is suffixed so the builds install side by side.
      final name = isProd ? appTitle : '$appTitle ${_capitalize(flavor)}';
      final androidFlavorId = isProd ? androidId : '$androidId.$flavor';
      final iosFlavorId = isProd ? iosId : '$iosId.$flavor';

      buffer
        ..writeln('  $flavor:')
        ..writeln('    app:')
        ..writeln('      name: "$name"')
        ..writeln('    android:')
        ..writeln('      applicationId: "$androidFlavorId"')
        ..writeln('    ios:')
        ..writeln('      bundleId: "$iosFlavorId"');
    }

    buffer
      ..writeln()
      ..writeln('instructions:');
    for (final instruction in instructions) {
      buffer.writeln('  - $instruction');
    }

    return buffer.toString();
  }

  /// The flavorizr processors a project needs, in the order they run.
  static const List<String> instructions = [
    'android:flavorizrGradle',
    'android:buildGradle',
    'android:androidManifest',
    'ios:xcconfig',
    'ios:buildTargets',
    'ios:schema',
    'ios:plist',
  ];

  /// The flavors `create flavors` sets up when none is named, and the ones
  /// `.vscode/launch.json` has entries for from the start.
  static const List<String> defaultFlavors = ['dev', 'staging', 'prod'];

  /// Whether [flavor] is the one that ships under the app's own id.
  static bool isProduction(String flavor) =>
      flavor == 'prod' || flavor == 'production';

  /// The flavor a build made without `--flavor` counts as: production, or the
  /// last of [flavors] when none is named so.
  static String defaultOf(List<String> flavors) =>
      flavors.firstWhere(isProduction, orElse: () => flavors.last);

  /// `lib/config/env/app_flavor.dart` — the flavor the running build is.
  ///
  /// Flutter's own `appFlavor` is a string, null without `--flavor`; the enum
  /// makes a `switch` over it exhaustive.
  static String appFlavor(List<String> flavors) {
    final production = defaultOf(flavors);
    final values = [
      for (final flavor in flavors)
        '  /// `--flavor $flavor`.\n  $flavor${flavor == flavors.last ? ';' : ','}',
    ].join('\n\n');
    return '''
import 'package:flutter/services.dart' show appFlavor;

/// The flavors `flavorizr.yaml` declares.
enum AppFlavor {
$values

  /// The flavor this build was made for; [$production] without `--flavor`.
  static final AppFlavor current =
      values.asNameMap()[appFlavor] ?? AppFlavor.$production;

  /// Whether this is the flavor that ships to the stores.
  bool get isProduction => this == AppFlavor.$production;
}
''';
  }

  static String _capitalize(String word) =>
      word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}';
}
