/// The `assets/` folder: where each kind of file goes, and the Dart constants
/// that name them.
abstract final class AssetsTemplates {
  /// The folders bundled into the app, as `pubspec.yaml` lists them.
  static const List<String> bundledFolders = [
    'assets/brand/',
    'assets/icons/',
    'assets/images/',
  ];

  /// The sources of the launcher icon and splash, which only build tools
  /// read. Flutter does not bundle subfolders, so this one stays out of the
  /// app.
  static const String launcherFolder = 'assets/brand/launcher/';

  /// Returns `lib/core/constants/app_assets.dart`.
  static String appAssets() => r'''
/// The files bundled from `assets/`, one constant per file.
///
/// `static const String logo = '$brand/logo.png';`
abstract final class AppAssets {
  /// Logo and wordmark.
  static const String brand = 'assets/brand';

  /// Icons Material does not have.
  static const String icons = 'assets/icons';

  /// Photos and illustrations.
  static const String images = 'assets/images';
}
''';

  /// Returns `assets/README.md`.
  static String readme({bool withTranslations = false}) =>
      '''
# Assets

| Folder | What goes in it | In the app |
|---|---|---|
| `brand/` | Logo and wordmark | Yes |
| `brand/launcher/` | Sources for the launcher icon and splash: `icon.png` (1024x1024), `icon_foreground.png`, and `<flavor>.png` with flavors | No, the native projects get the generated sizes |
| `fonts/` | Font files and their licenses, declared under `flutter: fonts:` in `pubspec.yaml` | Yes |
| `icons/` | Icons Material does not have | Yes |
| `images/` | Photos and illustrations | Yes |${withTranslations ? '\n| `translations/` | One JSON file per language | Yes |' : ''}

- Name files in `snake_case`, for what they show: `empty_cart.png`, not
  `image2.png`.
- Put the 1x file in the folder and the sharper versions in `2.0x/` and
  `3.0x/` beside it, under the same name. Flutter picks one per screen.
- Add a constant to `lib/core/constants/app_assets.dart` and use it instead of
  the path.
- A new folder must be listed under `flutter: assets:` in `pubspec.yaml`:
  subfolders are not included.
''';
}
