import 'model_field_parser.dart';
import 'string_utils.dart';

/// One field inferred from a JSON sample.
class JsonField {
  /// Creates an inferred field.
  const JsonField({
    required this.jsonKey,
    required this.name,
    required this.type,
  });

  /// The key as it appears in the JSON (`created_at`).
  final String jsonKey;

  /// The Dart field name (`createdAt`).
  final String name;

  /// The inferred Dart type (`DateTime`, `List<String>`, …).
  final String type;
}

/// Infers fields from a JSON sample and builds the model source
/// `moarch create model --from-json` writes.
///
/// The sample is a single payload the API actually returns — inference reads
/// the value each key holds: numbers and booleans map directly, an ISO-dated
/// string becomes a `DateTime`, a homogeneous list keeps its element type,
/// and a `null` can only come out as `dynamic` because a null carries no type.
abstract final class JsonModelBuilder {
  /// Builds the field list for [decoded], the result of `jsonDecode`.
  ///
  /// A top-level list is sampled at its first element, which is the common
  /// shape of a list endpoint's response. Returns null when there is no
  /// object to read fields from.
  static List<JsonField>? fieldsFrom(Object? decoded) {
    var sample = decoded;
    if (sample is List) {
      if (sample.isEmpty) return null;
      sample = sample.first;
    }
    if (sample is! Map) return null;

    final fields = <JsonField>[];
    final taken = <String>{};
    sample.forEach((key, value) {
      final jsonKey = '$key';
      // `@odata.etag`, `$type` and `o'reilly` are keys real APIs send; the
      // field name keeps only what an identifier can hold.
      var name = StringUtils.toCamelCase(
        jsonKey.replaceAll(RegExp(r'[^A-Za-z0-9_\-\s]+'), '_'),
      );
      if (name.isEmpty || RegExp(r'^[0-9]').hasMatch(name)) {
        name = 'field$name';
      }
      // `default`, `class`, `new`: a field cannot be named a reserved word.
      if (StringUtils.dartReservedWords.contains(name)) name = '${name}Value';
      // Two keys can collapse to the same Dart name (`_id` and `id`, `a_b`
      // and `aB`, keys with no ASCII letters): the later one is numbered,
      // keeping its own `@JsonKey`, rather than dropped.
      final base = name;
      for (var n = 2; !taken.add(name); n++) {
        name = '$base$n';
      }
      fields.add(JsonField(jsonKey: jsonKey, name: name, type: _typeOf(value)));
    });
    return fields.isEmpty ? null : fields;
  }

  static String _typeOf(Object? value) {
    if (value == null) return 'dynamic';
    if (value is bool) return 'bool';
    if (value is int) return 'int';
    if (value is double) return 'double';
    if (value is String) return _isIsoDate(value) ? 'DateTime' : 'String';
    if (value is Map) return 'Map<String, dynamic>';
    if (value is List) {
      if (value.isEmpty) return 'List<dynamic>';
      final elementTypes = value.map(_typeOf).toSet();
      if (elementTypes.length != 1) return 'List<dynamic>';
      final element = elementTypes.first;
      // A list of dates stays List<String>: a cast can't parse, and a field
      // few APIs use doesn't earn a mapped loop in generated code.
      return element == 'DateTime' || element == 'dynamic'
          ? 'List<dynamic>'
          : 'List<$element>';
    }
    return 'dynamic';
  }

  /// Whether [value] reads as an ISO-8601 date rather than a string that
  /// happens to satisfy `DateTime.tryParse` — `20120227` is a real parse but
  /// almost always an id or a phone number.
  static bool _isIsoDate(String value) =>
      RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(value) &&
      DateTime.tryParse(value) != null;

  /// [fields] with the `String id` a Firestore document root needs.
  ///
  /// A document's id is its name rather than one of its fields, so a payload
  /// exported from one usually does not carry it — and where a sample does,
  /// the value cannot be trusted to be the right type: `doc.id` is always a
  /// String, so an `id` inferred as `int` would make `fromDoc` throw on the
  /// very first read.
  ///
  /// Returns the list unchanged when it already declares a `String id`.
  static List<JsonField> withDocumentId(List<JsonField> fields) {
    const id = JsonField(jsonKey: 'id', name: 'id', type: 'String');
    final existing = fields.indexWhere((f) => f.name == 'id');

    if (existing == -1) return [id, ...fields];
    if (fields[existing].type == 'String') return fields;
    return [
      for (var i = 0; i < fields.length; i++)
        if (i == existing) id else fields[i],
    ];
  }

