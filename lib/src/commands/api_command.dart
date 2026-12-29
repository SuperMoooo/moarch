import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../api/api_client_reader.dart';
import '../templates/core/api_client_templates.dart';
import '../templates/misc/skills_templates.dart';
import '../utils/injector_utils.dart';
import '../utils/package_versions.dart';
import '../utils/process_runner.dart';
import '../utils/project_file.dart';
import '../utils/project_manifest.dart';
import '../utils/pubspec_utils.dart';
import '../utils/scaffold_catalog.dart';

/// `moarch api` — the API client generated from the backend's API spec.
class ApiCommand extends Command<int> {
  /// Creates the api command and its subcommands.
  ApiCommand({required Logger logger, ProcessRunner runner = runInTerminal})
    : _logger = logger {
    addSubcommand(ApiGenerateCommand(logger: logger, runner: runner));
  }

  final Logger _logger;

  @override
  String get name => 'api';

  @override
  String get description =>
      'Work with the API client generated from the API spec.';

  @override
  Future<int> run() async {
    _logger.info(usage);
    return 0;
  }
}

/// `moarch api generate` — (re)builds `lib/core/api/` from the API spec.
///
/// The first run sets the project up: the swagger_parser config, its dev
/// dependency, the `api` target in `build.yaml`, `Api` in the locator, and
/// the agent guide and docs that describe it. Every run then saves the spec
/// (with `--from`), runs swagger_parser and build_runner, and reports the
/// endpoints a feature's datasource does not call yet. Feature files are
/// never touched: they are the developer's once written.
class ApiGenerateCommand extends Command<int> {
  /// Creates the generate command.
  ApiGenerateCommand({required Logger logger, required ProcessRunner runner})
    : _logger = logger,
      _runner = runner {
    argParser
      ..addOption(
        'from',
        abbr: 'f',
        valueHelp: 'path',
        help:
            'The API spec file to build from (download it from the backend '
            'first: FastAPI serves it at /openapi.json). Copied to api/ '
            'first. Without it, the spec already in api/ is used.',
      )
      ..addOption(
        'path',
        abbr: 'p',
        defaultsTo: '.',
        help: 'The project root.',
      );
  }

  final Logger _logger;
  final ProcessRunner _runner;

  /// The oldest Flutter swagger_parser 2 runs on (it needs Dart 3.13).
  static const List<int> minimumFlutter = [3, 47];

  /// The catalog files that describe the API client once it exists, and are
  /// refreshed on setup while nobody has edited them.
  static const List<String> describingSpecs = [
    'analysis-options',
    'build-yaml',
    'agents',
    'claude-settings',
    'networking-doc',
    'workflow-ci',
  ];

  @override
  String get name => 'generate';

  @override
  String get description =>
      'Build the API client in lib/core/api/ from the API spec '
      '(swagger_parser, then build_runner).';

  @override
  String get invocation => 'moarch api generate [--from <path>]';

