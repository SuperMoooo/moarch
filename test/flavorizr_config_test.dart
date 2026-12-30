import 'package:moarch/src/templates/config/flavor_templates.dart';
import 'package:moarch/src/utils/flavorizr_config.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final generated = FlavorTemplates.flavorizrYaml(
    appTitle: 'Shop',
    androidId: 'com.acme.shop',
    iosId: 'com.acme.Shop',
    flavors: const ['dev', 'prod'],
  );

  test('reads the flavors with their ids', () {
    expect(FlavorizrConfig.flavors(generated), const [
      (name: 'dev', androidId: 'com.acme.shop.dev', iosId: 'com.acme.Shop.dev'),
      (name: 'prod', androidId: 'com.acme.shop', iosId: 'com.acme.Shop'),
    ]);
  });

  test('a file without a flavors block has none', () {
    expect(FlavorizrConfig.flavors('app:\n  dev:\n    name: x\n'), isEmpty);
  });

  test('what moarch writes makes the Xcode targets', () {
    expect(FlavorizrConfig.lacksIosTargets(generated), isFalse);
    expect(FlavorizrConfig.addIosTargets(generated), generated);
  });

  test('an older instruction list gets the two it lacks, once', () {
    final older = generated
        .replaceFirst(RegExp(r'.*- ios:buildTargets\r?\n'), '')
        .replaceFirst(RegExp(r'.*- ios:schema\r?\n'), '');
    expect(FlavorizrConfig.lacksIosTargets(older), isTrue);

    final fixed = FlavorizrConfig.addIosTargets(older);
    final instructions = (loadYaml(fixed) as YamlMap)['instructions'] as List;
    expect(
      instructions,
      containsAllInOrder(['ios:xcconfig', 'ios:buildTargets', 'ios:schema']),
    );
    expect(FlavorizrConfig.addIosTargets(fixed), fixed);
  });

  test('no instruction list runs them all, so nothing is missing', () {
    expect(FlavorizrConfig.lacksIosTargets('flavors:\n  dev:\n'), isFalse);
  });
}
