@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_empty_factories_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _ordersModel = '''
import 'package:freezed_annotation/freezed_annotation.dart';

import 'order_status.dart';

part 'orders_model.freezed.dart';
part 'orders_model.g.dart';

@freezed
abstract class OrdersModel with _\$OrdersModel {
  const OrdersModel._();

  const factory OrdersModel({
    required int id,
    required OrderStatus status,
    required Duration preparationTime,
    required Uri receiptUrl,
  }) = _OrdersModel;

  factory OrdersModel.fromJson(Map<String, dynamic> json) =>
      _\$OrdersModelFromJson(json);
}
''';

/// `.empty()` gives a field of a type it does not know `<Type>.empty()`,
/// which is right for a nested model and does not exist on an enum or on
/// `Duration` and `Uri`: the model the command patched stops compiling
/// (`OrderStatus.empty()` is `undefined_method`).
void main() {
  late Directory tempDir;
  late String modelPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('moarch_empty_types');
    final models = p.join(
      tempDir.path,
      'lib',
      'features',
      'orders',
      'data',
      'models',
    );
    modelPath = p.join(models, 'orders_model.dart');
    File(modelPath)
      ..createSync(recursive: true)
      ..writeAsStringSync(_ordersModel);
    File(
      p.join(models, 'order_status.dart'),
    ).writeAsStringSync('enum OrderStatus { pending, paid, shipped }\n');
  });

  tearDown(() async => tempDir.delete(recursive: true));

  test('gives an enum, Duration or Uri field a value that exists, not a '
      '.empty() those types do not have', () async {
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(
        CreateEmptyFactoriesCommand(logger: Logger(level: Level.quiet)),
      );

    expect(
      await runner.run([
        'empty-factories',
        '--path',
        p.join(tempDir.path, 'lib'),
        'orders',
      ]),
      0,
    );

    final model = File(modelPath).readAsStringSync();
    expect(model, contains('factory OrdersModel.empty()'));
    expect(model, isNot(contains('OrderStatus.empty()')));
    expect(model, isNot(contains('Duration.empty()')));
    expect(model, isNot(contains('Uri.empty()')));
  });
}
