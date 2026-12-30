import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_bloc_command.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/commands/create/create_screen_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/utils/screen_names.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('ScreenNames', () {
    test('names the folder after the screen and the files after both', () {
      final names = ScreenNames(feature: 'OrderItems', screen: 'create');
      expect(names.feature, 'order_items');
      expect(names.folder, 'create');
      expect(names.file, 'order_items_create');
      expect(names.className, 'OrderItemsCreate');
      expect(names.varName, 'orderItemsCreate');
    });

    test('titles the first screen after the feature alone', () {
      expect(ScreenNames(feature: 'orders', screen: 'list').title, 'Orders');
      expect(
        ScreenNames(feature: 'orders', screen: 'create').title,
        'Orders create',
      );
    });

    test('names a bloc without a screen after itself', () {
      final names = ScreenNames.loneBloc(
        feature: 'orders',
        name: 'orderFilter',
        folder: ScreenNames.sharedFolder,
      );
      expect(names.file, 'order_filter');
      expect(names.folder, 'shared');
    });
  });

  for (final stack in ['riverpod', 'bloc']) {
    group('create screen on $stack', () {
      late Directory tempDir;
      late String root;
      late CommandRunner<int> runner;

      String path(String relative) => p.joinAll([root, ...relative.split('/')]);
      String read(String relative) => File(path(relative)).readAsStringSync();
      Future<int?> create(List<String> arguments) =>
          runner.run([...arguments, '--path', path('lib')]);

      setUp(() async {
        tempDir = Directory.systemTemp.createTempSync('moarch_create_screen');
        root = tempDir.path;
        final logger = Logger(level: Level.quiet);
        runner = CommandRunner<int>('moarch', 'test')
          ..addCommand(InitCommand(logger: logger))
          ..addCommand(CreateFeatureCommand(logger: logger))
          ..addCommand(CreateScreenCommand(logger: logger))
          ..addCommand(CreateBlocCommand(logger: logger));
        await runner.run(['init', '--path', root, '--all', '--state', stack]);
        await create(['feature', 'orders', '--all']);
      });

      tearDown(() => tempDir.deleteSync(recursive: true));

      test('writes the folder and routes to it', () async {
        expect(await create(['screen', 'orders', 'create']), 0);

        const folder = 'lib/features/orders/presentation/create';
        final files = [
          'orders_create_state.dart',
          'orders_create_view.dart',
          if (stack == 'riverpod') 'orders_create_notifier.dart',
          if (stack == 'bloc') ...[
            'orders_create_bloc.dart',
            'orders_create_event.dart',
            'orders_create_page.dart',
          ],
        ];
        expect(
          Directory(
            path(folder),
          ).listSync().whereType<File>().map((f) => p.basename(f.path)),
          unorderedEquals(files),
        );

        expect(
          read('lib/config/router/app_routes.dart'),
          contains("ordersCreate = '/orders/create'"),
        );
        expect(
          read('lib/features/orders/presentation/orders_routes.dart'),
          contains('AppRoutes.ordersCreate'),
        );
        if (stack == 'bloc') {
          expect(
            read('lib/config/di/presentation_module.dart'),
            contains('OrdersCreateBloc'),
          );
        }
      });

      test('refuses a missing feature, a taken screen and a taken name, and '
          'writes nothing', () async {
        final routes = read('lib/config/router/app_routes.dart');

        expect(await create(['screen', 'basket', 'list']), 1);
        expect(Directory(path('lib/features/basket')).existsSync(), isFalse);
        expect(await create(['screen', 'orders', 'list']), 1);
        expect(await create(['screen', 'orders', 'shared']), 1);
        expect(await create(['screen', 'orders']), 1);

        expect(read('lib/config/router/app_routes.dart'), routes);
      });

      test('--screen names the first screen of a feature', () async {
        expect(
          await create(['feature', 'basket', '--all', '--screen', 'summary']),
          0,
        );
        expect(
          File(
            path(
              'lib/features/basket/presentation/summary/'
              'basket_summary_view.dart',
            ),
          ).existsSync(),
          isTrue,
        );
        expect(
          Directory(path('lib/features/basket/presentation/list')).existsSync(),
          isFalse,
        );
      });

      if (stack == 'bloc') {
        test('create bloc goes to shared, or to the screen it names', () async {
          const presentation = 'lib/features/orders/presentation';
          expect(await create(['bloc', 'orders', 'order_filter']), 0);
          expect(
            File(
              path('$presentation/shared/order_filter_bloc.dart'),
            ).existsSync(),
            isTrue,
          );

          expect(
            await create(['bloc', 'orders', 'sorting', '--screen', 'list']),
            0,
          );
          expect(
            File(path('$presentation/list/sorting_bloc.dart')).existsSync(),
            isTrue,
          );

          expect(
            await create(['bloc', 'orders', 'totals', '--screen', 'missing']),
            1,
          );
        });
      }
    });
  }
}
