import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:path/path.dart' as p;

/// One parameter of an [ApiOperation], as the generated client declares it.
class ApiParameter {
  /// Creates a parameter.
  const ApiParameter({required this.name, required this.declaration});

  /// The parameter's name, e.g. `orderId`.
  final String name;

  /// Its declaration with the client's `models.` prefix dropped, e.g.
  /// `required int orderId` — what a datasource method repeats so its own
  /// signature matches the call it makes.
  final String declaration;
}

/// One endpoint of the API spec: a method on a tag's client.
class ApiOperation {
  /// Creates an operation.
  const ApiOperation({
    required this.name,
    required this.httpMethod,
    required this.returnType,
    required this.parameters,
  });

  /// The method name, e.g. `listOrders`.
  final String name;

  /// `GET`, `POST`… as the generated method sends it.
  final String httpMethod;

  /// The return type with the `models.` prefix dropped, e.g.
  /// `Future<List<Order>>`.
  final String returnType;

  /// The operation's own parameters. The transport ones every generated
  /// method also takes (`extra`, `cancelToken`, `options`) are left out:
  /// a datasource method takes what the endpoint needs, nothing about Dio.
  final List<ApiParameter> parameters;

  /// The element type when the endpoint answers with a list, e.g. `Order`
  /// for `Future<List<Order>>`; otherwise `null`.
  String? get listElementType =>
      RegExp(r'^Future<List<(\w+)>>$').firstMatch(returnType)?.group(1);

  /// Whether the method can be called with no arguments.
  bool get takesNoRequiredArguments =>
      parameters.every((parameter) => !_isRequired(parameter.declaration));

  static bool _isRequired(String declaration) =>
      declaration.trimLeft().startsWith('required ');
}

/// The endpoints the API spec groups under one tag: one generated client
/// class, reached from the root `Api` through one getter.
class ApiTag {
  /// Creates a tag.
  const ApiTag({
    required this.getter,
    required this.clientClass,
    required this.operations,
    this.imports = const [],
  });

  /// The getter on `Api` that returns this tag's client, e.g. `orders`.
  final String getter;

  /// The generated client class, e.g. `OrdersClient`.
  final String clientClass;

  /// The tag's endpoints, in the order the client declares them.
  final List<ApiOperation> operations;

  /// Prefixed `dart:` and `package:` imports the client declares that one of
  /// the [operations]' signatures uses, such as a `dart:typed_data` prefix
  /// for a binary body. A datasource repeating those signatures needs them
  /// too. The models' imports are not here: `api.dart` exports every model.
  final List<String> imports;

  /// The endpoint a feature's list screen loads from: the first GET that
  /// answers with a list and needs no argument. `null` when the tag has none.
  ApiOperation? get listOperation {
    for (final operation in operations) {
      if (operation.httpMethod == 'GET' &&
          operation.listElementType != null &&
          operation.takesNoRequiredArguments) {
        return operation;
      }
    }
    return null;
  }
}

/// Reads the API client `moarch api generate` wrote to `lib/core/api/`.
///
/// Parsed, not resolved: the generated clients are plain Dart and the
/// project may not have run `pub get`. What is read is structural (class
/// names, method signatures, the `method:` each one sends), so it holds
/// across the analyzer versions moarch supports, like `lib/src/testgen/`.
abstract final class ApiClientReader {
  /// Where the API client lives, relative to the project root.
  static const String directory = 'lib/core/api';

  /// The root class name the generated config asks for.
  static const String rootClass = 'Api';

  /// The client's prefix for its model imports, which a datasource drops: it
  /// imports `api.dart`, which exports every model unprefixed.
  static const String _modelsPrefix = 'models.';

  /// The parameters every generated method takes for Dio's sake.
  static const Set<String> _transportParameters = {
    'extra',
    'cancelToken',
    'options',
  };

  /// Every tag in the client under [projectRoot], in the order `Api`
  /// declares them. Empty when the client has not been generated yet.
  static List<ApiTag> read(String projectRoot) {
    final apiDir = Directory(p.joinAll([projectRoot, ...directory.split('/')]));
    final rootFile = File(p.join(apiDir.path, 'api.dart'));
    if (!rootFile.existsSync()) return const [];

    final clientFiles = _clientFilesByClass(apiDir);
    return [
      for (final (getter, clientClass) in _rootGetters(rootFile))
        if (clientFiles[clientClass] case final file?)
          _readTag(getter: getter, clientClass: clientClass, file: file),
    ];
  }

