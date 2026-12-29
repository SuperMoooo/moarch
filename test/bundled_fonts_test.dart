import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/templates/config/config_templates.dart';
import 'package:moarch/src/templates/core/core_templates.dart';
import 'package:moarch/src/utils/pubspec_utils.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  late Directory tempDir;
  late String root;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('moarch_fonts');
    root = tempDir.path;
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  void writePubspec(String content) =>
      File(p.join(root, 'pubspec.yaml')).writeAsStringSync(content);

  Map<String, String> declaredFonts() {
    final pubspec =
        loadYaml(File(p.join(root, 'pubspec.yaml')).readAsStringSync())
            as YamlMap;
    final families = (pubspec['flutter'] as YamlMap)['fonts'] as YamlList;
    return {
      for (final family in families.cast<YamlMap>())
        family['family'] as String:
            ((family['fonts'] as YamlList).first as YamlMap)['asset'] as String,
    };
  }

  group('init', () {
    test('every family AppDesign names is declared, and its file is a '
        'TrueType font with its license beside it', () async {
      writePubspec('name: demo\nflutter:\n  uses-material-design: true\n');
      final init = CommandRunner<int>('moarch', 'test')
        ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
      expect(await init.run(['init', '--path', root, '--all']), 0);

      final design = CoreTemplates.appDesign();
      final fonts = declaredFonts();
      for (final role in ['displayFont', 'bodyFont']) {
        final family = RegExp("$role = '([^']+)'").firstMatch(design)![1]!;
        final asset = fonts[family];
        expect(asset, isNotNull, reason: '$family is not in pubspec.yaml');

        final font = File(p.joinAll([root, ...asset!.split('/')]));
        expect(font.readAsBytesSync().take(4), [0, 1, 0, 0], reason: family);
        final license = File(p.setExtension(font.path, '-OFL.txt'));
        expect(license.readAsStringSync(), contains('SIL Open Font License'));
      }
    });

    test('--dry-run writes no font', () async {
      writePubspec('name: demo\n');
      final init = CommandRunner<int>('moarch', 'test')
        ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
      expect(await init.run(['init', '--path', root, '--all', '--dry-run']), 0);
      expect(Directory(p.join(root, 'assets')).existsSync(), isFalse);
    });
  });

  test('headings take the display font and running text the body font', () {
    final theme = ConfigTemplates.appTheme(withDark: true);
    String styleOf(String role) {
      final start = theme.indexOf('    $role: TextStyle(');
      return theme.substring(start, theme.indexOf('\n    ),', start));
    }

    for (final role in [
      'displayLarge',
      'displayMedium',
      'displaySmall',
      'headlineLarge',
      'headlineMedium',
      'headlineSmall',
      'titleLarge',
    ]) {
      expect(styleOf(role), contains('AppDesign.displayFont'), reason: role);
    }
    for (final role in [
      'titleMedium',
      'titleSmall',
      'bodyLarge',
      'bodyMedium',
      'bodySmall',
      'labelLarge',
      'labelMedium',
      'labelSmall',
    ]) {
      expect(styleOf(role), contains('AppDesign.bodyFont'), reason: role);
    }
    expect(theme, contains('get light => _themeFor('));
    expect(theme, contains('get dark => _themeFor('));
    expect(
      theme.substring(theme.indexOf('ThemeData _themeFor(')),
      contains('    fontFamily: AppDesign.bodyFont,\n    colorScheme'),
    );
  });

  group('ensureFonts', () {
    test('keeps the fonts a project declares and adds only the missing '
        'family', () async {
      writePubspec('''
name: demo
flutter:
  fonts:
    - family: Figtree
      fonts:
        - asset: fonts/Mine.ttf
''');
      await PubspecUtils.ensureFonts(
        root,
        assetsByFamily: {
          'Figtree': 'assets/fonts/Figtree.ttf',
          'Other': 'assets/fonts/Other.ttf',
        },
      );
      expect(declaredFonts(), {
        'Figtree': 'fonts/Mine.ttf',
        'Other': 'assets/fonts/Other.ttf',
      });
    });

    test('works on a pubspec whose flutter section is empty', () async {
      writePubspec('name: demo\nflutter:\n');
      await PubspecUtils.ensureFonts(
        root,
        assetsByFamily: {'Other': 'assets/fonts/Other.ttf'},
      );
      expect(declaredFonts(), {'Other': 'assets/fonts/Other.ttf'});
    });
  });
}
