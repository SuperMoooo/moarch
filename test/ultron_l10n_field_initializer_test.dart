import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/l10n_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A tab bar whose items are a field of the `State`. A field initializer
/// runs before the `State` is mounted and cannot read `context`
/// (`implicit_this_reference_in_initializer`), so its labels cannot become
/// `AppLocalizations.of(context)` where they stand.
const _homeView = r'''
import 'package:material_ui/material_ui.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final _tabs = const [
    BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
    BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) =>
      Scaffold(bottomNavigationBar: BottomNavigationBar(items: _tabs));
}
''';

void main() {
  late Directory root;
  late CommandRunner<int> runner;

  File file(String relative) =>
      File(p.joinAll([root.path, ...relative.split('/')]));
  void write(String relative, String content) =>
      (file(relative)..createSync(recursive: true)).writeAsStringSync(content);

  const viewPath = 'lib/features/home/presentation/views/home_view.dart';

  setUp(() async {
    root = await Directory.systemTemp.createTemp('ultron_l10n_field');
    write('pubspec.yaml', 'name: demo\n');
    write(
      'l10n.yaml',
      'arb-dir: lib/l10n\ntemplate-arb-file: app_en.arb\n'
          'output-localization-file: app_localizations.dart\n',
    );
    write('lib/l10n/app_en.arb', '{\n  "@@locale": "en"\n}\n');
    write(viewPath, _homeView);
    runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(L10nCommand(logger: Logger(level: Level.quiet)));
  });

  tearDown(() async => root.delete(recursive: true));

  test(
    'l10n extract never makes a State field initializer read context',
    () async {
      expect(await runner.run(['l10n', 'extract', '--path', root.path]), 0);

      final rewritten = file(viewPath).readAsStringSync();
      final fieldInitializer = rewritten.substring(
        rewritten.indexOf('final _tabs'),
        rewritten.indexOf('];') + 2,
      );
      expect(
        fieldInitializer,
        isNot(contains('of(context)')),
        reason:
            'a field initializer cannot read context; the rewrite made:\n'
            '$fieldInitializer',
      );
    },
  );
}
