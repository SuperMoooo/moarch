import 'dart:io';

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'commands/api_command.dart';
import 'commands/create_command.dart';
import 'commands/doctor_command.dart';
import 'commands/env_command.dart';
import 'commands/init_command.dart';
import 'commands/l10n_command.dart';
import 'commands/package_name_command.dart';
import 'commands/release_command.dart';
import 'commands/update_command.dart';
import 'utils/project_manifest.dart';
import 'utils/support_window.dart';
import 'version.dart';

/// Runs the CLI entry point and command parsing.
class MoarchRunner {
  /// Creates the CLI runner used to parse and execute subcommands. Tests pass
  /// their own [logger].
  MoarchRunner({Logger? logger}) : this._(logger ?? Logger());

  MoarchRunner._(this._logger)
    : _runner = CommandRunner<int>(
        'moarch',
        '🧱 moarch — Flutter scaffold CLI with Clean Architecture, '
            'Riverpod or flutter_bloc',
      ) {
    _runner
      ..addCommand(InitCommand(logger: _logger))
      ..addCommand(CreateCommand(logger: _logger))
      ..addCommand(UpdateCommand(logger: _logger))
      ..addCommand(DoctorCommand(logger: _logger))
      ..addCommand(ReleaseCommand(logger: _logger))
      ..addCommand(PackageNameCommand(logger: _logger))
      ..addCommand(L10nCommand(logger: _logger))
      ..addCommand(ApiCommand(logger: _logger))
      ..addCommand(EnvCommand(logger: _logger));

    _runner.argParser
      ..addFlag(
        'version',
        abbr: 'v',
        negatable: false,
        help: 'Print the current version.',
      )
      ..addFlag(
        'verbose',
        negatable: false,
        help: 'Print stack traces on unexpected errors.',
      );
  }

  final Logger _logger;
  final CommandRunner<int> _runner;

  /// Executes the CLI command for the provided arguments.
  Future<int> run(List<String> args) async {
    final verbose = args.contains('--verbose');

    try {
      final argResults = _runner.parse(args);

      if (argResults['version'] == true) {
        _logger.info('moarch v$packageVersion');
        return 0;
      }

      final projectRoot = _projectToWriteInto(argResults);
      if (projectRoot != null &&
          (_isNotAProject(projectRoot) || _isProjectTooOld(projectRoot))) {
        return 1;
      }

      return await _runner.runCommand(argResults) ?? 0;
    } on UsageException catch (e) {
      _logger.err(e.message);
      _logger.info(e.usage);
      return 1;
    } catch (e, stackTrace) {
      final explanation = explain(e);
      _logger.err(explanation ?? 'Unexpected error: $e');
      if (verbose) {
        _logger.err(stackTrace.toString());
      } else if (explanation == null) {
        _logger.info('Run with --verbose for a stack trace.');
      }
      return 1;
    }
  }

  /// The commands that write today's templates into an existing project.
  static const _templateCommands = {'create', 'update', 'api'};

  /// What went wrong and what to do about it, for an [error] a command let
  /// through, or null when it is not one moarch knows.
  static String? explain(Object error) => switch (error) {
    FileSystemException(:final path, osError: null, :final message) =>
      'Could not read ${path ?? 'a project file'} ($message). Save it as '
          'UTF-8 text and run again.',
    FileSystemException(:final path, :final osError?) =>
      'Could not access ${path ?? 'a project file'}: ${osError.message}.',
    StdinException() =>
      'This command has a question to ask and there is no terminal to answer '
          'in. Pass --all or --yes (see --help) to run it without questions.',
    ProcessException(:final executable, :final message) =>
      'Could not run $executable ($message). Check that it is installed and '
          'on your PATH.',
    YamlException(:final message, :final span) =>
      'Invalid YAML${span == null ? '' : ' at line ${span.start.line + 1}'}: '
          '$message',
    _ => null,
  };

  /// The root of the project a [_templateCommands] run writes into, or null
  /// when the run only prints or takes no path.
  String? _projectToWriteInto(ArgResults argResults) {
    if (!_templateCommands.contains(argResults.command?.name)) return null;

    var command = argResults.command!;
    while (command.command != null) {
      command = command.command!;
    }
    final onlyPrints = const [
      'help',
      'list',
    ].any((flag) => command.options.contains(flag) && command.flag(flag));
    if (onlyPrints || !command.options.contains('path')) return null;

    // Some of them take the project's lib/ instead of its root.
    final path = p.normalize(p.absolute(command.option('path')!));
    return p.basename(path) == 'lib' ? p.dirname(path) : path;
  }

  bool _isNotAProject(String projectRoot) {
    final hasProjectFile = const [
      'pubspec.yaml',
      ProjectManifest.fileName,
    ].any((name) => File(p.join(projectRoot, name)).existsSync());
    if (hasProjectFile) return false;
    _logger.err('No pubspec.yaml at $projectRoot — is this a Flutter project?');
    _logger.info('Run moarch from the project root, or pass --path.');
    return true;
  }

  /// Refuses a project older than the support window, whose files the new
  /// ones would not compile against.
  bool _isProjectTooOld(String projectRoot) {
    final version = SupportWindow.tooOldVersionOf(projectRoot);
    if (version == null) return false;

    _logger.err(
      'This project was scaffolded by moarch $version, and this one writes '
      'into projects from $supportedSince on.',
    );
    _logger.info(SupportWindow.adviceFor(version));
    return true;
  }
}