  /// The model source inferred from a JSON sample.
  ///
  /// json_serializable writes `fromJson` and `toJson`, and the project's
  /// `build.yaml` has it rename every field to snake_case. Only a key that
  /// breaks that convention is stated, once, as a `@JsonKey(name: …)` rather
  /// than twice as hand-written parse and write expressions.
  ///
  /// [useFirestore] says the payload is a Firestore document rather than a
  /// REST body, which is what decides how a `DateTime` is stored.
  ///
  /// [isDocumentRoot] adds the document plumbing on top: `fromDoc`, and an
  /// `id` kept out of `toJson` because the document is already keyed by it.
  /// It is asked for rather than guessed — a nested value object can carry an
  /// `id` of its own and still be a map inside someone else's document, and
  /// guessing wrong writes a model whose `fromJson` demands a key its own
  /// `toJson` never wrote. Pass [withDocumentId]'s result as [fields] for a
  /// document root — an exported document usually has no `id` in its payload
  /// at all, because the id is the document's name.
  static String modelSource(
    String name,
    String cls,
    List<JsonField> fields, {
    bool useFirestore = false,
    bool isDocumentRoot = false,
  }) {
    final modelFields = fields.map(_asModelField).toList(growable: false);
    final asDocument =
        useFirestore &&
        isDocumentRoot &&
        modelFields.any((f) => f.name == 'id');
    // Only a Firestore project has a converter to point at — a REST payload
    // carries an ISO string, which json_serializable already reads and writes.
    bool convertsDate(ModelField f) => useFirestore && _isDate(f.type);
    final dates = modelFields.any(convertsDate);

    final params = modelFields
        .map((f) {
          final prefix = [
            // Only on the id of a document, never on a nested value object's:
            // Firestore keys the document by its own name, so a copy of it in the
            // body is stale the moment `add()` assigns a different one.
            if (asDocument && f.name == 'id') '@JsonKey(includeToJson: false)',
            // Without this json_serializable writes the date as an ISO string,
            // which Firestore sorts and ranges as text.
            if (convertsDate(f)) '@TimestampConverter()',
          ].join(' ');
          return '    ${prefix.isEmpty ? '' : '$prefix '}${f.asParameter},';
        })
        .join('\n');

    final imports = [
      if (asDocument) "import 'package:cloud_firestore/cloud_firestore.dart';",
      "import 'package:freezed_annotation/freezed_annotation.dart';",
      if (dates) '',
      if (dates) "import '../../../../core/network/timestamp_converter.dart';",
    ].join('\n');

    final fromDoc = asDocument
        ? '''

  /// The id lives on the document, so it is folded into the payload before
  /// parsing rather than read out of it.
  factory ${cls}Model.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      ${cls}Model.fromJson({...?doc.data(), 'id': doc.id});
'''
        : '';

    final empty = ModelFieldParser.buildEmptyFactory(
      '${cls}Model',
      modelFields,
    ).trimRight();

    return '''
$imports

part '${name}_model.freezed.dart';
part '${name}_model.g.dart';

/// What the feature reasons about, and the shape it has on the wire.
///
/// Freezed derives the constructor, `copyWith`, `==` and `hashCode` from the
/// field list, so equality covers every field — none is written here. An
/// `id`-keyed `==` made every draft of a create form compare equal, and a
/// state holder that drops an equal state then dropped every keystroke after
/// the first.
///
/// Run `fvm dart run build_runner build --delete-conflicting-outputs` after
/// editing this file.
@freezed
abstract class ${cls}Model with _\$${cls}Model {
  /// Freezed needs a private constructor before a class may declare members
  /// of its own — a getter, or a method that reads the fields.
  const ${cls}Model._();

  const factory ${cls}Model({
$params
  }) = _${cls}Model;

  factory ${cls}Model.fromJson(Map<String, dynamic> json) =>
      _\$${cls}ModelFromJson(json);
$fromDoc
  /// A blank $cls — what a create form starts from before anything is filled
  /// in. Freezed does not write this one, so it is yours to keep in step with
  /// the fields above.$empty
}
''';
  }

  /// Whether [type] is a `DateTime` — the one type Firestore and
  /// json_serializable disagree about.
  static bool _isDate(String? type) => (type ?? '').trim() == 'DateTime';

  /// A field inferred from JSON, as the shared model builder wants it.
  ///
  /// The original key travels as a `@JsonKey` annotation rather than as parse
  /// and write expressions, so json_serializable owns both directions — and
  /// only when `field_rename: snake` would not already arrive at it. A
  /// camelCase key is the case that needs it: `customerName` stays the field
  /// name, but the rename alone would look for `customer_name`.
  static ModelField _asModelField(JsonField f) => ModelField(
    name: f.name,
    type: f.type,
    annotations: f.jsonKey == _snakeRenamed(f.name)
        ? const []
        : ["@JsonKey(name: '${_escaped(f.jsonKey)}')"],
  );

  /// [key] as the inside of a single-quoted Dart string: a backslash, a
  /// quote, a `$` (an interpolation) or a line break in a key must not end
  /// the literal or run code. The backslash goes first, so the ones the
  /// later replacements add are not doubled.
  static String _escaped(String key) => key
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll(r'$', r'\$')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r');

  /// The key json_serializable's `FieldRename.snake` derives from [name]:
  /// every capital becomes `_` plus its lowercase. Its rule rather than
  /// `StringUtils.toSnakeCase`, which keeps an acronym in one piece where
  /// json_serializable splits it (`userID` is `user_i_d`).
  static String _snakeRenamed(String name) => name.replaceAllMapped(
    RegExp('[A-Z]'),
    (m) => '${m.start == 0 ? '' : '_'}${m[0]!.toLowerCase()}',
  );
}