  /// The tag whose getter or client class matches [name], read as a tag
  /// (`orders`), a feature name (`order_items`) or a class (`OrderItems`).
  static ApiTag? find(List<ApiTag> tags, String name) {
    final words = name
        .split(RegExp(r'[_\-\s]+|(?<=[a-z0-9])(?=[A-Z])'))
        .where((word) => word.isNotEmpty)
        .map((word) => word.toLowerCase())
        .join();
    for (final tag in tags) {
      if (tag.getter.toLowerCase() == words ||
          tag.clientClass.toLowerCase() == '${words}client') {
        return tag;
      }
    }
    return null;
  }

  /// `(getter, clientClass)` for each `late final clients.XClient x = …`
  /// field on the root class.
  static List<(String, String)> _rootGetters(File rootFile) {
    final unit = parseString(
      content: rootFile.readAsStringSync(),
      path: rootFile.path,
      throwIfDiagnostics: false,
    ).unit;
    final getters = <(String, String)>[];
    for (final declaration in unit.declarations) {
      if (declaration is! ClassDeclaration) continue;
      if (declaration.namePart.typeName.lexeme != rootClass) continue;
      final body = declaration.body;
      if (body is! BlockClassBody) continue;
      for (final member in body.members) {
        if (member is! FieldDeclaration || member.isStatic) continue;
        final type = member.fields.type?.toSource();
        if (type == null) continue;
        final clientClass = type.split('.').last;
        if (!clientClass.endsWith('Client')) continue;
        for (final variable in member.fields.variables) {
          getters.add((variable.name.lexeme, clientClass));
        }
      }
    }
    return getters;
  }

  /// Every `*_client.dart` under [apiDir], keyed by the class it declares.
  static Map<String, File> _clientFilesByClass(Directory apiDir) {
    final files = <String, File>{};
    final declaresClient = RegExp(r'^class (\w+Client)\b', multiLine: true);
    for (final entity in apiDir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('_client.dart')) continue;
      final match = declaresClient.firstMatch(entity.readAsStringSync());
      if (match != null) files[match.group(1)!] = entity;
    }
    return files;
  }

  static ApiTag _readTag({
    required String getter,
    required String clientClass,
    required File file,
  }) {
    final source = file.readAsStringSync();
    final unit = parseString(
      content: source,
      path: file.path,
      throwIfDiagnostics: false,
    ).unit;

    final operations = <ApiOperation>[];
    for (final declaration in unit.declarations) {
      if (declaration is! ClassDeclaration) continue;
      if (declaration.namePart.typeName.lexeme != clientClass) continue;
      final body = declaration.body;
      if (body is! BlockClassBody) continue;
      for (final member in body.members) {
        if (member is! MethodDeclaration) continue;
        if (member.isStatic || member.name.lexeme.startsWith('_')) continue;
        operations.add(_readOperation(member));
      }
    }

    return ApiTag(
      getter: getter,
      clientClass: clientClass,
      operations: operations,
      imports: _signatureImports(unit, operations),
    );
  }

  static ApiOperation _readOperation(MethodDeclaration method) {
    // The generated body names the verb once, in the Options it sends.
    final verb = RegExp(
      r'''method:\s*["'](\w+)["']''',
    ).firstMatch(method.body.toSource());
    return ApiOperation(
      name: method.name.lexeme,
      httpMethod: verb?.group(1)?.toUpperCase() ?? 'GET',
      returnType: _unprefixed(method.returnType?.toSource() ?? 'Future<void>'),
      parameters: [
        for (final parameter
            in method.parameters?.parameters ?? const <FormalParameter>[])
          if (parameter.name?.lexeme case final name?
              when !_transportParameters.contains(name))
            ApiParameter(
              name: name,
              declaration: _unprefixed(parameter.toSource()),
            ),
      ],
    );
  }

  /// The prefixed non-model imports a signature in [operations] uses.
  static List<String> _signatureImports(
    CompilationUnit unit,
    List<ApiOperation> operations,
  ) {
    final signatures = [
      for (final operation in operations) ...[
        operation.returnType,
        for (final parameter in operation.parameters) parameter.declaration,
      ],
    ].join(' ');
    // Read off the directive's text rather than its prefix node, which is
    // the kind of AST API that moves between analyzer versions.
    final prefixedExternal = RegExp(
      r'''^import\s+['"](?:dart|package):[^'"]+['"]\s+as\s+(\w+)''',
    );
    return [
      for (final directive in unit.directives)
        if (directive is ImportDirective)
          if (prefixedExternal.firstMatch(directive.toSource())?.group(1)
              case final prefix? when signatures.contains('$prefix.'))
            directive.toSource(),
    ];
  }

  static String _unprefixed(String source) =>
      source.replaceAll(_modelsPrefix, '');
}
