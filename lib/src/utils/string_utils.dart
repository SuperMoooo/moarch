import 'screen_names.dart';

/// Utility helpers for naming and casing conversions.
class StringUtils {
  StringUtils._();

  /// Returns the generated toSnakeCase template.
  static String toSnakeCase(String input) {
    return input
        .replaceAllMapped(
          RegExp(r'([a-z0-9])([A-Z])'),
          (m) => '${m[1]}_${m[2]}',
        )
        .replaceAll(RegExp(r'[\s\-]+'), '_')
        .toLowerCase();
  }

  /// Returns the generated toPascalCase template.
  static String toPascalCase(String input) {
    final snake = toSnakeCase(input);
    return snake
        .split('_')
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join();
  }

  /// Returns the generated toCamelCase template.
  static String toCamelCase(String input) {
    final pascal = toPascalCase(input);
    if (pascal.isEmpty) return pascal;
    return '${pascal[0].toLowerCase()}${pascal.substring(1)}';
  }

  /// Dart's reserved words: a feature or model named one of these would be
  /// written into generated source as an identifier and fail to parse.
  static const Set<String> dartReservedWords = {
    'assert',
    'break',
    'case',
    'catch',
    'class',
    'const',
    'continue',
    'default',
    'do',
    'else',
    'enum',
    'extends',
    'false',
    'final',
    'finally',
    'for',
    'if',
    'in',
    'is',
    'new',
    'null',
    'rethrow',
    'return',
    'super',
    'switch',
    'this',
    'throw',
    'true',
    'try',
    'var',
    'void',
    'while',
    'with',
  };

  /// Not reserved words, but not identifiers inside an `async` or generator
  /// body either, which is where datasources read `ApiConstants.<name>`.
  static const Set<String> _asyncKeywords = {'await', 'yield'};

  /// Screen names whose generated classes (`<Name>View`, `<Name>State`,
  /// `<Name>Page`, `<Name>Notifier`, the skeleton...) are ones the files that
  /// use them also import from material_ui, cupertino_ui, flutter_riverpod
  /// or flutter_bloc: the `scroll` screen of `custom` gives
  /// `CustomScrollView`, and the project stops compiling (`ambiguous_import`).
  ///
  /// Measured, not guessed: a screen was created, on both stacks, for every
  /// public class those packages declare (Flutter 3.50, material_ui 1.12,
  /// flutter_riverpod 3.5, flutter_bloc 9.1) whose name is such a prefix plus
  /// a generated suffix, and `flutter analyze` kept the ones that broke.
  /// Names a declaration shadows (`stream`: `StreamNotifier` is declared
  /// where it is used) compile and are not here.
  static const Set<String> _screenNamesFlutterTakes = {
    'android',
    'animated_grid',
    'animated_list',
    'animated_physical',
    'animated_widget_base',
    'app_kit',
    'async',
    'autofill_group',
    'box_scroll',
    'carousel',
    'connection',
    'consumer',
    'cross_fade',
    'custom_scroll',
    'custom_transition',
    'drawer_controller',
    'editable_text',
    'form',
    'form_field',
    'grid',
    'html_element',
    'implicitly_animated_widget',
    'inherited',
    'license',
    'list',
    'list_wheel_scroll',
    'lock',
    'material',
    'navigator',
    'nested_scroll',
    'nested_scroll_view',
    'no_transition',
    'overlay',
    'page',
    'paginated_data_table',
    'physical',
    'popup_menu_button',
    'popup_menu_item',
    'raw',
    'raw_gesture_detector',
    'raw_scrollbar',
    'raw_tooltip',
    'refresh_indicator',
    'reorderable_list',
    'scaffold',
    'scaffold_messenger',
    'scroll',
    'scroll_notification_observer',
    'scrollable',
    'segmented_button',
    'selectable_region',
    'selection_area',
    'single_child_scroll',
    'sliver_animated_grid',
    'sliver_animated_list',
    'sliver_reorderable_list',
    'step',
    'tab_bar',
    'tooltip',
    'two_dimensional_scroll',
    'two_dimensional_scrollable',
    'ui_kit',
    'undo_history',
    'widget',
  };

  /// The names in [_screenNamesFlutterTakes] whose clash is `<Name>State`, the only
  /// class of a lone bloc Flutter has one of: a `list` bloc is fine.
  static const Set<String> _blocNamesFlutterTakes = {
    'animated_grid',
    'animated_list',
    'animated_widget_base',
    'autofill_group',
    'connection',
    'cross_fade',
    'drawer_controller',
    'editable_text',
    'form',
    'form_field',
    'implicitly_animated_widget',
    'lock',
    'navigator',
    'nested_scroll_view',
    'overlay',
    'paginated_data_table',
    'popup_menu_button',
    'popup_menu_item',
    'raw_gesture_detector',
    'raw_scrollbar',
    'raw_tooltip',
    'refresh_indicator',
    'reorderable_list',
    'scaffold',
    'scaffold_messenger',
    'scroll_notification_observer',
    'scrollable',
    'segmented_button',
    'selectable_region',
    'selection_area',
    'sliver_animated_grid',
    'sliver_animated_list',
    'sliver_reorderable_list',
    'step',
    'tooltip',
    'two_dimensional_scrollable',
    'undo_history',
    'widget',
  };