  @override
  Future<int> run() async {
    final root = p.absolute(argResults?['path'] as String? ?? '.');
    final from = argResults?['from'] as String?;

    if (!File(p.join(root, 'pubspec.yaml')).existsSync()) {
      _logger.err('No pubspec.yaml at $root — is this a Flutter project?');
      return 1;
    }
    final unreadable = _unreadableFilesIn(root);
    if (unreadable.isNotEmpty) {
      _logger.err('Nothing was written: moarch cannot read these files.');
      for (final file in unreadable.all) {
        _logger.err('    ${file.describeIn(root)}');
      }
      return 1;
    }
    final before = ScaffoldContext.detect(root);
    if (!before.hasDio) {
      _logger.err(
        'This project has no Dio client. The API client runs on the '
        "project's Dio, with its interceptors: scaffold with the REST API "
        '(Dio) option.',
      );
      return 1;
    }
    final tooOld = _flutterBelowMinimum(root);
    if (tooOld != null) {
      _logger.err(
        '.fvmrc pins Flutter $tooOld; the API client needs '
        '${minimumFlutter.join('.')} or newer (swagger_parser needs Dart '
        '3.13). Raise the pin first.',
      );
      return 1;
    }

    // 1. The API spec: copied into api/, or the one already there.
    final String specPath;
    try {
      specPath = from != null
          ? _saveSpec(root, from)
          : _existingSpec(root) ?? (throw const _SpecMissing());
    } on _AddressNotAccepted {
      _logger.err(
        '--from takes a file, not an address. Download the spec from the '
        'backend first (for example: curl -o openapi.json '
        '<backend>/openapi.json), then pass that file.',
      );
      return 1;
    } on _SpecMissing {
      _logger.err('No API spec in api/. Pass where to read it: $invocation');
      return 1;
    } on _InvalidSpec catch (e) {
      _logger.err('${e.source} is not an API spec: ${e.reason}');
      return 1;
    } on _SpecNotSaved catch (e) {
      _logger.err('Could not save the API spec to ${e.path}: ${e.cause}');
      return 1;
    } on FileSystemException catch (e) {
      _logger.err('Could not read the API spec from $from: $e');
      return 1;
    }
    // A spec copied with `--from` was checked before it was saved; this
    // covers the one already in api/, which may have been edited since.
    final specError = _validateSpec(
      _readSpec(File(p.join(root, specPath))),
      format: p.extension(specPath) == '.json' ? 'json' : 'yaml',
    );
    if (specError != null) {
      _logger.err('$specPath is not an API spec: $specError');
      return 1;
    }
    _logger.info('  API spec: $specPath');

    // 2. The project: config, packages, locator, and what describes it.
    final firstRun = !before.hasApiClient;
    final pubspecBefore = File(p.join(root, 'pubspec.yaml')).readAsStringSync();
    final todo = <String>[];
    await _setUp(root, specPath, todo);
    final pubspecChanged =
        File(p.join(root, 'pubspec.yaml')).readAsStringSync() != pubspecBefore;
    if (firstRun) {
      _logger.success('  ✓ Set up the API client (swagger_parser.yaml).');
    }

    // 3. The tools, the way the developer would run them.
    final sdk = ProjectSdk.of(root);
    final steps = [
      if (pubspecChanged) sdk.flutter(['pub', 'get']),
      sdk.dart(['run', 'swagger_parser']),
      sdk.dart(['run', 'build_runner', 'build']),
    ];
    for (final step in steps) {
      _logger.info('');
      _logger.info('  \$ ${ProjectSdk.display(step)}');
      final code = await _runner(step.$1, step.$2, workingDirectory: root);
      if (code != 0) {
        _logger.err(
          '`${ProjectSdk.display(step)}` failed (exit code $code). Fix what '
          'it reports, then run `moarch api generate` again.',
        );
        _printTodo(todo);
        return code;
      }
    }

    // 4. What the spec has that the features do not call yet.
    final tags = ApiClientReader.read(root);
    _logger.info('');
    _logger.success(
      '✓ API client generated in ${ApiClientReader.directory}/: '
      '${tags.length} tag(s), '
      '${tags.fold<int>(0, (sum, tag) => sum + tag.operations.length)} '
      'endpoint(s).',
    );
    _reportUncalled(root, tags);
    _printTodo(todo);
    _logger.info('');
    _logger.info(
      'Commit $specPath and ${ApiClientReader.directory}/ together. '
      'New feature on a tag: moarch create feature <name> [--tag <tag>]',
    );
    return 0;
  }

  /// The files that cannot be read among those the run needs before it starts
  /// swagger_parser, found before the first write.
  UnreadableFiles _unreadableFilesIn(String root) {
    final unreadable = UnreadableFiles();
    final context = ScaffoldContext.detect(root, read: unreadable.read);
    final libPath = p.join(root, 'lib');
    final describing = describingSpecs
        .map(ScaffoldCatalog.byName)
        .nonNulls
        .where((spec) => context.hasFile(spec.pathIn(context)));
    for (final path in [
      p.join(root, '.fvmrc'),
      p.join(root, ApiClientTemplates.configPath),
      InjectorUtils.fileFor(libPath),
      InjectorUtils.dataFileFor(libPath),
      for (final spec in describing) context.resolve(spec.pathIn(context)),
    ]) {
      if (File(path).existsSync()) unreadable.read(File(path));
    }
    for (final spec in [
      ...describing,
      if (context.hasAgentSkills)
        ..._apiSkillsToWrite(context, ProjectManifest.load(root)),
    ]) {
      spec.template(context);
    }
    return unreadable;
  }

  /// The pinned Flutter version when it is older than [minimumFlutter],
  /// otherwise `null` (including when there is no readable pin).
  String? _flutterBelowMinimum(String root) {
    final fvmrc = File(p.join(root, '.fvmrc'));
    if (!fvmrc.existsSync()) return null;
    try {
      final pinned = (jsonDecode(fvmrc.readAsStringSync()) as Map)['flutter'];
      final parts = RegExp(r'^(\d+)\.(\d+)').firstMatch('$pinned');
      if (parts == null) return null;
      final major = int.parse(parts.group(1)!);
      final minor = int.parse(parts.group(2)!);
      final older =
          major < minimumFlutter[0] ||
          (major == minimumFlutter[0] && minor < minimumFlutter[1]);
      return older ? '$pinned' : null;
    } on FormatException {
      return null;
    }
  }

