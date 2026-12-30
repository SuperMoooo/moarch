import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../utils/process_runner.dart';
import '../utils/project_manifest.dart';
import '../utils/scaffold_catalog.dart';

/// `moarch env <flavor>` — makes `.env.<flavor>` the values the next build
/// has: copies it over `.env` and regenerates `AppEnv`.
///
/// The values are compiled in, so changing the flavor of a run means both. The
/// editor runs this before each debug session, so it does nothing when nothing
/// changed since the last time.
class EnvCommand extends Command<int> {
  /// Creates the command. Tests pass their own [runner].
  EnvCommand({required Logger logger, ProcessRunner runner = runInTerminal})
    : _logger = logger,
      _runner = runner {
    argParser
      ..addOption('path', abbr: 'p', defaultsTo: '.', help: 'The project root.')
      ..addFlag(
        'force',
        abbr: 'f',
        negatable: false,
        help:
            'Replace .env even when its values are in no .env.<flavor>, and '
            'regenerate AppEnv even when it is up to date.',
      );
  }

  final Logger _logger;
  final ProcessRunner _runner;

  @override
  String get name => 'env';

  @override
  String get description =>
      'Switch .env to a flavor\'s values (.env.<flavor>) and regenerate '
      'AppEnv.';

  @override
  String get invocation => 'moarch env <flavor>';

  @override
  Future<int> run() async {
    final root = p.absolute(argResults?['path'] as String? ?? '.');
    final rest = argResults?.rest ?? const <String>[];
    final flavors = ScaffoldContext.detect(root).flavorNames;

    if (flavors.isEmpty) {
      _logger.err(
        'This project has no flavors: .env holds its values. '
        '`moarch create flavors` sets them up.',
      );
      return 1;
    }
    final active = _activeFlavor(root, flavors);
    if (rest.isEmpty) {
      for (final flavor in flavors) {
        final isMissing = !_envOf(root, flavor).existsSync();
        _logger.info(
          '  ${flavor == active ? '●' : '○'} $flavor'
          '${isMissing ? '   (.env.$flavor is missing)' : ''}',
        );
      }
      _logger.info('  Switch with: $invocation');
      return 0;
    }
    if (rest.length > 1 || !flavors.contains(rest.single)) {
      _logger.err(
        'No flavor "${rest.join(' ')}". flavorizr.yaml declares '
        '${flavors.join(', ')}.',
      );
      return 1;
    }

    final flavor = rest.single;
    final source = _envOf(root, flavor);
    if (!source.existsSync()) {
      _logger.err(
        '.env.$flavor is missing. It is not committed: create it with the '
        'keys in .env.example.',
      );
      return 1;
    }
    final env = File(p.join(root, '.env'));
    final isForced = argResults?['force'] == true;
    final lastSwitch = _LastSwitch.of(root);
    if (!isForced && active == flavor && lastSwitch.isCurrent) {
      _logger.success('✅ .env is $flavor, and AppEnv is up to date.');
      return 0;
    }
    final hasUnsavedValues =
        active == null &&
        env.existsSync() &&
        env.readAsStringSync().trim().isNotEmpty &&
        !lastSwitch.wroteEnv;
    if (hasUnsavedValues && !isForced) {
      _logger.err(
        '.env has values that are in no .env.<flavor>, and switching would '
        'lose them. Copy them to the flavor they belong to, or pass --force.',
      );
      return 1;
    }

    env.writeAsBytesSync(source.readAsBytesSync());
    lastSwitch.record();
    final generated = File(
      p.join(root, 'lib', 'config', 'env', 'app_env.g.dart'),
    );
    if (generated.existsSync()) generated.deleteSync();

    final command = ProjectSdk.of(root).dart([
      'run',
      'build_runner',
      'build',
      '--build-filter=lib/config/env/*',
      // build_runner does not track .env and would restore the old values from
      // its cache; an option that is new every time makes envied run again.
      '--define=envied_generator:envied='
          'moarch_run=${DateTime.now().microsecondsSinceEpoch}',
    ]);
    final exitCode = await _runner(
      command.$1,
      command.$2,
      workingDirectory: root,
    );
    // fvm can exit with 0 when the program it ran failed.
    if (exitCode != 0 || !generated.existsSync()) {
      _logger.err(
        '.env is now $flavor, but AppEnv was not regenerated. Fix what is '
        'reported above, then run `${ProjectSdk.display(command)}`.',
      );
      return exitCode == 0 ? 1 : exitCode;
    }
    lastSwitch.record();
    _logger.success('✅ .env is $flavor. Run it: flutter run --flavor $flavor');
    return 0;
  }

  static File _envOf(String root, String flavor) =>
      File(p.join(root, '.env.$flavor'));

  /// The flavor whose values `.env` holds, or null when it matches none.
  static String? _activeFlavor(String root, List<String> flavors) {
    final env = File(p.join(root, '.env'));
    if (!env.existsSync()) return null;
    final current = _normalize(env.readAsStringSync());
    for (final flavor in flavors) {
      final file = _envOf(root, flavor);
      if (file.existsSync() && _normalize(file.readAsStringSync()) == current) {
        return flavor;
      }
    }
    return null;
  }

  static String _normalize(String source) =>
      source.replaceAll('\r\n', '\n').trim();
}

/// What the last switch left on disk, kept in `.dart_tool/` as hashes.
class _LastSwitch {
  _LastSwitch.of(this._root);

  final String _root;

  File get _record => File(p.join(_root, '.dart_tool', 'moarch_env'));

  /// `.env` is still what `moarch env` wrote, so replacing it loses nothing.
  bool get wroteEnv => _recorded.firstOrNull == _hashes.first;

  /// `AppEnv` was generated from the values and the class there are now.
  bool get isCurrent =>
      _generated.existsSync() && _recorded.join('\n') == _hashes.join('\n');

  void record() => _record
    ..createSync(recursive: true)
    ..writeAsStringSync(_hashes.join('\n'));

  File get _generated => _inEnvFolder('app_env.g.dart');

  File _inEnvFolder(String name) =>
      File(p.join(_root, 'lib', 'config', 'env', name));

  List<String> get _recorded =>
      _record.existsSync() ? _record.readAsLinesSync() : const [];

  List<String> get _hashes => [
    for (final file in [
      File(p.join(_root, '.env')),
      _inEnvFolder('app_env.dart'),
      _generated,
    ])
      file.existsSync()
          ? ProjectManifest.hashContent(file.readAsStringSync())
          : 'missing',
  ];
}
