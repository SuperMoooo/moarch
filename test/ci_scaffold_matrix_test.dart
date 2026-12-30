import 'dart:io';

import 'package:moarch/src/init/init_options.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  test('CI scaffolds every preset', () {
    final workflow =
        loadYaml(File('.github/workflows/ci.yml').readAsStringSync())
            as YamlMap;
    final jobs = workflow['jobs'] as YamlMap;
    final scaffold = jobs['scaffold'] as YamlMap;
    final matrix = (scaffold['strategy'] as YamlMap)['matrix'] as YamlMap;

    expect(
      matrix['options'] as YamlList,
      unorderedEquals(['all', for (final preset in initPresets) preset.slug]),
    );
  });
}
