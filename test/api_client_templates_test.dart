import 'dart:io';

import 'package:moarch/src/api/api_client_reader.dart';
import 'package:moarch/src/templates/core/api_client_templates.dart';
import 'package:moarch/src/templates/misc/agents_templates.dart';
import 'package:moarch/src/templates/misc/dev_templates.dart';
import 'package:moarch/src/templates/misc/project_docs_templates.dart';
import 'package:moarch/src/templates/misc/skills_templates.dart';
import 'package:moarch/src/templates/misc/workflow_templates.dart';
import 'package:moarch/src/templates/stack_templates.dart';
import 'package:moarch/src/utils/injector_utils.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'support/api_client_fixture.dart';

void main() {
  late Directory project;
  late List<ApiTag> tags;

  setUpAll(() {
    project = Directory.systemTemp.createTempSync('moarch_api_client');
    writeGeneratedApiClient(project.path);
    tags = ApiClientReader.read(project.path);
  });

  tearDownAll(() => project.deleteSync(recursive: true));

  ApiTag tag(String name) => ApiClientReader.find(tags, name)!;

  group('ApiClientReader', () {
    test('reads one tag per client the root Api holds, in its order', () {
      expect(tags.map((tag) => (tag.getter, tag.clientClass)), [
        ('orders', 'OrdersClient'),
        ('users', 'UsersClient'),
      ]);
    });

    test('reads each endpoint with its verb, its model types and its own '
        'parameters', () {
      final operations = {
        for (final op in tag('orders').operations) op.name: op,
      };
      expect(operations.keys, ['listOrders', 'createOrder', 'getOrder']);
      expect(operations['createOrder']!.httpMethod, 'POST');
      expect(operations['getOrder']!.returnType, 'Future<Order>');
      expect(operations['getOrder']!.parameters.map((p) => p.declaration), [
        'required int orderId',
      ]);
      // Dio's own parameters stay in the client.
      expect(operations['listOrders']!.parameters.map((p) => p.name), [
        'pageSize',
      ]);
    });

    test('picks the first argument-free GET that answers with a list', () {
      expect(tag('orders').listOperation?.name, 'listOrders');
      expect(tag('orders').listOperation?.listElementType, 'Order');
      expect(tag('users').listOperation, isNull);
    });

    test('matches a tag by feature name, tag or class', () {
      expect(ApiClientReader.find(tags, 'orders')?.getter, 'orders');
      expect(ApiClientReader.find(tags, 'Orders')?.getter, 'orders');
      expect(ApiClientReader.find(tags, 'payments'), isNull);
    });

    test('reads nothing before the client is generated', () {
      final empty = Directory.systemTemp.createTempSync('moarch_no_api');
      addTearDown(() => empty.deleteSync(recursive: true));
      expect(ApiClientReader.read(empty.path), isEmpty);
    });
  });

  group('the remote datasource over a tag', () {
    late String source;
    setUpAll(
      () => source = ApiClientTemplates.remoteDatasource(
        'orders',
        'Orders',
        tag('orders'),
      ),
    );

    test('holds the tag client and wraps every endpoint in safeApiCall', () {
      expect(source, contains('final OrdersClient _client;'));
      expect(source, contains("import '../../../../core/api/api.dart';"));
      for (final name in ['listOrders', 'createOrder', 'getOrder']) {
        expect(source, contains('_client.$name('));
      }
      expect(
        source,
        contains(
          'return safeApiCall(apiCall: () => _client.getOrder(orderId: orderId));',
        ),
      );
      expect(
        source,
        contains('Future<Order> getOrder({required int orderId})'),
      );
    });

    test('is what dart format writes', () {
      expect(
        source,
        contains('Future<List<Order>> listOrders({int? pageSize}) {'),
      );
      expect(source, isNot(contains('models.')));
    });

    test('is the same on both stacks', () {
      for (final stack in StateManagement.values) {
        expect(
          StackTemplates(stack).featureRemoteDatasource(
            'orders',
            'Orders',
            'orders',
            apiTag: tag('orders'),
          ),
          source,
        );
      }
    });
  });

  group('the repository over a tag', () {
    test('wires fetchAll() to the list endpoint, typed by its API model', () {
      final source = ApiClientTemplates.repository(
        'orders',
        'Orders',
        tag('orders'),
        hasLocal: false,
      );
      expect(source, contains('Future<List<Order>> fetchAll() {'));
      expect(source, contains('return _remote.listOrders();'));
      expect(source, isNot(contains('data/models')));
    });

    test('leaves fetchAll() to fill in when the tag has no list endpoint', () {
      final source = ApiClientTemplates.repository(
        'profile',
        'Profile',
        tag('users'),
        hasLocal: true,
      );
      expect(source, contains('Future<void> fetchAll() async {'));
      expect(source, contains('// ignore: unused_field'));
      expect(source, contains('final ProfileLocalDataSource _local;'));
      expect(source, isNot(contains('core/api/api.dart')));
    });
  });

  test('the datasource registration takes the tag client from Api', () {
    final registrations = InjectorUtils.registrationsFor(
      featureName: 'orders',
      className: 'Orders',
      hasRemote: true,
      hasLocal: false,
      hasRepository: true,
      hasBloc: false,
      useFirestore: false,
      apiClientGetter: 'orders',
    );
    expect(
      registrations.data,
      contains('OrdersRemoteDataSource(getIt<Api>().orders)'),
    );
    expect(registrations.dataImports, contains(ApiClientTemplates.diImport));
    expect(
      registrations.dataImports,
      isNot(contains("import 'package:dio/dio.dart';")),
    );
  });

  test('swagger_parser.yaml reads the spec and writes Dio and freezed', () {
    final config =
        loadYaml(
              ApiClientTemplates.swaggerParserYaml(
                specPath: 'api/openapi.json',
              ),
            )
            as YamlMap;
    final options = config['swagger_parser'] as YamlMap;
    expect(options['schema_path'], 'api/openapi.json');
    expect(options['output_directory'], 'lib/core/api');
    expect((options['generation'] as YamlMap)['http_client'], 'dio');
    expect((options['generation'] as YamlMap)['serializer'], 'freezed');
    // Names come from the verb and path, not the backend's operationIds.
    expect(
      (options['generation'] as YamlMap)['use_path_for_method_names'],
      isTrue,
    );
  });

  group('build.yaml', () {
    test('builds the API client without the snake_case renaming', () {
      final config =
          loadYaml(DevTemplates.buildYaml(withApiClient: true)) as YamlMap;
      final targets = config['targets'] as YamlMap;
      final app = targets[r'$default'] as YamlMap;
      expect((app['sources'] as YamlMap)['exclude'], ['lib/core/api/**']);
      expect(app['dependencies'], [':api']);
      final api = targets['api'] as YamlMap;
      expect(api['sources'], ['lib/core/api/**']);
      final options =
          ((api['builders'] as YamlMap)['json_serializable']
                  as YamlMap)['options']
              as YamlMap;
      expect(options.containsKey('field_rename'), isFalse);
      expect(options['explicit_to_json'], isTrue);
    });

    test('keeps drift beside the API client', () {
      final config =
          loadYaml(DevTemplates.buildYaml(withDrift: true, withApiClient: true))
              as YamlMap;
      final builders =
          ((config['targets'] as YamlMap)[r'$default'] as YamlMap)['builders']
              as YamlMap;
      expect(builders.containsKey('drift_dev'), isTrue);
    });

    test('is unchanged without it', () {
      expect(DevTemplates.buildYaml(), isNot(contains('lib/core/api')));
    });
  });

  test('the analyzer leaves the generated client out, and only it', () {
    final excluded =
        ((loadYaml(DevTemplates.analysisOptions(withApiClient: true))
                    as YamlMap)['analyzer']
                as YamlMap)['exclude']
            as YamlList;
    expect(excluded, contains('lib/core/api/**'));
    expect(DevTemplates.analysisOptions(), isNot(contains('lib/core/api')));
  });

  test('CI checks the client against the spec only when there is one', () {
    expect(
      WorkflowTemplates.unifiedWorkflow(withApiClient: true),
      contains('run: dart run swagger_parser --check'),
    );
    final without = WorkflowTemplates.unifiedWorkflow();
    expect(without, isNot(contains('swagger_parser')));
    expect(without, isNot(contains('{{api_client_check}}')));
  });

  test('Claude Code may not edit the client', () {
    expect(
      SkillsTemplates.claudeSettings(bloc: false, withApiClient: true),
      contains('"Edit(./lib/core/api/**)"'),
    );
    expect(
      SkillsTemplates.claudeSettings(bloc: false),
      isNot(contains('lib/core/api')),
    );
  });

  test('AGENTS.md states the API client rules when there is one', () {
    final source = AgentsTemplates.agentsMd(
      projectName: 'demo',
      stateManagement: StateManagement.bloc,
      withDio: true,
      withApiClient: true,
    );
    expect(source, contains('## The API client'));
    expect(source, contains('**Never edit `lib/core/api/`.**'));
    expect(source, contains('`moarch api generate'));
    expect(
      AgentsTemplates.agentsMd(
        projectName: 'demo',
        stateManagement: StateManagement.bloc,
        withDio: true,
      ),
      isNot(contains('## The API client')),
    );
  });

  test('the moarch-api skill names the commands that exist', () {
    final skill = SkillsTemplates.bySlug('api')!;
    final body = SkillsTemplates.skill(
      skill,
      const SkillOptions(
        stateManagement: StateManagement.riverpod,
        withDio: true,
        withApiClient: true,
      ),
    );
    expect(skill.apiClientOnly, isTrue);
    expect(body, contains('moarch api generate --from openapi.json'));
    expect(body, contains('curl -o openapi.json'));
    expect(body, contains('moarch create feature <name>'));
    expect(body, contains('--tag <tag>'));
    expect(
      SkillsTemplates.forProject(withApiClient: false),
      isNot(contains(skill)),
    );
  });

  test('add-endpoint sends an API project to its client first', () {
    String body({required bool withApiClient}) => SkillsTemplates.skill(
      SkillsTemplates.bySlug('add-endpoint')!,
      SkillOptions(
        stateManagement: StateManagement.riverpod,
        withDio: true,
        withApiClient: withApiClient,
      ),
    );
    expect(body(withApiClient: true), contains('**The API client.**'));
    expect(body(withApiClient: false), isNot(contains('**The API client.**')));
  });

  test('the networking guide describes the client only when there is one', () {
    String guide({required bool withApiClient}) =>
        ProjectDocsTemplates.networking(
          DocsOptions(
            projectName: 'demo',
            stateManagement: StateManagement.riverpod,
            withDio: true,
            withApiClient: withApiClient,
          ),
        );
    expect(guide(withApiClient: true), contains('## The API client'));
    expect(guide(withApiClient: false), isNot(contains('## The API client')));
  });
}
