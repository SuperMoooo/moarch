import 'dart:io';

import 'package:moarch/src/utils/project_inspector.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _gradle = '''
android {
    namespace = "dev.example.demo"
    compileSdk = flutter.compileSdkVersion
}
''';

void main() {
  group('doctor platform checks', () {
    late Directory tempDir;
    late String root;

    Future<void> write(String relative, String content) async {
      final file = File(p.joinAll([root, ...p.posix.split(relative)]));
      await file.create(recursive: true);
      await file.writeAsString(content);
    }

    String read(String relative) =>
        File(p.joinAll([root, ...p.posix.split(relative)])).readAsStringSync();

    Future<List<Diagnostic>> findings(String needle) async =>
        (await ProjectInspector.inspect(
          root,
        )).where((d) => d.message.contains(needle)).toList();

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('moarch_lifecycle');
      root = tempDir.path;
    });

    tearDown(() => tempDir.delete(recursive: true));

    test('floors compileSdk once a plugin needs API 37', () async {
      await write('android/app/build.gradle.kts', _gradle);
      await write('pubspec.yaml', 'name: demo\ndependencies:\n  dio: ^5.0.0\n');
      expect(await findings('compiles against the Flutter default'), isEmpty);

      await write(
        'pubspec.yaml',
        'name: demo\ndependencies:\n  permission_handler: ^13.0.2\n',
      );
      final found = await findings('compiles against the Flutter default');
      expect(found, hasLength(1));
      await found.single.fix!();
      expect(
        read('android/app/build.gradle.kts'),
        contains('compileSdk = maxOf(flutter.compileSdkVersion, 37)'),
      );
      expect(await findings('compiles against the Flutter default'), isEmpty);
    });

    test('copies .env.example when .env is missing', () async {
      await write('.env.example', 'BASE_URL=\n');

      final found = await findings('.env is missing');
      expect(found, hasLength(1));
      expect(found.single.hint, contains('.env.example'));
      await found.single.fix!();
      expect(read('.env'), 'BASE_URL=\n');
      expect(await findings('.env is missing'), isEmpty);
    });
  });
}
