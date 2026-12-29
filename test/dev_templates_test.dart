import 'dart:convert';

import 'package:moarch/src/templates/misc/dev_templates.dart';
import 'package:moarch/src/utils/package_versions.dart';
import 'package:moarch/src/utils/scaffold_catalog.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// Both files are JSON-with-comments, which VS Code accepts and `jsonDecode`
/// does not. Dropping the comment lines is enough to check the rest is valid
/// JSON — no string in either template contains `//`.
Map<String, dynamic> _decodeJsonc(String source) {
  final stripped = source
      .split('\n')
      .where((line) => !line.trimLeft().startsWith('//'))
      .join('\n');
  return jsonDecode(stripped) as Map<String, dynamic>;
}

void main() {
  group('buildYaml', () {
    test('configures json_serializable for nested toJson and snake keys', () {
      final yaml = DevTemplates.buildYaml();

      expect(yaml, contains('json_serializable:'));
      expect(yaml, contains('explicit_to_json: true'));
      expect(yaml, contains('field_rename: snake'));
    });
  });

  group('fvmrc', () {
    test('pins an exact Flutter release, not a channel', () {
      final pin = (jsonDecode(DevTemplates.fvmrc()) as Map)['flutter'];

      expect(pin, DevTemplates.flutterVersion);
      expect(pin, matches(RegExp(r'^\d+\.\d+\.\d+$')));
    });
  });

  group('l10nYaml', () {
    test('silences the deprecated delegates gen-l10n still writes', () {
      final config = loadYaml(DevTemplates.l10nYaml()) as YamlMap;

      expect(config['arb-dir'], 'lib/l10n');
      expect(config['template-arb-file'], 'app_en.arb');
      expect(config['output-localization-file'], 'app_localizations.dart');
      expect(config['header'], '// ignore_for_file: deprecated_member_use');
    });

    test('the header entry parses on its own, as doctor appends it', () {
      final entry = loadYaml(DevTemplates.l10nHeaderEntry) as YamlMap;

      expect(entry.keys, ['header']);
    });
  });

  group('launcherIcons', () {
    test('makes both platforms\' icons from one image', () {
      final yaml = loadYaml(DevTemplates.launcherIcons()) as Map;
      final icons = yaml['flutter_launcher_icons'] as Map;

      expect(icons['image_path'], 'assets/brand/launcher/icon.png');
      expect(icons['android'], isTrue);
      expect(icons['ios'], isTrue);
      expect(icons['remove_alpha_ios'], isTrue);
    });

    test('a flavor reads its own image and says how iOS picks it', () {
      final source = DevTemplates.launcherIconsFlavor('dev');
      final icons = (loadYaml(source) as Map)['flutter_launcher_icons'] as Map;

      expect(icons['image_path'], 'assets/brand/launcher/dev.png');
      expect(source, contains('AppIcon-dev'));
      expect(source, contains('ASSETCATALOG_COMPILER_APPICON_NAME'));
    });

    test('is a catalog entry and a pinned dev dependency', () {
      expect(
        ScaffoldCatalog.byName('launcher-icons')?.path,
        'flutter_launcher_icons.yaml',
      );
      expect(PackageVersions.packages, contains('flutter_launcher_icons'));
    });
  });

  group('vscodeSettings', () {
    test('points the extension at the fvm SDK the .fvmrc pins', () {
      final settings = _decodeJsonc(DevTemplates.vscodeSettings());

      expect(settings['dart.flutterSdkPath'], '.fvm/flutter_sdk');
    });

    test('keeps the SDK copy out of search and the file watcher', () {
      final settings = _decodeJsonc(DevTemplates.vscodeSettings());

      expect(settings['search.exclude'], {'**/.fvm': true});
      expect(settings['files.watcherExclude'], {'**/.fvm': true});
    });
  });

  group('vscodeLaunch', () {
    List<Map<String, dynamic>> configurations() =>
        (_decodeJsonc(DevTemplates.vscodeLaunch())['configurations'] as List)
            .cast<Map<String, dynamic>>();

    test('every configuration is a dart launch — the extension defaults to '
        'the scaffold entry point', () {
      for (final config in configurations()) {
        expect(config['type'], 'dart', reason: '${config['name']}');
        expect(config['request'], 'launch', reason: '${config['name']}');
      }
    });

    test('names are unique — the picker addresses them by name', () {
      final names = configurations().map((config) => config['name']).toList();

      expect(names.toSet(), hasLength(names.length));
    });

    test('the unflavored entries cover all three build modes', () {
      final modes = {
        for (final config in configurations())
          if (config['args'] == null) config['name']: config['flutterMode'],
      };

      expect(modes, {
        'debug': 'debug',
        'profile': 'profile',
        'release': 'release',
      });
    });

    test('each flavor is passed to the tool', () {
      for (final flavor in ['dev', 'staging', 'prod']) {
        final flavored = configurations()
            .where(
              (config) => (config['args'] as List?)?.contains(flavor) ?? false,
            )
            .toList();

        expect(flavored, isNotEmpty, reason: flavor);
        for (final config in flavored) {
          expect(config['args'], [
            '--flavor',
            flavor,
          ], reason: '${config['name']}');
        }
      }
    });

    test('every flavor can be run in debug and in release', () {
      for (final flavor in ['dev', 'staging', 'prod']) {
        final modes = configurations()
            .where(
              (config) => (config['args'] as List?)?.contains(flavor) ?? false,
            )
            .map((config) => config['flutterMode'])
            .toSet();

        expect(
          modes,
          containsAll(<Object?>['debug', 'release']),
          reason: flavor,
        );
      }
    });
  });
}
