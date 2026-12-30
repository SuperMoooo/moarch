import 'package:moarch/src/init/init_options.dart';
import 'package:moarch/src/utils/service_options.dart';
import 'package:test/test.dart';

void main() {
  final presets = initPresets;

  test('there are presets, each with a unique slug', () {
    expect(presets.length, greaterThanOrEqualTo(6));
    final slugs = presets.map((preset) => preset.slug).toList();
    expect(slugs.toSet(), hasLength(slugs.length));
  });

  for (final preset in presets) {
    group(preset.slug, () {
      test('requires only what it selects', () {
        expect(preset.selected, containsAll(preset.required));
      });

      // A preset that leans on a dependency rule would print a "Note: …
      // skipped" for a choice the user never made.
      test('survives the dependency rules unchanged', () {
        final stack = {...preset.selected};
        expect(InitOptions.reconcile(stack), isEmpty);
        expect(stack, preset.selected);
      });
    });
  }

  test('Mixpanel and the backend app info go without what they need', () {
    final stack = {
      'Mixpanel (beside Firebase Analytics)',
      ServiceOptions.appInfo.label,
    };
    expect(InitOptions.reconcile(stack), hasLength(2));
    expect(stack, isEmpty);

    final complete = {
      'Mixpanel (beside Firebase Analytics)',
      'Firebase Analytics',
      'Dio (REST API)',
      ServiceOptions.appInfo.label,
    };
    expect(InitOptions.reconcile(complete), isEmpty);
    expect(complete, hasLength(4));
  });

  test('reconcileSelection still drops what an option needs', () {
    final stack = {
      'Deep links (App Links + Universal Links)',
      'Offline sync (outbox + background)',
    };
    final notes = InitOptions.reconcile(stack);
    expect(stack, isEmpty);
    expect(notes, hasLength(2));
  });
}
