import 'string_utils.dart';

/// What the files and classes of one screen of a feature are called.
///
/// A screen is a folder under `presentation/` holding its view, its state and
/// its notifier or bloc; `presentation/shared/` holds what screens share.
class ScreenNames {
  /// The names of [screen] in [feature], both as the developer typed them.
  ScreenNames({required String feature, required String screen})
    : feature = StringUtils.toSnakeCase(feature),
      folder = StringUtils.toSnakeCase(screen),
      file =
          '${StringUtils.toSnakeCase(feature)}_'
          '${StringUtils.toSnakeCase(screen)}';

  /// The names of a bloc called [name] that has no screen of its own, in
  /// [folder] of [feature].
  ScreenNames.loneBloc({
    required String feature,
    required String name,
    required String folder,
  }) : feature = StringUtils.toSnakeCase(feature),
       folder = StringUtils.toSnakeCase(folder),
       file = StringUtils.toSnakeCase(name);

  /// The screen `create feature` starts with.
  static const String firstScreen = 'list';

  /// The folder for what a feature's screens share.
  static const String sharedFolder = 'shared';

  /// The feature's folder, e.g. `orders`.
  final String feature;

  /// The screen's folder under `presentation/`, e.g. `create`.
  final String folder;

  /// The start of each file name, e.g. `orders_create`.
  final String file;

  /// The feature's class name, e.g. `Orders`.
  String get featureClass => StringUtils.toPascalCase(feature);

  /// The start of each class name, e.g. `OrdersCreate`.
  String get className => StringUtils.toPascalCase(file);

  /// The start of each variable name, e.g. `ordersCreate`.
  String get varName => StringUtils.toCamelCase(file);

  /// The app bar's title: the feature for its list, else both words, e.g.
  /// `Orders create`.
  String get title {
    final words = (folder == firstScreen ? feature : file)
        .split('_')
        .where((word) => word.isNotEmpty)
        .join(' ');
    return words[0].toUpperCase() + words.substring(1);
  }
}