  /// Scope names whose `<Name>Scope` Flutter or go_router already exports,
  /// from Flutter 3.50 and go_router 18.2.
  static const Set<String> _scopeNamesFlutterTakes = {
    'ActiveBranch',
    'Autofill',
    'Build',
    'DisableWidgetInspector',
    'EnableWidgetInspector',
    'Focus',
    'GoRouterStateRegistry',
    'HeroController',
    'Pop',
    'Restoration',
    'RootRestoration',
    'SelectableRegionSelectionStatus',
    'SelectionRegistrar',
    'UnmanagedRestoration',
    'WillPop',
    'Window',
  };

  /// The instance members every Dart class inherits from `Object`. A
  /// feature declares `static const <name>` in `AppRoutes` and
  /// `ApiConstants`, and a static member cannot share a name with an
  /// inherited instance one (`conflicting_static_and_instance`).
  static const Set<String> _objectMembers = {
    'hashCode',
    'noSuchMethod',
    'runtimeType',
    'toString',
  };

  /// Names Windows reserves for devices: a folder called `nul` cannot be
  /// created there.
  static final RegExp _windowsDeviceName = RegExp(
    r'^(con|prn|aux|nul|com[1-9]|lpt[1-9])$',
  );

  /// Returns why [raw] cannot name a [what] (a feature, a model...), or null
  /// when it can.
  ///
  /// The name ends up as a folder, a file stem and a Dart identifier, so it
  /// is checked after snake-casing: letters, digits and underscores, starting
  /// with a letter. That also rules out `../x`, which would write above the
  /// project, and anything with a quote or `$` that would leak into source.
  static String? nameProblem(String raw, {String what = 'name'}) {
    final snake = toSnakeCase(raw);
    if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(snake)) {
      return '"$raw" is not a usable $what: use letters, digits and '
          'underscores, starting with a letter.';
    }
    if (dartReservedWords.contains(snake)) {
      return '"$raw" is a reserved word in Dart and cannot name a $what.';
    }
    // Constants, getters and variables in the generated source use the
    // camelCase form, which drops underscores: `class_` is `class` again.
    final camel = toCamelCase(snake);
    if (dartReservedWords.contains(camel)) {
      return '"$raw" becomes "$camel" in generated code, a reserved word in '
          'Dart, so it cannot name a $what.';
    }
    if (_asyncKeywords.contains(camel)) {
      return '"$raw" becomes "$camel" in generated code, which cannot be an '
          'identifier inside the async code moarch writes, so it cannot name '
          'a $what.';
    }
    if (_windowsDeviceName.hasMatch(snake)) {
      return '"$raw" is a reserved device name on Windows and cannot name '
          'a $what.';
    }
    return null;
  }

  /// [nameProblem] for a feature, plus a name whose constants would clash
  /// with an `Object` member ([_objectMembers]).
  static String? featureNameProblem(String raw) {
    final problem = nameProblem(raw, what: 'feature');
    if (problem != null) return problem;
    final constantName = toCamelCase(raw);
    if (_objectMembers.contains(constantName)) {
      return '"$raw" becomes "$constantName" in AppRoutes and ApiConstants, '
          'a member every Dart object has, so it cannot name a feature.';
    }
    return null;
  }

  /// Why [screen] cannot be a screen of [feature], or null when it can.
  ///
  /// Its classes start with both names, so a reserved word is fine (`new`
  /// gives `OrdersNew`) and what Flutter exports is checked against the pair.
  static String? screenNameProblem(String feature, String screen) {
    final folder = toSnakeCase(screen);
    if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(folder)) {
      return '"$screen" is not a usable screen name: use letters, digits and '
          'underscores, starting with a letter.';
    }
    if (_windowsDeviceName.hasMatch(folder)) {
      return '"$screen" is a reserved device name on Windows and cannot name '
          'a screen.';
    }
    if (folder == ScreenNames.sharedFolder) {
      return 'presentation/shared/ holds what the screens of a feature share, '
          'so "$screen" cannot name a screen.';
    }
    return _flutterClashProblem(
      '${feature}_$screen',
      takenNames: _screenNamesFlutterTakes,
      suffix: 'View',
    );
  }

  /// [nameProblem] for a bloc, plus a name whose generated classes would
  /// clash with ones Flutter or flutter_bloc export.
  static String? blocNameProblem(String raw) =>
      nameProblem(raw, what: 'bloc name') ??
      _flutterClashProblem(
        raw,
        takenNames: _blocNamesFlutterTakes,
        suffix: 'State',
      );

  /// Why the scope [stem] (`Matter` for `MatterScope`) cannot be created, or
  /// null when Flutter has no scope of that name.
  static String? scopeStemProblem(String stem) =>
      _scopeNamesFlutterTakes.contains(stem)
      ? 'Flutter already has a ${stem}Scope, and a file importing both would '
            'not compile. Pick another name for the scope.'
      : null;

  // The classes are named from the PascalCase form, which drops every
  // underscore, so `list_` and `form__field` are `list` and `form_field` to
  // the compiler. Compare that form, not the folder name.
  static String? _flutterClashProblem(
    String raw, {
    required Set<String> takenNames,
    required String suffix,
  }) {
    final className = toPascalCase(raw);
    final classNameAsSnake = toSnakeCase(className);
    if (!takenNames.contains(classNameAsSnake)) return null;
    return '"$raw" would declare classes that Flutter or its state package '
        'already exports ($className$suffix, say), and the project would stop '
        'compiling. Pick a longer name (${classNameAsSnake}_items, say).';
  }
}
