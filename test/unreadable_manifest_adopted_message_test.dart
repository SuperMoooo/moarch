import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_widget_command.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A logger that keeps every info line and warning it was given.
class _RecordingLogger extends Logger {
  _RecordingLogger() : super(level: Level.quiet);

  final List<String> infos = [];
  final List<String> warnings = [];

  @override
  void info(String? message, {LogStyle? style}) => infos.add('$message');

  @override
  void warn(String? message, {LogStyle? style, String tag = 'WARN'}) =>
      warnings.add('$message');
}

/// A manifest a merge left conflict markers in.
const _conflicted =
    '<<<<<<< HEAD\nversion: 1\n=======\nversion: 2\n>>>>>>> other\n';

void main() {
  late Directory tempDir;
  late String root;

  String at(String relative) => p.joinAll([root, ...p.posix.split(relative)]);
  File manifestFile() => File(at(ProjectManifest.fileName));

  Future<_RecordingLogger> createToast() async {
    final logger = _RecordingLogger();
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateWidgetCommand(logger: logger));
    expect(await runner.run(['widget', '--path', at('lib'), 'toast']), 0);
    return logger;
  }

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('moarch_unreadable_adopt');
    root = tempDir.path;
    File(at('pubspec.yaml'))
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'name: demo\ndependencies:\n  flutter:\n    sdk: flutter\n'
        '  flutter_riverpod: ^3.0.0\n  dio: ^5.0.0\n',
      );
    Directory(at('lib')).createSync();
    manifestFile().writeAsStringSync(_conflicted);
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  // The first run writes app_toast.dart but cannot record it. The second
  // finds it unchanged and unrecorded, so it "adopts" it: with the manifest
  // unreadable, nothing is recorded, and the run must not say otherwise.
  test('create widget never says an adopted file is recorded when the '
      'manifest cannot be read', () async {
    await createToast();
    final second = await createToast();

    expect(manifestFile().readAsStringSync(), _conflicted);
    expect(second.warnings.join('\n'), contains('cannot be read'));
    expect(
      second.infos.join('\n'),
      isNot(contains('recorded in ${ProjectManifest.fileName}')),
      reason:
          'the run warned that nothing is recorded, then said:\n'
          '${second.infos.join('\n')}',
    );
  });

  // The counterpart: when the manifest can be read, an adopted file really is
  // recorded, and the run must still say so.
  test('create widget says an adopted file is recorded when the manifest '
      'can be read', () async {
    manifestFile().deleteSync();
    await createToast();
    // Forget the record, so the second run finds an unrecorded kit file.
    manifestFile().deleteSync();
    final second = await createToast();

    expect(second.warnings.join('\n'), isNot(contains('cannot be read')));
    expect(
      second.infos.join('\n'),
      contains('recorded in ${ProjectManifest.fileName}'),
    );
    expect(manifestFile().readAsStringSync(), contains('app_toast.dart'));
  });
}
