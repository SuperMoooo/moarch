import 'dart:io';

import 'package:test/test.dart';

/// What `dart pub publish` leaves out of the package. Once `.pubignore`
/// exists, pub stops reading `.gitignore` in the same folder
/// (https://dart.dev/tools/pub/publishing#what-files-are-published), so a
/// rule added to `.gitignore` alone would quietly ship that file.
void main() {
  List<String> rulesIn(String fileName) => File(fileName)
      .readAsLinesSync()
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty && !line.startsWith('#'))
      .toList();

  test('.pubignore leaves out the top-level docs folder only', () {
    expect(rulesIn('.pubignore'), contains('/docs/'));
    expect(rulesIn('.pubignore'), isNot(contains('docs/')));
  });

  test('.pubignore repeats every .gitignore rule', () {
    final gitIgnored = rulesIn('.gitignore');
    final pubIgnored = rulesIn('.pubignore');
    expect(gitIgnored, isNotEmpty);
    final missing = gitIgnored.where((rule) => !pubIgnored.contains(rule));
    expect(
      missing,
      isEmpty,
      reason: '.pubignore must repeat every .gitignore rule',
    );
  });
}
