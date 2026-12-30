import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_flavors_command.dart';
import 'package:moarch/src/commands/create/create_theme_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/runner.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

class _RecordingLogger extends Logger {
  final List<String> errors = [];

  @override
  void err(String? message, {LogStyle? style}) => errors.add(message ?? '');

  @override
  void info(String? message, {LogStyle? style}) {}

  @override
  void warn(String? message, {String tag = 'WARN', LogStyle? style}) {}
}

void main() {
  late Directory tempDir;
  late String root;
  late _RecordingLogger logger;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('moarch_guards');
    root = tempDir.path;
    logger = _RecordingLogger();
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  File write(String relative, String content) =>
      File(p.joinAll([root, ...relative.split('/')]))
        ..createSync(recursive: true)
        ..writeAsStringSync(content);

  Set<String> filesOnDisk() => {
    for (final file in tempDir.listSync(recursive: true).whereType<File>())
      p.relative(file.path, from: root).replaceAll(r'\', '/'),
  };

  Future<int> run(List<String> args) => MoarchRunner(logger: logger).run(args);

  Future<void> scaffold(String stack) async {
    final init = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
    write('pubspec.yaml', 'name: demo\nenvironment:\n  sdk: ^3.14.0\n');
    await init.run(['init', '--path', root, '--all', '--state', stack]);
  }

  group('outside a Flutter project', () {
    test('create and update write nothing and say what is missing', () async {
      for (final args in [
        ['create', 'feature', 'cart', '--all', '--path', p.join(root, 'nope')],
        ['create', 'widget', 'button', '--path', p.join(root, 'nope', 'lib')],
        ['update', 'all', '--path', p.join(root, 'nope')],
      ]) {
        logger.errors.clear();
        expect(await run(args), 1, reason: args.join(' '));
        expect(logger.errors.join(), contains('No pubspec.yaml'));
        expect(filesOnDisk(), isEmpty);
      }
    });

    test('a lib/ inside lib/ does not become a second package', () async {
      write('pubspec.yaml', 'name: demo\n');
      write('lib/main.dart', 'void main() {}\n');
      final before = filesOnDisk();

      final code = await run([
        'create',
        'widget',
        'button',
        '--path',
        p.join(root, 'lib', 'lib'),
      ]);

      expect(code, 1);
      expect(filesOnDisk(), before);
    });
  });

  group('names already in use', () {
    test('create feature names the file that declares the class', () async {
      await scaffold('riverpod');
      write(
        'lib/shared/widgets/cart_list_view.dart',
        'class CartListView {\n  const CartListView();\n}\n',
      );

      expect(await run(['create', 'feature', 'cart', '--all', '-p', root]), 1);
      expect(
        logger.errors.single,
        allOf(
          contains('CartListView'),
          contains('shared/widgets/cart_list_view.dart'),
        ),
      );
      expect(
        Directory(p.join(root, 'lib', 'features', 'cart')).existsSync(),
        isFalse,
      );
    });

    test('create bloc refuses a class Flutter or the project has', () async {
      await scaffold('bloc');
      await run(['create', 'feature', 'orders', '--all', '-p', root]);
      await run(['create', 'feature', 'shop', '--all', '-p', root]);
      final before = filesOnDisk();

      for (final name in ['connection', 'status', 'orders_list']) {
        logger.errors.clear();
        expect(
          await run(['create', 'bloc', 'shop', name, '-p', root]),
          1,
          reason: name,
        );
        expect(logger.errors, isNotEmpty, reason: name);
      }
      expect(filesOnDisk(), before);
    });

    test('create scope refuses a scope Flutter exports', () async {
      await scaffold('bloc');
      await run(['create', 'feature', 'orders', '--all', '-p', root]);

      expect(await run(['create', 'scope', 'orders', 'focus', '-p', root]), 1);
      expect(logger.errors.single, contains('FocusScope'));
    });
  });

  test('--tag without an API client is refused, not ignored', () async {
    await scaffold('riverpod');
    expect(
      await run([
        'create',
        'feature',
        'cart',
        '--all',
        '--tag',
        'Cart',
        '-p',
        root,
      ]),
      1,
    );
    expect(logger.errors.single, contains('moarch api generate'));
  });

  group('create flavors', () {
    Future<int?> flavors(List<String> names) {
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(CreateFlavorsCommand(logger: logger));
      return runner.run(['flavors', '--path', root, ...names]);
    }

    test('refuses a repeated name and a second production flavor', () async {
      write('pubspec.yaml', 'name: demo\n');
      expect(await flavors(['dev', 'dev']), 1);
      expect(await flavors(['prod', 'production']), 1);
      expect(filesOnDisk(), {'pubspec.yaml'});
    });

    test('a failed run leaves no record of the files it removed', () async {
      write('pubspec.yaml', 'name: [unclosed\n');
      expect(await flavors(['dev', 'prod']), 1);
      expect(filesOnDisk(), {'pubspec.yaml'});
    });
  });

  test('create theme with nobody to ask points at --yes', () async {
    await scaffold('riverpod');
    final off = CommandRunner<int>(
      'moarch',
      'test',
    )..addCommand(CreateThemeCommand(logger: logger, hasTerminal: () => false));

    expect(await off.run(['theme', '--no-dark', '--path', root]), 1);
    expect(logger.errors.single, contains('--yes'));
  });

  group('an error the commands do not handle themselves', () {
    test('names the file that is not UTF-8 text', () async {
      write('pubspec.yaml', 'name: demo\n');
      write('lib/main.dart', '');
      File(
        p.join(root, 'pubspec.yaml'),
      ).writeAsBytesSync([0xff, 0xfe, 0x6e, 0x00]);

      expect(await run(['create', 'widget', 'button', '-p', root]), 1);
      expect(
        logger.errors.single,
        allOf(contains('pubspec.yaml'), contains('UTF-8')),
      );
      expect(logger.errors.single, isNot(contains('Unexpected error')));
    });

    test('says a question needs a terminal', () {
      expect(
        MoarchRunner.explain(const StdinException('no terminal')),
        contains('--all'),
      );
    });

    test('says which program could not be started', () {
      expect(
        MoarchRunner.explain(const ProcessException('fvm', ['dart'], 'gone')),
        allOf(contains('fvm'), contains('PATH')),
      );
    });

    test('leaves an unknown error to --verbose', () {
      expect(MoarchRunner.explain(StateError('odd')), isNull);
    });
  });
}
