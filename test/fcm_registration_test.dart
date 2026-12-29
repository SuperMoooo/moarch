import 'package:moarch/src/templates/core/services_templates.dart';
import 'package:moarch/src/utils/platform_requirements.dart';
import 'package:test/test.dart';

const _manifest = '''
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:label="demo">
    </application>
</manifest>
''';

const _plist = '''
<plist version="1.0">
<dict>
</dict>
</plist>
''';

void main() {
  group('the FCM service registers by Firebase Installation ID', () {
    final service = ServicesTemplates.firebaseNotificationsService();

    test('through register(), and none of the deprecated token calls', () {
      expect(service, contains('_messaging.register()'));
      expect(service, contains('_messaging.onRegistered.listen('));
      for (final deprecated in ['getToken(', 'onTokenRefresh', 'deleteToken']) {
        expect(service, isNot(contains(deprecated)), reason: deprecated);
      }
    });

    test('listens for the id before asking for it, so none is missed', () {
      expect(
        service.indexOf('_messaging.onRegistered.first'),
        allOf(
          greaterThan(0),
          lessThan(service.indexOf('_messaging.register()')),
        ),
      );
    });

    test('gives up on an attempt that never gets an answer', () {
      expect(service, contains('.timeout(_registrationTimeout)'));
    });
  });

  group('the native opt-in register() fails without', () {
    test('is declared once on Android', () {
      final once = PlatformRequirement.pushNotifications.patchManifest(
        _manifest,
      );
      expect(
        once,
        matches(
          RegExp(
            r'<meta-data\s+android:name="firebase_messaging_installation_id_enabled"'
            r'\s+android:value="true" />[\s\S]*</application>',
          ),
        ),
      );
      expect(PlatformRequirement.pushNotifications.patchManifest(once), once);
    });

    test('is declared once on iOS, as a boolean', () {
      final once = PlatformRequirement.pushNotifications.patchPlist(_plist);
      expect(
        once,
        contains(
          '\t<key>FirebaseMessagingInstallationIdEnabled</key>\n\t<true/>\n',
        ),
      );
      expect(PlatformRequirement.pushNotifications.patchPlist(once), once);
    });

    test('is missing from a project that has not opted in', () {
      expect(
        PlatformRequirement.pushNotifications.isDeclaredIn(_manifest),
        isFalse,
      );
      expect(
        PlatformRequirement.pushNotifications.isDescribedIn(_plist),
        isFalse,
      );
    });
  });
}
