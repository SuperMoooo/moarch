import '../../utils/screen_names.dart';

/// Generates the loading skeleton `moarch create feature` writes beside a
/// feature's view. The same on both stacks: it is plain widgets over fake data.
class SkeletonTemplates {
  SkeletonTemplates._();

  /// Returns the generated feature skeleton —
  /// `presentation/<screen>/widgets/<name>_skeleton.dart`.
  ///
  /// [withModel] is false when the feature has no data layer, so there is no
  /// model to build the fake rows from.
  static String feature(ScreenNames screen, {bool withModel = true}) {
    final cls = screen.className;
    final model = '${screen.featureClass}Model';
    final modelImport = withModel
        ? "\nimport '../../../data/models/${screen.feature}_model.dart';\n"
        : '\n';
    final fakes = withModel
        ? '''
  // TODO: give the fields your row draws fake values, e.g.
  // `$model.empty().copyWith(name: BoneMock.name)`.
  static final _items = List.generate(8, (_) => $model.empty());

'''
        : '';
    final count = withModel ? '_items.length' : '8';
    final rowTodo = withModel
        ? '// TODO: draw the same row the view does, from `_items[index]`.'
        : '// TODO: draw the same row the view does.';

    return '''
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
$modelImport
/// The screen while its first load runs: real widgets over `BoneMock`
/// text.
class ${cls}Skeleton extends StatelessWidget {
  const ${cls}Skeleton({super.key});

$fakes  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: $count,
      separatorBuilder: (context, index) => const Divider(height: 1),
      $rowTodo
      itemBuilder: (context, index) => ListTile(
        title: Text(BoneMock.title),
        subtitle: Text(BoneMock.words(4)),
      ),
    );
  }
}
''';
  }
}
