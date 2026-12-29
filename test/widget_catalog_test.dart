import 'package:moarch/src/templates/ui/shared_templates.dart';
import 'package:moarch/src/utils/scaffold_catalog.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:moarch/src/utils/widget_catalog.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Widgets the preview screen deliberately does not import, and why.
///
/// The design-system screen is hand-written, so a new catalog entry does not
/// appear in it on its own — this list is what makes that a decision rather
/// than an oversight. Adding a widget to the catalog fails
/// `the preview screen covers the kit` until it is either previewed or listed
/// here.
/// Relative imports in generated widgets that point at a file moarch does
/// not generate, keyed `<stack> <slug> <import>` with why they are tolerated.
///
/// Empty is the goal: a generated file importing something that is never
/// written does not compile. Each entry here is a known bug, not a design.
const _unresolvedImports = <String, String>{};

const _notPreviewed = {
  // Read by every field in the family; there is nothing to look at on its own.
  'input-config': 'configuration, not a widget',
  'variants': 'the shared options, shown by the AppShape section',
  'input-title': 'drawn by every labeled field already on the screen',
  // Opened by the widgets that use them, which the screen does preview.
  'picker-sheet': 'opened by the date and time fields',
  'search-sheet': 'opened by the dropdown and multi-select fields',
  'country': 'a data table, not a widget',
  'action-listener': 'an extension on WidgetRef — nothing to render',
  // Context-free helpers: they need a rootNavigatorKey the preview's own
  // MaterialApp does not install.
  'dialogs': 'needs the app router\'s navigator key',
  'modals': 'needs the app router\'s navigator key',
  // Replaces the app instead of rendering into it, so there is no way to show
  // it inside the preview — and what it draws is ErrorView, already covered.
  'maintenance-gate': 'replaces the whole app; its screen is ErrorView',
  'update-gate': 'replaces the whole app, and only below a backend minimum',
  'onboarding-gate': 'replaces the whole app until its pages are finished',
  // Wraps the whole app from main.dart; inside the preview it would only
  // rescale the widgets already on screen, showing nothing of its own.
  'mo-adapt': 'mounted above MaterialApp; draws nothing of its own',
};

