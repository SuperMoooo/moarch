import 'package:moarch/src/utils/dart_source.dart';
import 'package:test/test.dart';

void main() {
  group('DartSource.addImports', () {
    test('separates a relative import from the package imports above it', () {
      const source = "import 'package:get_it/get_it.dart';\n\nvoid main() {}\n";

      final patched = DartSource.addImports(source, [
        "import '../../features/orders/orders.dart';",
      ]);

      expect(
        patched,
        "import 'package:get_it/get_it.dart';\n"
        '\n'
        "import '../../features/orders/orders.dart';\n"
        '\n'
        'void main() {}\n',
      );
    });

    test('keeps an import of the same kind next to the last one', () {
      const source = "import 'injector.dart';\n\nvoid main() {}\n";

      final patched = DartSource.addImports(source, ["import 'orders.dart';"]);

      expect(
        patched,
        startsWith("import 'injector.dart';\nimport 'orders.dart';\n\n"),
      );
    });

    test("leaves the developer's own imports as they were", () {
      const source =
          "import 'dart:io';\nimport 'package:a/a.dart';\n\nvoid main() {}\n";

      final patched = DartSource.addImports(source, ["import 'b.dart';"]);

      expect(
        patched,
        startsWith(
          "import 'dart:io';\nimport 'package:a/a.dart';\n\nimport 'b.dart';\n",
        ),
      );
    });
  });
}
