import 'dart:io';

/// Runs [executable] with [arguments] in [workingDirectory] and returns its
/// exit code.
///
/// A type rather than a call to `Process.start`, so a command that runs other
/// programs can be tested without them: the tests pass one that records what
/// it was asked to run.
typedef ProcessRunner =
    Future<int> Function(
      String executable,
      List<String> arguments, {
      required String workingDirectory,
    });

/// The [ProcessRunner] the CLI uses: the program's output goes straight to
/// the terminal, as it would if the developer had typed the command.
Future<int> runInTerminal(
  String executable,
  List<String> arguments, {
  required String workingDirectory,
}) async {
  final process = await Process.start(
    executable,
    arguments,
    workingDirectory: workingDirectory,
    mode: ProcessStartMode.inheritStdio,
    // `fvm` and `flutter` are batch files on Windows, which only a shell
    // can start.
    runInShell: Platform.isWindows,
    environment: windowsShellEnvironment,
  );
  return process.exitCode;
}

/// Makes `cmd` find a program on the PATH only. It looks in the current folder
/// first, so a `dart.bat` inside a cloned project would run in its place.
const windowsShellEnvironment = {'NoDefaultCurrentDirectoryInExePath': '1'};

/// How a project runs Dart and Flutter: through FVM when it pins an SDK in
/// `.fvmrc`, so the tools are the pinned SDK's, and straight from `PATH`
/// otherwise.
class ProjectSdk {
  /// Reads [projectRoot]'s `.fvmrc`.
  factory ProjectSdk.of(String projectRoot) =>
      ProjectSdk._(useFvm: File('$projectRoot/.fvmrc').existsSync());

  const ProjectSdk._({required this.useFvm});

  /// Whether commands go through `fvm`.
  final bool useFvm;

  /// `dart <arguments>`, as executable and arguments.
  (String, List<String>) dart(List<String> arguments) =>
      useFvm ? ('fvm', ['dart', ...arguments]) : ('dart', arguments);

  /// `flutter <arguments>`, as executable and arguments.
  (String, List<String>) flutter(List<String> arguments) =>
      useFvm ? ('fvm', ['flutter', ...arguments]) : ('flutter', arguments);

  /// [command] as the developer would type it.
  static String display((String, List<String>) command) =>
      [command.$1, ...command.$2].join(' ');
}
