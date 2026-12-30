import 'dart:io';

import 'package:path/path.dart' as p;

/// Adds rules to a project's `.gitignore`.
abstract final class GitignoreUtils {
  static const String _heading = '# Secrets & generated files (moarch)';

  /// The file for [projectRoot].
  static File fileIn(String projectRoot) =>
      File(p.join(projectRoot, '.gitignore'));

  /// A new `.gitignore` holding [rules].
  static String render(List<String> rules) =>
      '$_heading\n${rules.join('\n')}\n';

  /// Appends the [rules] [projectRoot]'s `.gitignore` does not have, creating
  /// the file when there is none. Returns the rules it added.
  static Future<List<String>> ensureRules(
    String projectRoot,
    List<String> rules,
  ) async {
    final file = fileIn(projectRoot);
    if (!file.existsSync()) {
      await file.writeAsString(render(rules));
      return rules;
    }
    final current = await file.readAsString();
    final existing = current.split('\n').map((line) => line.trim()).toSet();
    final missing = rules.where((rule) => !existing.contains(rule)).toList();
    if (missing.isEmpty) return const [];
    await file.writeAsString('${current.trimRight()}\n\n${render(missing)}');
    return missing;
  }
}