  /// Copies the spec file at [from] to `api/`, under the
  /// extension of the format swagger_parser can read it in ([_formatOf]),
  /// and returns its project-relative path. A spec saved earlier in the other format is removed, so the
  /// config never reads a stale one.
  ///
  /// Only a file: moarch makes no network requests, so an address with a
  /// scheme (`http://`, `https://`) is refused before anything is read.
  String _saveSpec(String root, String from) {
    if (_hasScheme.hasMatch(from)) throw const _AddressNotAccepted();
    final content = File(p.absolute(from)).readAsStringSync();
    // Checked before anything is written: a file that is not a spec (the
    // Swagger UI page saved by mistake, a login page) must not replace the
    // spec the project builds from, nor delete the other format's copy.
    final format = _formatOf(content);
    final problem = _validateSpec(content, format: format);
    if (problem != null) throw _InvalidSpec(from, problem);
    final relative = '${ApiClientTemplates.specStem}.$format';
    final other =
        '${ApiClientTemplates.specStem}.${format == 'json' ? 'yaml' : 'json'}';
    final target = File(p.joinAll([root, ...relative.split('/')]));
    target.parent.createSync(recursive: true);
    // Through a temporary file, so a failure part-way never leaves half a
    // spec where a good one was.
    final partial = File('${target.path}.part');
    try {
      partial
        ..writeAsStringSync(content)
        ..renameSync(target.path);
    } on FileSystemException catch (e) {
      // The spec in place is untouched; the half-step must not stay beside it.
      if (partial.existsSync()) partial.deleteSync();
      throw _SpecNotSaved(relative, e);
    }
    _deleteStaleSpec(root, other, saved: relative);
    return relative;
  }

  /// Deletes [stale], the spec saved earlier in the other format, so nobody
  /// reads it by mistake.
  ///
  /// The new spec is already saved, so a file that cannot be deleted (read
  /// only, open in an editor) only earns a warning: the run goes on, and the
  /// config is pointed at [saved].
  void _deleteStaleSpec(String root, String stale, {required String saved}) {
    final file = File(p.joinAll([root, ...stale.split('/')]));
    try {
      if (file.existsSync()) file.deleteSync();
    } on FileSystemException catch (e) {
      _logger.warn(
        'Could not delete the old $stale (${e.osError?.message ?? e.message}). '
        'The API client is built from $saved; delete $stale yourself.',
      );
    }
  }

  /// The project-relative path of the spec already in `api/`, or `null`.
  String? _existingSpec(String root) {
    for (final extension in const ['json', 'yaml']) {
      final relative = '${ApiClientTemplates.specStem}.$extension';
      if (File(p.joinAll([root, ...relative.split('/')])).existsSync()) {
        return relative;
      }
    }
    return null;
  }

