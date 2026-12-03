import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/l10n_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A `State` whose strings sit where `context` cannot be used:
/// a `static late` field (no instance, so no `context`), a constructor
/// initializer list (before the `State` exists) and `initState` (mounted, but
/// inherited widgets such as `Localizations` cannot be read there yet).
const _profileView = r'''
import 'package:material_ui/material_ui.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  _ProfileViewState() : _header = const Text('Profile header');

  static late final Widget _badge = const Text('Gold member');

  final Widget _header;
  late Widget _footer;

  @override
  void initState() {
    super.initState();
    _footer = const Text('Member since');
  }

  @override
  Widget build(BuildContext context) =>
      Column(children: [_header, _badge, _footer, const Text('Your plan')]);
}
''';

void main() {
  late Directory root;
  late CommandRunner<int> runner;

  File file(String relative) =>
      File(p.joinAll([root.path, ...relative.split('/')]));
  void write(String relative, String content) =>
      (file(relative)..createSync(recursive: true)).writeAsStringSync(content);

  const viewPath = 'lib/features/profile/presentation/views/profile_view.dart';

  setUp(() async {
    root = await Directory.systemTemp.createTemp('l10n_context_scope');
    write('pubspec.yaml', 'name: demo\n');
    write(
      'l10n.yaml',
      'arb-dir: lib/l10n\ntemplate-arb-file: app_en.arb\n'
          'output-localization-file: app_localizations.dart\n',
    );
    write('lib/l10n/app_en.arb', '{\n  "@@locale": "en"\n}\n');
    write(viewPath, _profileView);
    runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(L10nCommand(logger: Logger(level: Level.quiet)));
  });

  tearDown(() async => root.delete(recursive: true));

  Future<String> extract() async {
    expect(await runner.run(['l10n', 'extract', '--path', root.path]), 0);
    return file(viewPath).readAsStringSync();
  }

  for (final (where, copy) in [
    ('a static late field', 'Gold member'),
    ('a constructor initializer list', 'Profile header'),
    ('initState', 'Member since'),
  ]) {
    test('l10n extract leaves a string in $where in place', () async {
      final rewritten = await extract();

      expect(
        rewritten,
        contains("Text('$copy')"),
        reason: 'context cannot be read in $where:\n$rewritten',
      );
    });
  }

  test('l10n extract still rewrites a string in build', () async {
    final rewritten = await extract();

    expect(rewritten, isNot(contains("Text('Your plan')")));
  });

  group('a parameter whose type only mentions BuildContext', () {
    // Helpers that take a builder or a callback over a context: the
    // parameter's source says `BuildContext`, but it is a function.
    const helpers = r'''
import 'package:material_ui/material_ui.dart';

class SettingsSections extends StatelessWidget {
  const SettingsSections({super.key});

  Widget section(Widget Function(BuildContext) builder) =>
      const Text('Section title');

  Widget tile(void Function(BuildContext) onOpen, BuildContext context) =>
      const Text('Open settings');

  @override
  Widget build(BuildContext context) => const SizedBox();
}
''';
    const helpersPath =
        'lib/features/settings/presentation/views/settings_sections.dart';

    setUp(() => write(helpersPath, helpers));

    test('is never used as the context', () async {
      expect(await runner.run(['l10n', 'extract', '--path', root.path]), 0);

      final rewritten = file(helpersPath).readAsStringSync();
      expect(rewritten, isNot(contains('of(builder)')), reason: rewritten);
      expect(rewritten, isNot(contains('of(onOpen)')), reason: rewritten);
    });

    test('gives way to a real BuildContext beside it', () async {
      expect(await runner.run(['l10n', 'extract', '--path', root.path]), 0);

      final rewritten = file(helpersPath).readAsStringSync();
      expect(rewritten, isNot(contains("Text('Open settings')")));
      expect(rewritten, contains('of(context)'), reason: rewritten);
    });
  });
}
