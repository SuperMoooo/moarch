/// Returns the generated appSingleScrollView template.
String appSingleScrollViewTemplate() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';

/// The standard scrollable page body: one [SingleChildScrollView] with the safe
/// area, the page padding and the keyboard behaviour already decided, so
/// screens stop re-deciding them one at a time.
class AppSingleScrollView extends StatelessWidget {
  const AppSingleScrollView({
    super.key,
    required this.child,
    this.padding = AppDesign.paddingPage,
    this.safeArea = true,
    this.safeAreaTop = true,
    this.safeAreaBottom = true,
    this.safeAreaHorizontal = true,
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.onDrag,
    this.avoidKeyboard = false,
    this.fillViewport = false,
    this.alwaysScrollable = false,
    this.physics,
    this.controller,
    this.reverse = false,
  });

  final Widget child;

  /// Inset around [child], inside the safe area.
  final EdgeInsets padding;

  /// Master switch for the safe area.
  final bool safeArea;

  /// Whether the top inset is honoured.
  final bool safeAreaTop;

  /// Whether the bottom inset is honoured — the home indicator, mainly.
  final bool safeAreaBottom;

  /// Whether the side insets are honoured.
  final bool safeAreaHorizontal;

  /// What dragging does to an open keyboard.
  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;

  /// Adds the keyboard's height to the bottom padding, so the content can
  /// scroll clear of it.
  final bool avoidKeyboard;

  /// Stretches [child] to at least the height of the viewport, so a short page
  /// can still push a footer down with a [Spacer] or an [Expanded] while a tall
  /// one scrolls as usual.
  final bool fillViewport;

  /// Lets the view scroll — and so bounce, and so drive a [RefreshIndicator] —
  /// even when the content is shorter than the viewport.
  final bool alwaysScrollable;

  final ScrollPhysics? physics;
  final ScrollController? controller;
  final bool reverse;

  Widget _scrollView(Widget content, EdgeInsets resolvedPadding) {
    return SingleChildScrollView(
      padding: resolvedPadding,
      controller: controller,
      reverse: reverse,
      keyboardDismissBehavior: keyboardDismissBehavior,
      physics:
          physics ??
          (alwaysScrollable ? const AlwaysScrollableScrollPhysics() : null),
      child: content,
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolvedPadding = avoidKeyboard
        ? padding.copyWith(
            bottom: padding.bottom + MediaQuery.viewInsetsOf(context).bottom,
          )
        : padding;

    Widget scrollView = _scrollView(child, resolvedPadding);

    if (fillViewport) {
      scrollView = LayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.hasBoundedHeight
              ? (constraints.maxHeight - resolvedPadding.vertical).clamp(
                  0.0,
                  double.infinity,
                )
              : 0.0;

          return _scrollView(
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: available),
              // A minimum height alone leaves an Expanded child unbounded, and it throws.
              child: IntrinsicHeight(child: child),
            ),
            resolvedPadding,
          );
        },
      );
    }

    if (!safeArea) return scrollView;

    return SafeArea(
      top: safeAreaTop,
      bottom: safeAreaBottom,
      left: safeAreaHorizontal,
      right: safeAreaHorizontal,
      // Otherwise the bottom inset collapses when the keyboard opens and the content jumps.
      maintainBottomViewPadding: true,
      child: scrollView,
    );
  }
}
''';
