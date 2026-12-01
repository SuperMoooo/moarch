import 'dart:io';

import 'package:path/path.dart' as p;

/// The API spec the fixture client was generated from: an `orders` tag
/// (list, create, get by id) and a `users` tag (`readMe`).
final String fixtureSpecPath = p.join('test', 'fixtures', 'openapi.json');

/// Copies the API client swagger_parser 2.4.0 generated from
/// [fixtureSpecPath] into [projectRoot]'s `lib/core/api/`, as
/// `moarch api generate` would leave it.
///
/// Kept as `.dart.txt` in the repo: the client imports models the fixture
/// leaves out, and only its clients and `api.dart` are read.
void writeGeneratedApiClient(String projectRoot) {
  final source = Directory(p.join('test', 'fixtures', 'api_client'));
  for (final file in source.listSync(recursive: true).whereType<File>()) {
    final relative = p.relative(file.path, from: source.path);
    final target = File(
      p.join(
        projectRoot,
        'lib',
        'core',
        'api',
        relative.substring(0, relative.length - '.txt'.length),
      ),
    );
    target.parent.createSync(recursive: true);
    target.writeAsStringSync(file.readAsStringSync());
  }
}
