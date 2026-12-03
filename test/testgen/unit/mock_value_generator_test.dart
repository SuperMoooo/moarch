import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:moarch/src/testgen/unit/utils/mock_value_generator.dart';
import 'package:test/test.dart';

void main() {
  group('MockValueGenerator.extractCustomType', () {
    test('unwraps Future and List down to the class to import', () {
      expect(
        MockValueGenerator.extractCustomType('Future<UserEntity>'),
        'UserEntity',
      );
      expect(
        MockValueGenerator.extractCustomType('Future<List<OrdersModel>>'),
        'OrdersModel',
      );
      expect(
        MockValueGenerator.extractCustomType('OrdersModel'),
        'OrdersModel',
      );
    });

    test('needs no import for primitives, void and nullable types', () {
      expect(MockValueGenerator.extractCustomType('Future<void>'), isNull);
      expect(MockValueGenerator.extractCustomType('Future<String>'), isNull);
      expect(MockValueGenerator.extractCustomType('Future<String?>'), isNull);
      expect(MockValueGenerator.extractCustomType('UserEntity?'), isNull);
    });

    // An offline-first repository's `watchAll()` returns this; it used to
    // come back whole and become `import '.../stream<list<orders_model>>.dart'`.
    test(
      'needs no import for a Stream, which is stubbed as Stream.empty()',
      () {
        expect(
          MockValueGenerator.extractCustomType('Stream<List<OrdersModel>>'),
          isNull,
        );
        expect(
          MockValueGenerator.extractCustomType('Stream<OrdersModel>'),
          isNull,
        );
      },
    );

    test('never returns a type that cannot be a file name', () {
      expect(
        MockValueGenerator.extractCustomType('Future<Either<Failure, User>>'),
        isNull,
      );
      expect(
        MockValueGenerator.extractCustomType('Future<(int, String)>'),
        isNull,
      );
    });
  });

  group('values for types that are not classes', () {
    List<String> parseErrors(String value) => parseString(
      content: 'final x = $value;',
      throwIfDiagnostics: false,
    ).errors.map((error) => error.message).toList();

    test('a positional record is built field by field', () {
      expect(MockValueGenerator.forType('(int, String)'), "(0, '')");
      expect(MockValueGenerator.forType('(int,)'), '(0,)');
    });

    test('a named record is built field by field', () {
      expect(
        MockValueGenerator.forType('({int a, List<String> b})'),
        '(a: 0, b: const [])',
      );
    });

    test('a record as a stub return value parses', () {
      expect(
        parseErrors(MockValueGenerator.forReturnType('(int, Order)')),
        isEmpty,
      );
      expect(
        MockValueGenerator.forReturnType('Future<({int id, bool ok})>'),
        '(id: 0, ok: true)',
      );
    });

    test('a type parameter parses instead of calling a constructor on it', () {
      expect(parseErrors(MockValueGenerator.forType('T')), isEmpty);
      expect(
        parseErrors(MockValueGenerator.forReturnType('Future<T>')),
        isEmpty,
      );
    });
  });
}
