/// Returns the generated appBadge template.
String appBadgeTemplate() => r'''
import 'package:material_ui/material_ui.dart';

import '../app_variants.dart';

/// Wraps [child] with a notification [Badge] — a small count or dot in the
/// top-end corner.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.child,
    this.count,
    this.showDot = false,
    this.variant,
    this.color,
  });

  final Widget child;
  final int? count;
  final bool showDot;

  /// Null leaves the badge to `badgeTheme`, which is where an app changes what
  /// all of its badges look like.
  final AppVariant? variant;

  /// Overrides [variant]'s color.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (count == null && !showDot) return child;
    if (count != null && count! <= 0) return child;

    final background = color ?? AppAccent.orNull(context, variant);

    if (count == null) {
      return Badge(backgroundColor: background, smallSize: 8, child: child);
    }

    return Badge(
      backgroundColor: background,
      textColor: color == null ? AppAccent.onOrNull(context, variant) : null,
      label: Text(count! > 99 ? '99+' : '$count'),
      child: child,
    );
  }
}
''';
