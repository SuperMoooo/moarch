/// Returns the generated appScreenLock template.
String appScreenLockTemplate() => r'''
import 'package:material_ui/material_ui.dart';

/// Wraps a screen (or any subtree) and, while [locked] is true, blocks both
/// back navigation (via [PopScope]) and all touch input (via [AbsorbPointer]) —
/// the reusable "freeze the screen while an action is in flight" widget.
class AppScreenLock extends StatelessWidget {
  const AppScreenLock({
    super.key,
    required this.locked,
    required this.child,
    this.dim = false,
    this.showProgress = false,
    this.onBlockedPop,
  });

  /// While true, back navigation and all pointer input are blocked.
  final bool locked;
  final Widget child;

  /// Paints a translucent scrim over [child] while locked.
  final bool dim;

  /// Centers a [CircularProgressIndicator] over [child] while locked.
  final bool showProgress;

  /// Called when the user tries to leave (back gesture / button) but [locked]
  /// blocked it — e.g. to flash a "Please wait..." toast.
  final VoidCallback? onBlockedPop;

  @override
  Widget build(BuildContext context) {
    Widget content = AbsorbPointer(absorbing: locked, child: child);

    if (locked && (dim || showProgress)) {
      content = Stack(
        children: [
          content,
          Positioned.fill(
            child: ColoredBox(
              color: dim
                  ? Theme.of(context).colorScheme.scrim.withValues(alpha: 0.4)
                  : Colors.transparent,
              child: showProgress
                  ? const Center(child: CircularProgressIndicator())
                  : null,
            ),
          ),
        ],
      );
    }

    return PopScope(
      canPop: !locked,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBlockedPop?.call();
      },
      child: content,
    );
  }
}
''';
