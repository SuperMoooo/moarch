import 'package:moarch/src/templates/bloc/app_templates.dart' as bloc;
import 'package:moarch/src/templates/core/app_texts_templates.dart';
import 'package:moarch/src/templates/riverpod/app_templates.dart' as riverpod;
import 'package:moarch/src/utils/widget_catalog.dart';
import 'package:test/test.dart';

void main() {
  final english = AppTextsTemplates.appTexts();
  final localized = AppTextsTemplates.appTexts(withLocalization: true);

  test(
    'without translations the app has one language and nothing to follow',
    () {
      expect(english, contains('static const AppTexts current = AppTexts();'));
      expect(english, isNot(contains('PortugueseTexts')));
      expect(english, isNot(contains('follow(')));
    },
  );

  test('with translations the texts follow the language on screen', () {
    expect(localized, contains('static void follow(BuildContext context)'));
    expect(localized, contains("'pt' => const PortugueseTexts()"));
  });

  test('every text has a Portuguese one', () {
    final [base, portuguese] = localized.split('class PortugueseTexts');

    expect(_members(base), isNotEmpty);
    expect(_members(portuguese), _members(base));
  });

  test('both variants declare the same texts', () {
    expect(_members(english), _members(localized.split('class Portuguese')[0]));
  });

  test('the UI kit spells out none of them', () {
    final literals = [
      for (final match in RegExp(
        r"get \w+ =>\s+('[^'$]+');",
      ).allMatches(english))
        match[1]!,
    ];
    expect(literals, contains("'Try again'"));

    for (final spec in WidgetCatalog.all) {
      if (spec.name == 'design-system') continue;
      final source = spec.template();
      for (final literal in literals) {
        expect(source, isNot(contains(literal)), reason: spec.name);
      }
    }
  });

  final mains = {
    'riverpod': riverpod.AppTemplates.mainDart,
    'bloc': bloc.AppTemplates.mainDart,
  };
  for (final MapEntry(key: stack, value: mainDart) in mains.entries) {
    test('the $stack app follows the language only when it has several', () {
      const follow = 'AppTexts.follow(context);';
      expect(mainDart(withLocalization: true), contains(follow));
      expect(mainDart(withEasyLocalization: true), contains(follow));
      expect(mainDart(), isNot(contains('AppTexts')));
    });
  }
}

List<String> _members(String source) => [
  for (final match in RegExp(
    r'^  String (?:get )?(\w+)',
    multiLine: true,
  ).allMatches(source))
    match[1]!,
];
