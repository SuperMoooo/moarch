@Tags(['security'])
library;

import 'package:moarch/src/utils/plist_utils.dart';
import 'package:test/test.dart';

/// An Info.plist whose URL types were all removed in Xcode's Info tab, which
/// writes the emptied list as `<array/>`, followed by another array.
const _plist = '''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
	<key>CFBundleURLTypes</key>
	<array/>
	<key>UISupportedInterfaceOrientations</key>
	<array>
		<string>UIInterfaceOrientationPortrait</string>
	</array>
</dict>
</plist>
''';

const _orientations =
    '\t<key>UISupportedInterfaceOrientations</key>\n'
    '\t<array>\n'
    '\t\t<string>UIInterfaceOrientationPortrait</string>\n'
    '\t</array>\n';

const _scheme = 'com.googleusercontent.apps.123-abc';

void main() {
  test('the Google sign-in URL scheme is registered under CFBundleURLTypes '
      'when that list is empty, and no other array is touched', () {
    final out = PlistUtils.ensureUrlScheme(
      _plist,
      _scheme,
      comment: 'Google sign-in (REVERSED_CLIENT_ID)',
    );

    expect(
      out,
      contains(_orientations),
      reason: 'the orientations array is not where URL types go',
    );
    final urlTypes = out.indexOf('<key>CFBundleURLTypes</key>');
    final scheme = out.indexOf('<string>$_scheme</string>');
    expect(scheme, greaterThan(urlTypes));
    expect(
      scheme,
      lessThan(out.indexOf('<key>UISupportedInterfaceOrientations</key>')),
      reason: 'iOS reads URL schemes from CFBundleURLTypes only',
    );
  });
}
