import 'dart:convert';
import 'dart:typed_data';

import 'familjen_grotesk_data.dart';
import 'figtree_data.dart';

/// A Google Fonts family `init` writes into the project.
///
/// One variable font file holds every weight, so `FontWeight` works across
/// the family without a file per weight.
class BundledFont {
  const BundledFont._({
    required this.family,
    required this.fileStem,
    required String base64Data,
    required this.license,
  }) : _base64Data = base64Data;

  /// The font of display, headline and large title text.
  static const BundledFont display = BundledFont._(
    family: 'Familjen Grotesk',
    fileStem: 'FamiljenGrotesk',
    base64Data: familjenGroteskData,
    license: familjenGroteskLicense,
  );

  /// The font of everything else.
  static const BundledFont body = BundledFont._(
    family: 'Figtree',
    fileStem: 'Figtree',
    base64Data: figtreeData,
    license: figtreeLicense,
  );

  /// Every font `init` writes.
  static const List<BundledFont> all = [display, body];

  /// The name `TextStyle.fontFamily` and `pubspec.yaml` use.
  final String family;

  /// The file name without its extension.
  final String fileStem;

  /// The text of the family's Open Font License.
  final String license;

  final String _base64Data;

  /// Where the font goes, from the project root, as `pubspec.yaml` writes it.
  String get assetPath => 'assets/fonts/$fileStem.ttf';

  /// Where its license goes, beside it.
  String get licensePath => 'assets/fonts/$fileStem-OFL.txt';

  /// The font file's content.
  Uint8List get bytes => base64.decode(_base64Data.replaceAll('\n', ''));
}