  /// The text of the spec at [file], or `null` when it cannot be read as
  /// UTF-8 (a UTF-16 file saved by a Windows editor, say).
  String? _readSpec(File file) {
    try {
      return file.readAsStringSync();
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// The format swagger_parser will read [content] in: `json` when it is
  /// strict JSON, `yaml` otherwise.
  ///
  /// swagger_parser picks its parser by the file's extension: `jsonDecode`
  /// for `.json`, a YAML parser for `.yaml`. YAML also accepts what JSON
  /// refuses (a trailing comma, flow-style YAML that starts with `{`), so a
  /// spec only YAML reads is saved as `.yaml`, where it still builds.
  static String _formatOf(String content) {
    try {
      jsonDecode(content);
      return 'json';
    } on FormatException {
      return 'yaml';
    }
  }

  /// Why [content] is not an OpenAPI or Swagger document swagger_parser can
  /// read in [format] (`json` or `yaml`), or `null` when it is. A `null`
  /// [content] is a file that could not be read.
  String? _validateSpec(String? content, {required String format}) {
    if (content == null) return 'it cannot be read as UTF-8 text';
    try {
      final Object? document = format == 'json'
          ? jsonDecode(content)
          : loadYaml(content);
      if (document is! Map) return 'it is not a JSON or YAML object';
      if (!document.containsKey('openapi') &&
          !document.containsKey('swagger')) {
        return 'it has no `openapi` or `swagger` version field';
      }
      if (_isNestedTooDeeply(document)) return _nestedTooDeeply;
      return null;
    } on YamlException catch (e) {
      return e.message;
    } on FormatException catch (e) {
      return 'it is not valid JSON: ${e.message}';
    } on StackOverflowError {
      // The YAML parser recurses once per level, and may give up first.
      return _nestedTooDeeply;
    }
  }

  static const _nestedTooDeeply = 'it is nested too deeply to read';

  /// Far beyond any real spec; swagger_parser itself stops at 128 levels.
  static const _deepestNesting = 1000;

  /// Whether [document] has more than [_deepestNesting] levels.
  ///
  /// Walks level by level, visiting a node YAML aliases share once per level,
  /// so neither depth nor aliases can exhaust the walk.
  static bool _isNestedTooDeeply(Object document) {
    var level = Set<Object>.identity()..add(document);
    for (var depth = 0; level.isNotEmpty; depth++) {
      if (depth > _deepestNesting) return true;
      final next = Set<Object>.identity();
      for (final node in level) {
        final children = switch (node) {
          Map() => node.values,
          List() => node,
          _ => const <Object?>[],
        };
        for (final child in children) {
          if (child is Map || child is List) next.add(child as Object);
        }
      }
      level = next;
    }
    return false;
  }

  /// Everything the project needs before swagger_parser can run, done so a
  /// second run changes nothing.
  Future<void> _setUp(String root, String specPath, List<String> todo) async {
    final manifest = ProjectManifest.loadOrCreate(root);

    // The config: written once, and kept pointing at the spec's format.
    final config = File(p.join(root, ApiClientTemplates.configPath));
    if (!config.existsSync()) {
      final content = ApiClientTemplates.swaggerParserYaml(specPath: specPath);
      config.writeAsStringSync(content);
      manifest.record(root, config.path, content);
    } else {
      final current = config.readAsStringSync();
      // Anchored to the start of a line, so a commented-out
      // `# schema_path:` above the real key is left alone.
      final repointed = current.replaceFirstMapped(
        RegExp(r'^(\s*)schema_path:.*$', multiLine: true),
        (match) => '${match[1]}schema_path: $specPath',
      );
      if (repointed != current) config.writeAsStringSync(repointed);
    }

    await PubspecUtils.ensureDependencies(
      root,
      // What the generated client imports, and what generates it. A package
      // the project already has keeps its constraint.
      dependencies: [
        for (final package in const [
          'dio',
          'freezed_annotation',
          'json_annotation',
        ])
          PackageVersions.entry(package),
      ],
      devDependencies: [
        for (final package in const [
          'swagger_parser',
          'build_runner',
          'freezed',
          'json_serializable',
        ])
          PackageVersions.entry(package),
      ],
    );

    final libPath = p.join(root, 'lib');
    final registered = await InjectorUtils.register(
      libPath,
      className: 'Api',
      registrations: InjectorUtils.registrationsForApiClient(
        registration: ApiClientTemplates.rootRegistration,
        apiImport: ApiClientTemplates.diImport,
      ),
    );
    final diSource = [
      InjectorUtils.fileFor(libPath),
      InjectorUtils.dataFileFor(libPath),
    ].where((path) => File(path).existsSync()).map(File.new);
    final isRegistered = diSource.any(
      (file) => file.readAsStringSync().contains('registerLazySingleton<Api>'),
    );
    if (!registered.complete && !isRegistered) {
      todo.add(
        '${registered.describeTargets}: register the API client above '
        '`${InjectorUtils.anchor}` — '
        '${ApiClientTemplates.rootRegistration.trim()}',
      );
    }

    // Read again: swagger_parser.yaml now exists, so the templates below
    // render their API client variants.
    final context = ScaffoldContext.detect(root);
    for (final slug in describingSpecs) {
      final spec = ScaffoldCatalog.byName(slug);
      if (spec != null) _refresh(root, context, manifest, spec, todo);
    }
    if (context.hasAgentSkills) {
      _writeApiSkill(root, context, manifest);
    }
    if (!await manifest.save(root)) {
      _logger.warn(ProjectManifest.unrecordedWarning(root));
    }
  }

  /// Rewrites [spec]'s file with what the template gives now, if nobody has
  /// edited it since moarch wrote it; otherwise adds the `update` command
  /// that shows the change to [todo]. A file the project does not have is
  /// left out, as `update` would.
  void _refresh(
    String root,
    ScaffoldContext context,
    ProjectManifest manifest,
    ScaffoldSpec spec,
    List<String> todo,
  ) {
    final file = File(context.resolve(spec.pathIn(context)));
    if (!file.existsSync()) return;
    final current = file.readAsStringSync();
    final next = spec.template(context);
    if (_normalize(current) == _normalize(next)) return;
    final recorded = manifest.recordedHash(root, file.path);
    if (recorded != null && recorded == ProjectManifest.hashContent(current)) {
      file.writeAsStringSync(next);
      manifest.record(root, file.path, next);
      return;
    }
    todo.add(
      '${spec.pathIn(context)} was edited: `moarch update ${spec.name} '
      '--diff` shows what the API client adds to it.',
    );
  }

  /// Writes the `moarch-api` skill beside the project's other skills.
  void _writeApiSkill(
    String root,
    ScaffoldContext context,
    ProjectManifest manifest,
  ) {
    for (final spec in _apiSkillsToWrite(context, manifest)) {
      final file = File(context.resolve(spec.pathIn(context)));
      final content = spec.template(context);
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(content);
      manifest.record(root, file.path, content);
    }
  }

  /// The `moarch-api` skill's files, without the ones the project has or the
  /// [manifest] says were written once and deleted since.
  static List<ScaffoldSpec> _apiSkillsToWrite(
    ScaffoldContext context,
    ProjectManifest? manifest,
  ) =>
      [
        for (final skill in SkillsTemplates.all.where(
          (s) => s.apiClientOnly,
        )) ...[
          ScaffoldCatalog.byName('skill-${skill.slug}'),
          ScaffoldCatalog.byName('claude-skill-${skill.slug}'),
        ],
      ].nonNulls.where((spec) {
        final relative = spec.pathIn(context);
        return !context.hasFile(relative) && manifest?.files[relative] == null;
      }).toList();

  /// Lists, per feature on the API client, the endpoints of its tag that
  /// its remote datasource does not call.
  void _reportUncalled(String root, List<ApiTag> tags) {
    final byClass = {for (final tag in tags) tag.clientClass: tag};
    final features = Directory(p.join(root, 'lib', 'features'));
    if (!features.existsSync()) return;
    final clientField = RegExp(r'final\s+(\w+Client)\s+_client\s*;');

    final unreadable = UnreadableFiles();
    var reported = false;
    for (final file in features.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('_remote_datasource.dart')) continue;
      final source = unreadable.read(file);
      final tag = byClass[clientField.firstMatch(source)?.group(1)];
      if (tag == null) continue;
      final uncalled = [
        for (final operation in tag.operations)
          if (!RegExp(
            '_client\\s*\\.\\s*${operation.name}\\s*\\(',
          ).hasMatch(source))
            operation,
      ];
      if (uncalled.isEmpty) continue;
      if (!reported) {
        _logger.info('');
        _logger.info('  Endpoints the features do not call yet:');
        reported = true;
      }
      _logger.info(
        '    ${p.relative(file.path, from: root).replaceAll(r'\', '/')}',
      );
      for (final operation in uncalled) {
        _logger.info(
          '      ${operation.httpMethod.padRight(6)} ${operation.name}',
        );
      }
    }
    for (final file in unreadable.all) {
      _logger.warn('  Not checked: ${file.describeIn(root)}');
    }
  }

  void _printTodo(List<String> todo) {
    if (todo.isEmpty) return;
    _logger.info('');
    _logger.warn('Left for you, since these files were edited:');
    for (final step in todo) {
      _logger.info('  • $step');
    }
  }

  static String _normalize(String source) => source.replaceAll('\r\n', '\n');
}

/// An address (`https://…`) given to `--from`, which takes only a file.
class _AddressNotAccepted implements Exception {
  const _AddressNotAccepted();
}

/// An address with a scheme, `http://…`: what `--from` refuses. A Windows
/// path (`C:\api\openapi.json`) has no `//` after its drive letter.
final _hasScheme = RegExp(r'^[A-Za-z][A-Za-z0-9+.\-]*://');

/// No `--from`, and no spec in `api/` to fall back on.
class _SpecMissing implements Exception {
  const _SpecMissing();
}

/// Thrown when a spec that was read and checked cannot be written to `api/`
/// (a read-only file, a folder in the way).
class _SpecNotSaved implements Exception {
  const _SpecNotSaved(this.path, this.cause);

  /// The project-relative path it was being saved to.
  final String path;

  /// What the file system said.
  final FileSystemException cause;
}

/// A spec that was read but is not an OpenAPI or Swagger document.
class _InvalidSpec implements Exception {
  const _InvalidSpec(this.source, this.reason);

  /// Where it came from: the path given to `--from`.
  final String source;

  /// What is wrong with it.
  final String reason;
}
