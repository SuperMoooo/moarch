/// Returns the generated appSkeletonList template.
String appSkeletonListTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/constants/app_design.dart';

/// A shimmering placeholder list for content that is loading, built on
/// skeletonizer.
class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({
    super.key,
    this.itemCount = 6,
    this.hasLeading = true,
    this.padding = AppDesign.paddingPage,
  });

  final int itemCount;
  final bool hasLeading;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      child: ListView.separated(
        padding: padding,
        itemCount: itemCount,
        separatorBuilder: (context, index) =>
            const SizedBox(height: AppDesign.space12),
        itemBuilder: (context, index) => ListTile(
          contentPadding: EdgeInsets.zero,
          // Not a CircleAvatar: Skeletonizer keeps an avatar's own fill.
          leading: hasLeading ? const Bone.circle(size: 48) : null,
          title: const Text('Loading item title here'),
          subtitle: const Text('Secondary supporting line'),
          trailing: const Icon(Icons.chevron_right),
        ),
      ),
    );
  }
}
''';
