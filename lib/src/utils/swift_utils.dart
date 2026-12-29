/// Utility helpers for editing the iOS `AppDelegate.swift` file.
class SwiftUtils {
  SwiftUtils._();

  /// Ensures the `UNUserNotificationCenter` delegate assignment
  /// flutter_local_notifications needs is present, inside
  /// `application(_:didFinishLaunchingWithOptions:)` so it runs before launch
  /// finishes — which is when iOS hands over the notification that opened
  /// the app.
  ///
  /// Anchored on the `return super.application(...)` that closes that method
  /// in every Flutter template. The pre-UIScene template also registered the
  /// plugins there, so a project that lost the return line still gets the
  /// delegate above `GeneratedPluginRegistrant.register`. On the UIScene
  /// template that call moved to `didInitializeImplicitFlutterEngine`, which
  /// runs after launch — too late for the delegate — so the return line is
  /// tried first.
  ///
  /// Returns the content unchanged when `UNUserNotificationCenter` is already
  /// mentioned anywhere (the user wired it up themselves) or when neither
  /// anchor can be found (a customized AppDelegate is left alone rather than
  /// risk breaking it).
  static String ensureNotificationDelegate(String content) {
    if (content.contains('UNUserNotificationCenter')) return content;

    final lines = content.split('\n');
    var anchor = lines.indexWhere(
      (line) => line.contains('return super.application('),
    );
    if (anchor == -1) {
      anchor = lines.indexWhere(
        (line) => line.contains('GeneratedPluginRegistrant.register'),
      );
    }
    if (anchor == -1) return content;

    final indent = RegExp(r'^\s*').firstMatch(lines[anchor])!.group(0)!;
    lines.insertAll(anchor, [
      '$indent// Do not add a userNotificationCenter(_:didReceive:) override here',
      '$indent// without calling super: FlutterAppDelegate forwards notification taps',
      '$indent// to the plugins (flutter_local_notifications / firebase_messaging),',
      '$indent// and an override that skips super blocks them.',
      '${indent}if #available(iOS 10.0, *) {',
      '$indent  UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate',
      '$indent}',
    ]);
    return lines.join('\n');
  }
}
