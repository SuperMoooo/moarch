import 'dart:convert';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:moarch/src/utils/json_model_builder.dart';
import 'package:test/test.dart';

/// The parse errors in the model `create model --from-json` writes for
/// [payload].
List<String> _parseErrorsInModelFor(String payload) {
  final fields = JsonModelBuilder.fieldsFrom(jsonDecode(payload))!;
  final source = JsonModelBuilder.modelSource('address', 'Address', fields);
  return parseString(
    content: source,
    throwIfDiagnostics: false,
  ).errors.map((error) => error.message).toList();
}

void main() {
  test('create model --from-json writes a model that parses when a key is a '
      'Dart keyword', () {
    // A saved address flagged as the default one: a payload as common as
    // they come.
    expect(
      _parseErrorsInModelFor(
        '{"id": 7, "street": "Rua Augusta 10", "default": true}',
      ),
      isEmpty,
    );
  });

  test('create model --from-json writes a model that parses for keys that are '
      'not Dart identifiers', () {
    // OData / Microsoft Graph put `@odata.*` keys on every entity, and
    // JSON-LD or .NET payloads carry `$type`.
    expect(
      _parseErrorsInModelFor(
        '{"@odata.etag": "W/1", "id": "87d3", "displayName": "Megan"}',
      ),
      isEmpty,
    );
  });
}
