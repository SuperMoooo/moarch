import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create_command.dart';
import 'package:moarch/src/utils/string_utils.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A logger that keeps what was reported as an error.
class _RecordingLogger extends Logger {
  _RecordingLogger() : super(level: Level.quiet);

  final List<String> errors = [];

  @override
  void err(String? message, {LogStyle? style}) => errors.add('$message');
}

void main() {
  group('StringUtils.nameProblem', () {
    test('accepts the names a feature really has', () {
      for (final name in ['orders', 'userProfile', 'user-profile', 'Order2']) {
        expect(StringUtils.nameProblem(name), isNull, reason: name);
      }
    });

    test('refuses a name that would leave the features folder', () {
      for (final name in ['../x', r'..\x', 'a/b', '/etc', 'a.b', '']) {
        expect(StringUtils.nameProblem(name), isNotNull, reason: name);
      }
    });

    test('refuses a name that would not be a Dart identifier', () {
      for (final name in ['class', 'default', '1st', 'a\$b', "o'brien"]) {
        expect(StringUtils.nameProblem(name), isNotNull, reason: name);
      }
    });

    test('refuses a name whose camelCase form is a reserved word', () {
      // The trailing underscore is the usual workaround for a keyword, but
      // the generated constants and getters use the camelCase name, which
      // drops it again.
      for (final name in ['class_', 'in_', 'void_', 'is__', 'Class_']) {
        expect(StringUtils.nameProblem(name), isNotNull, reason: name);
      }
    });

    // Built-in identifiers and contextual keywords are not reserved words,
    // but the generated datasource reads `ApiConstants.<name>` inside an
    // async body, where some of them cannot stand as identifiers.
    test('refuses exactly the built-in words that do not parse where the '
        'generated code uses the name', () {
      const builtIns = [
        'abstract',
        'as',
        'augment',
        'base',
        'covariant',
        'deferred',
        'dynamic',
        'export',
        'extension',
        'external',
        'factory',
        'get',
        'hide',
        'implements',
        'import',
        'inline',
        'interface',
        'late',
        'library',
        'mixin',
        'of',
        'on',
        'operator',
        'part',
        'required',
        'sealed',
        'set',
        'show',
        'static',
        'sync',
        'async',
        'await',
        'yield',
        'type',
        'typedef',
        'when',
      ];
      for (final word in builtIns) {
        final source =
            'Future<void> load() async { await fetch(ApiConstants.$word); }\n'
            'Stream<int> watch() async* { yield ApiConstants.$word; }\n';
        final parses = parseString(
          content: source,
          throwIfDiagnostics: false,
        ).errors.isEmpty;
        expect(
          StringUtils.nameProblem(word) == null,
          parses,
          reason: '$word ${parses ? 'parses' : 'does not parse'}',
        );
      }
    });

    test('refuses a name Windows keeps for devices', () {
      for (final name in ['nul', 'CON', 'com1', 'lpt9']) {
        expect(StringUtils.nameProblem(name), isNotNull, reason: name);
      }
    });
  });

  group('StringUtils.featureNameProblem', () {
    test('refuses a name whose generated classes clash with ones a feature '
        'imports', () {
      // ListView, PageView, GridView, FormState, ConnectionState: material_ui
      // or flutter_riverpod exports each, so a file importing both stops
      // compiling (ambiguous_import).
      for (final name in ['list', 'page', 'grid', 'form', 'connection']) {
        expect(StringUtils.featureNameProblem(name), isNotNull, reason: name);
      }
    });

    test('accepts a name whose clash a declaration shadows', () {
      // flutter_riverpod exports StreamNotifier and Flutter KeyEvent, but the
      // feature's own class is declared where it is used, so nothing breaks.
      for (final name in ['stream', 'key', 'selection', 'orders', 'settings']) {
        expect(StringUtils.featureNameProblem(name), isNull, reason: name);
      }
    });

    test('refuses a name whose constant would hide a member every object '
        'has', () {
      // `static const hashCode` in AppRoutes conflicts with the instance
      // member it inherits from Object (conflicting_static_and_instance).
      for (final name in [
        'hash_code',
        'to_string',
        'runtime_type',
        'no_such_method',
        'HashCode',
      ]) {
        expect(StringUtils.featureNameProblem(name), isNotNull, reason: name);
      }
      expect(StringUtils.featureNameProblem('hash_codes'), isNull);
    });

    test('still refuses what nameProblem refuses', () {
      expect(StringUtils.featureNameProblem('../x'), isNotNull);
    });

    test('refuses every spelling whose classes are a taken name, and names '
        'the class it would declare', () {
      // The class name drops underscores, so these are `list` and
      // `form_field` to the compiler.
      expect(StringUtils.featureNameProblem('list_'), contains('ListView'));
      expect(StringUtils.featureNameProblem('List'), contains('ListView'));
      expect(
        StringUtils.featureNameProblem('form__field'),
        contains('FormFieldView'),
      );
      expect(
        StringUtils.featureNameProblem('list_'),
        contains('list_items'),
        reason: 'the suggestion must itself be accepted',
      );
      expect(StringUtils.featureNameProblem('list_items'), isNull);
    });
  });

  group('every create command that takes a name refuses a bad one', () {
    late Directory workspace;
    late String libPath;

    setUp(() {
      workspace = Directory.systemTemp.createTempSync('moarch_names');
      libPath = p.join(workspace.path, 'app', 'lib');
      File(p.join(workspace.path, 'app', 'pubspec.yaml'))
        ..createSync(recursive: true)
        ..writeAsStringSync(
          'name: demo\ndependencies:\n  flutter:\n    sdk: flutter\n'
          '  flutter_bloc: ^9.0.0\n  dio: ^5.0.0\n',
        );
      Directory(
        p.join(libPath, 'features', 'orders'),
      ).createSync(recursive: true);
    });

    tearDown(() => workspace.deleteSync(recursive: true));

    late _RecordingLogger logger;
    setUp(() => logger = _RecordingLogger());

    Future<int?> run(List<String> arguments) {
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(CreateCommand(logger: logger));
      return runner.run(['create', ...arguments, '--path', libPath]);
    }

    test('model, bloc, scope, table, tests and empty-factories', () async {
      final before = workspace
          .listSync(recursive: true)
          .map((entity) => entity.path)
          .toSet();

      for (final arguments in [
        ['model', 'orders', '../../../escaped'],
        ['bloc', 'orders', 'class'],
        ['scope', 'orders', '../../escaped'],
        ['table', '../../escaped'],
        ['tests', '../../escaped'],
        ['empty-factories', '../../escaped'],
        ['model', '../../escaped', 'order'],
      ]) {
        logger.errors.clear();
        expect(await run(arguments), 1, reason: arguments.join(' '));
        expect(
          logger.errors.join(),
          matches(RegExp('usable|reserved')),
          reason: '${arguments.join(' ')} must be refused for its name',
        );
      }

      final after = workspace
          .listSync(recursive: true)
          .map((entity) => entity.path)
          .toSet();
      expect(after, before, reason: 'a refused name writes nothing');
    });
  });
}