void main() {
  group('the shared options', () {
    /// Every kit file as a project gets it, by slug.
    final kit = {
      for (final spec in WidgetCatalog.all)
        spec.name: WidgetCatalog.sourceFor(spec, const WidgetVariants()),
    };

    test('are declared once, in app_variants.dart', () {
      for (final option in ['AppVariant', 'AppShape', 'AppSize']) {
        final owners = [
          for (final MapEntry(:key, :value) in kit.entries)
            if (value.contains('enum $option {')) key,
        ];
        expect(owners, ['variants'], reason: option);
      }
    });

    test('a widget that draws corners takes a shape', () {
      for (final name in [
        'avatar',
        'image',
        'button',
        'text-button',
        'icon-button',
        'leading-icon',
        'card',
        'list-tile',
        'expansion-tile',
        'tag',
        'banner',
        'toast',
        'bottom-sheet',
        'action-sheet',
        'progress-bar',
        'step-indicator',
        'tabs',
        'nav-rail',
        'drawer',
        'bottom-nav',
        'timeline',
        'carousel',
        'calendar',
        'audio-player',
        'drag-section',
        'table',
        'signature-pad',
      ]) {
        expect(
          kit[name],
          contains(RegExp(r'final App\w*Shape\?? \w*[sS]hape;')),
          reason: name,
        );
      }
    });

    test('each file imports only kit files its spec pulls in', () {
      final byFile = {for (final spec in WidgetCatalog.all) spec.file: spec};
      for (final spec in WidgetCatalog.all.where((s) => s.dir == 'widgets')) {
        final pulledIn = {
          for (final dep in WidgetCatalog.resolve([spec.name])) dep.name,
        };
        final imports = RegExp(
          r"^import '(\.[^']+)';",
          multiLine: true,
        ).allMatches(kit[spec.name]!);
        for (final import in imports) {
          final file = p.posix.normalize(
            p.posix.join(p.posix.dirname(spec.file), import[1]),
          );
          final imported = byFile[file];
          if (imported == null) continue;
          expect(
            pulledIn,
            contains(imported.name),
            reason: '${spec.name} imports $file without depending on it',
          );
        }
      }
    });
  });

  group('WidgetCatalog', () {
    test('slugs are unique', () {
      final names = WidgetCatalog.names;
      expect(names.toSet(), hasLength(names.length));
    });

    test('output paths are unique', () {
      final files = WidgetCatalog.all.map((w) => w.file).toList();
      expect(files.toSet(), hasLength(files.length));
    });

    test('every dep points at a real slug', () {
      final names = WidgetCatalog.names.toSet();
      for (final spec in WidgetCatalog.all) {
        for (final dep in spec.deps) {
          expect(
            names,
            contains(dep),
            reason: '${spec.name} depends on unknown widget "$dep"',
          );
        }
      }
    });

    test('every widget belongs to a known category', () {
      for (final spec in WidgetCatalog.all) {
        expect(
          WidgetCatalog.categories,
          contains(spec.category),
          reason: '${spec.name} has uncatalogued category "${spec.category}"',
        );
      }
    });

    test('nothing depends on the preview screen', () {
      for (final spec in WidgetCatalog.all) {
        expect(spec.deps, isNot(contains('design-system')));
      }
    });

    test('design-system pulls in the whole kit', () {
      // Its description promises a preview of everything, so its dependency
      // closure has to stay complete as widgets are added.
      final resolved = WidgetCatalog.resolve([
        'design-system',
      ]).map((w) => w.name).toSet();
      expect(resolved, equals(WidgetCatalog.names.toSet()));
    });

    test('resolve pulls in transitive deps and de-duplicates', () {
      // confirm-dialog -> button, leading-icon, dialogs
      final resolved = WidgetCatalog.resolve([
        'confirm-dialog',
        'confirm-dialog',
      ]).map((w) => w.name).toList();
      expect(resolved.toSet(), hasLength(resolved.length));
      expect(
        resolved,
        containsAll(['confirm-dialog', 'button', 'leading-icon', 'dialogs']),
      );
    });

    test('resolve ignores unknown names', () {
      expect(WidgetCatalog.resolve(['not-a-widget']), isEmpty);
    });

    test('the common set is self-contained', () {
      // `moarch init` writes only WidgetCatalog.common, so a common widget may
      // not import one that init never generates.
      final common = WidgetCatalog.common.map((w) => w.name).toSet();
      for (final spec in WidgetCatalog.common) {
        for (final dep in spec.deps) {
          expect(
            common,
            contains(dep),
            reason:
                '${spec.name} is generated on init but depends on "$dep", which is not',
          );
        }
      }
    });

    test('the preview screen covers the kit', () {
      // Checked per stack: a widget that only one stack gets can only be
      // previewed on that stack's screen.
      for (final stack in StateManagement.values) {
        final preview = SharedTemplates.designSystemView(
          stateManagement: stack,
        );
        for (final spec in WidgetCatalog.all) {
          if (spec.name == 'design-system') continue;
          if (_notPreviewed.containsKey(spec.name)) continue;
          if (!spec.supports(stack)) continue;
          expect(
            preview,
            contains("/${spec.file}'"),
            reason:
                '${spec.name} is in the ${stack.name} kit but its '
                'DesignSystemView never imports it. Add a preview section, or '
                'add it to _notPreviewed with the reason.',
          );
        }
      }
    });

    test('every relative import resolves to a file moarch generates', () {
      // The catalogs know where each generated file lands, so a relative
      // import can be resolved against them — which is the only check there
      // is that a file moved between directories still points at its
      // neighbours. Nothing else in CI parses the code inside a template.
      final unresolved = <String>[];

      for (final stack in StateManagement.values) {
        for (final spec in WidgetCatalog.all) {
          if (!spec.supports(stack)) continue;
          final source = WidgetCatalog.sourceFor(
            spec,
            WidgetVariants(stateManagement: stack, hasDarkTheme: true),
          );
          final dir = p.posix.dirname('lib/${spec.libFile}');

          for (final match in RegExp(
            r"^import '([^:']+)';",
            multiLine: true,
          ).allMatches(source)) {
            final import = match.group(1)!;
            final target = p.posix.normalize(p.posix.join(dir, import));
            final generated =
                WidgetCatalog.all.any((s) => 'lib/${s.libFile}' == target) ||
                ScaffoldCatalog.all.any(
                  (s) => s.path == target || s.blocPath == target,
                );
            if (generated) continue;

            final key = '${stack.name} ${spec.name} $import';
            if (_unresolvedImports.containsKey(key)) continue;
            unresolved.add('$key -> $target');
          }
        }
      }

      expect(
        unresolved,
        isEmpty,
        reason:
            'These generated files import something no catalog writes, so '
            'they will not compile. Fix the import, or record it in '
            '_unresolvedImports with the reason.',
      );
    });

    test('nothing is excused from an import that now resolves', () {
      // Otherwise a fixed import keeps its excuse, and the excuse goes on
      // covering for whatever breaks next in the same file.
      for (final key in _unresolvedImports.keys) {
        final parts = key.split(' ');
        final stack = StateManagement.values.firstWhere(
          (value) => value.name == parts.first,
        );
        final spec = WidgetCatalog.byName(parts[1]);
        expect(spec, isNotNull, reason: '$key names no catalog entry');
        expect(
          spec!.supports(stack),
          isTrue,
          reason: '$key excuses an import in a stack that never gets the file',
        );
        expect(
          WidgetCatalog.sourceFor(
            spec,
            WidgetVariants(stateManagement: stack, hasDarkTheme: true),
          ),
          contains("import '${parts[2]}';"),
          reason: '$key is no longer imported — drop the excuse',
        );
      }
    });

    test('nothing is excused from the preview that no longer exists', () {
      // Otherwise a renamed or dropped widget leaves an excuse behind that
      // silently covers for the next widget to take its slug.
      final names = WidgetCatalog.names.toSet();
      for (final name in _notPreviewed.keys) {
        expect(names, contains(name), reason: '$name is no longer in the kit');
      }
    });

    test('no template needs a language feature the project may not have', () {
      // A generated file lands in whatever project moarch is run in, and the
      // language version comes from *its* pubspec — not from the SDK the
      // developer has installed. Null-aware elements (`?header` in a collection)
      // need that pubspec to ask for Dart 3.8+, and a project scaffolded a while
      // ago does not, so the file fails to compile rather than merely linting.
      //
      // The rest of what the kit uses — RadioGroup, `spacing:`, `withValues` —
      // only needs a recent Flutter installed, which is a lower bar.
      //
      // A wrapped ternary is `? value` with a space; an element is `?value`.
      final nullAwareElement = RegExp(r'^\s*\?[A-Za-z_]', multiLine: true);
      for (final spec in WidgetCatalog.all) {
        expect(
          nullAwareElement.hasMatch(spec.template()),
          isFalse,
          reason:
              '${spec.name} uses a null-aware element. Write it as '
              '`x ?? const SizedBox.shrink()` or `if (x != null) ...[x]` so it '
              'compiles under an older language version.',
        );
      }
    });

    test('markdown lists every widget under its category heading', () {
      final markdown = WidgetCatalog.markdown();
      for (final spec in WidgetCatalog.all) {
        expect(markdown, contains('`${spec.name}`'));
        expect(markdown, contains('`${spec.title}`'));
      }
      for (final category in WidgetCatalog.categories) {
        expect(markdown, contains('## $category'));
      }
    });
  });
}
