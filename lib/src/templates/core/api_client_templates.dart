import 'package:dart_style/dart_style.dart';

import '../../api/api_client_reader.dart';

/// What a project on an API spec gets: the swagger_parser config behind
/// `moarch api generate`, and the remote datasource and repository
/// `moarch create feature` writes over one tag of the API client.
///
/// The same on both stacks, like `CacheTemplates`: the API client sits below
/// state management, and the repository is a plain class in either.
abstract final class ApiClientTemplates {
  /// The swagger_parser config, at the project root — also how a project is
  /// recognised as having the API client (`ScaffoldContext.hasApiClient`).
  static const String configPath = 'swagger_parser.yaml';

  /// Where the API spec is kept, without its extension: `.json` or `.yaml`
  /// after whichever the backend serves.
  static const String specStem = 'api/openapi';

  /// Returns `swagger_parser.yaml`, reading the API spec at [specPath].
  static String swaggerParserYaml({required String specPath}) =>
      '''
# How `moarch api generate` builds the API client in lib/core/api/ from the
# API spec. It runs `dart run swagger_parser`, which reads this file, then
# build_runner. Everything under lib/core/api/ is rewritten on every run:
# change the spec and regenerate, never edit the generated code.
#
# Every option: https://pub.dev/packages/swagger_parser
swagger_parser:
  schema_path: $specPath
  output_directory: ${ApiClientReader.directory}
  generation:
    root_api_class_name: ${ApiClientReader.rootClass}
    # Plain Dio methods over the app's own Dio, so every call goes through
    # its interceptors: the auth header, retries, request IDs.
    http_client: dio
    # freezed models: ==, copyWith and toJson, like the app's other models.
    serializer: freezed
    # Name each method after its verb and path (`getOrders`,
    # `getOrdersByOrderId`) instead of the endpoint's operationId, so the
    # names read the same whatever ids the backend generates. Set it to
    # false to use the operationIds as written.
    use_path_for_method_names: true
''';

  /// The `Api` registration, for the data module (or the single
  /// `injector.dart` of a project from before the split).
  static const String rootRegistration =
      '  getIt.registerLazySingleton<Api>(() => Api(getIt<Dio>()));';

  /// The import [rootRegistration] and each API datasource registration need,
  /// relative to `lib/config/di/`.
  static const String diImport = "import '../../core/api/api.dart';";

  /// Returns a feature's remote datasource over [tag]: one method per
  /// endpoint in the tag, each calling the generated client inside
  /// `safeApiCall`.
  ///
  /// The method names, parameters and types are the client's, so a call
  /// reads the same at both ends. What the datasource adds is the boundary:
  /// a failure leaves it as an `AppException`, never a `DioException`.
  static String remoteDatasource(String name, String cls, ApiTag tag) {
    final methods = [
      for (final operation in tag.operations) _method(operation),
    ].join('\n\n');
    return _format('''
${tag.imports.isEmpty ? '' : '${tag.imports.join('\n')}\n\n'}import '../../../../core/api/api.dart';
import '../../../../core/network/safe_api_call.dart';

/// The `${tag.getter}` endpoints of the API spec, through the generated
/// [${tag.clientClass}] (`lib/core/api/`).
///
/// Written once by `moarch create feature`. When the API spec gains an
/// endpoint, `moarch api generate` names it: add its method here, the same
/// way, and expose it through the repository when a screen needs it.
class ${cls}RemoteDataSource {
  const ${cls}RemoteDataSource(this._client);

  final ${tag.clientClass} _client;

$methods
}
''');
  }

  static String _method(ApiOperation operation) {
    final parameters = operation.parameters;
    final signature = parameters.isEmpty
        ? '()'
        : '({${parameters.map((parameter) => parameter.declaration).join(', ')}})';
    final arguments = parameters
        .map((parameter) => '${parameter.name}: ${parameter.name}')
        .join(', ');
    return '''
  /// ${operation.httpMethod} — `${operation.name}` in the API spec.
  ${operation.returnType} ${operation.name}$signature {
    return safeApiCall(apiCall: () => _client.${operation.name}($arguments));
  }''';
  }

  /// Returns a feature's repository over its API datasource.
  ///
  /// `fetchAll()` is wired to the tag's list endpoint
  /// ([ApiTag.listOperation]), which is what the generated state holder
  /// loads. A tag without one gets a `fetchAll()` to fill in. The other
  /// endpoints stay in the datasource until a screen needs them.
  static String repository(
    String name,
    String cls,
    ApiTag tag, {
    required bool hasLocal,
  }) {
    final list = tag.listOperation;
    final ctorParams = ['this._remote', if (hasLocal) 'this._local'].join(', ');
    final fields = [
      if (list == null) ...[
        '  // TODO: call the datasource from the methods below.',
        '  // ignore: unused_field',
      ],
      '  final ${cls}RemoteDataSource _remote;',
      if (hasLocal) ...[
        '  // TODO: read from / write to the cache once it has methods.',
        '  // ignore: unused_field',
        '  final ${cls}LocalDataSource _local;',
      ],
    ].join('\n');

    final fetchAll = list == null
        ? '''
  /// What the screen loads. The `${tag.getter}` tag has no list endpoint
  /// that takes no arguments, so this is yours to fill in.
  Future<void> fetchAll() async {
    // TODO: load what the screen needs through the datasource.
  }'''
        : '''
  /// The list the screen loads: `${list.name}` in the API spec.
  Future<List<${list.listElementType}>> fetchAll() {
    return _remote.${list.name}();
  }''';

    return _format('''
${list == null ? '' : "import '../../../../core/api/api.dart';\n"}${hasLocal ? "import '../datasources/${name}_local_datasource.dart';\n" : ''}import '../datasources/${name}_remote_datasource.dart';

class ${cls}Repository {
  const ${cls}Repository($ctorParams);

$fields

$fetchAll

  // TODO: add the methods the screens need, each calling one of the
  // datasource's.
}
''');
  }

  /// Formats [source] the way `dart format` would, since the signatures
  /// come from the API spec and the generated project's CI checks the
  /// formatting.
  static String _format(String source) => DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format(source);
}
