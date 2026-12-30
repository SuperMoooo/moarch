import '../../../utils/dart_source.dart';

/// Returns the generated appToast template.
String appToastTemplate() {
  return DartSource.format('''
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../config/theme/app_shadows.dart';
import '../../../config/theme/app_status_colors.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';
import '../app_variants.dart';

/// Feedback status for [AppToast].
enum AppToastType { success, error, warning, info }

/// One consistent feedback surface for the whole app.
class AppToast {
  const AppToast._();

  static const double _surfaceTint = 0.07;

  static const double _borderOpacity = 0.30;

  static const double _maxWidth = 480;

  static const Duration _enterDuration = AppDesign.duration300;
  static const Duration _exitDuration = AppDesign.duration200;

  static const double _rise = 0.35;

  static const double _enterScale = 0.94;

  static OverlayEntry? _entry;
  static ValueNotifier<_ToastSpec>? _live;

  static VoidCallback? _hideCurrent;

  static void show(
    BuildContext context,
    String message, {
    AppToastType type = AppToastType.info,
    String? title,
    Duration duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
    bool showClose = false,
    AppShape shape = AppShape.rounded,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _feedback(type);

    final spec = _ToastSpec(
      message: message,
      title: title,
      type: type,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
      showClose: showClose,
      shape: shape,
    );

    final live = _live;
    if (_entry != null && live != null) {
      live.value = spec;
      return;
    }

    final notifier = ValueNotifier<_ToastSpec>(spec);
    final entry = OverlayEntry(
      builder: (_) => _ToastOverlay(spec: notifier, onGone: _release),
    );
    _live = notifier;
    _entry = entry;
    overlay.insert(entry);
  }

  static void success(BuildContext context, String message, {String? title}) =>
      show(context, message, title: title, type: AppToastType.success);

  static void error(BuildContext context, String message, {String? title}) =>
      show(context, message, title: title, type: AppToastType.error);

  static void warning(BuildContext context, String message, {String? title}) =>
      show(context, message, title: title, type: AppToastType.warning);

  static void info(BuildContext context, String message, {String? title}) =>
      show(context, message, title: title, type: AppToastType.info);

  /// Dismisses the current toast early, animated.
  static void dismiss() => _hideCurrent?.call();

  static void _release() {
    // Cleared first: a swipe and a timer on the same frame would remove it twice.
    final entry = _entry;
    _entry = null;
    _live = null;
    entry?.remove();
  }

  static void _forget(ValueNotifier<_ToastSpec> spec) {
    if (!identical(_live, spec)) return;
    _entry = null;
    _live = null;
  }

  static void _feedback(AppToastType type) => switch (type) {
    AppToastType.success => HapticFeedback.lightImpact(),
    AppToastType.warning => HapticFeedback.mediumImpact(),
    AppToastType.error => HapticFeedback.heavyImpact(),
    AppToastType.info => HapticFeedback.selectionClick(),
  };

  static (Color, IconData) _resolve(
    AppToastType type,
    AppStatusColors status,
    Color error,
  ) =>
      switch (type) {
        AppToastType.success => (
            status.success,
            Icons.check_circle_outline,
          ),
        AppToastType.error => (
            error,
            Icons.error_outline,
          ),
        AppToastType.warning => (
            status.warning,
            Icons.warning_amber_rounded,
          ),
        AppToastType.info => (
            status.info,
            Icons.info_outline,
          ),
      };
}

class _ToastSpec {
  const _ToastSpec({
    required this.message,
    required this.title,
    required this.type,
    required this.duration,
    required this.actionLabel,
    required this.onAction,
    required this.showClose,
    required this.shape,
  });

  final String message;
  final String? title;
  final AppToastType type;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool showClose;
  final AppShape shape;
}

class _ToastOverlay extends StatefulWidget {
  const _ToastOverlay({required this.spec, required this.onGone});

  /// Listened to rather than passed by value, so [AppToast.show] can swap the
  /// content of a card that is already up without rebuilding the entry.
  final ValueNotifier<_ToastSpec> spec;

  /// Called once the card is off screen and the entry can be pulled.
  final VoidCallback onGone;

  @override
  State<_ToastOverlay> createState() => _ToastOverlayState();
}

class _ToastOverlayState extends State<_ToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  Timer? _timer;
  bool _entered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this)
      ..addStatusListener(_handleStatus);
    _curve = CurvedAnimation(
      parent: _controller,
      curve: AppDesign.curveEnter,
      reverseCurve: AppDesign.curveExit,
    );
    widget.spec.addListener(_handleSpecChanged);
    AppToast._hideCurrent = _hide;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Not in initState: MediaQuery cannot be read there.
    final reduced = MediaQuery.disableAnimationsOf(context);
    _controller
      ..duration = reduced ? Duration.zero : AppToast._enterDuration
      ..reverseDuration = reduced ? Duration.zero : AppToast._exitDuration;
    if (!_entered) {
      _entered = true;
      _controller.forward();
      _restartTimer();
    }
  }

  @override
  void dispose() {
    if (AppToast._hideCurrent == _hide) AppToast._hideCurrent = null;
    AppToast._forget(widget.spec);
    _timer?.cancel();
    widget.spec.removeListener(_handleSpecChanged);
    widget.spec.dispose();
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleSpecChanged() {
    _restartTimer();
    _controller.forward();
    setState(() {});
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) widget.onGone();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer(widget.spec.value.duration, _hide);
  }

  void _hide() {
    _timer?.cancel();
    if (mounted) _controller.reverse();
  }

  void _handleSwipe() {
    _timer?.cancel();
    widget.onGone();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom > 0
        ? media.viewInsets.bottom
        : media.viewPadding.bottom;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppDesign.space12,
          0,
          AppDesign.space12,
          bottomInset + AppDesign.space12,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppToast._maxWidth),
            child: _animatedIn(_swipeableCard(widget.spec.value)),
          ),
        ),
      ),
    );
  }

  Widget _animatedIn(Widget card) => FadeTransition(
    opacity: _curve,
    child: SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, AppToast._rise),
        end: Offset.zero,
      ).animate(_curve),
      child: ScaleTransition(
        scale: Tween<double>(
          begin: AppToast._enterScale,
          end: 1,
        ).animate(_curve),
        alignment: Alignment.bottomCenter,
        child: card,
      ),
    ),
  );

  Widget _swipeableCard(_ToastSpec spec) => Dismissible(
    // A new key per content, or Dismissible keeps an abandoned swipe offset.
    key: ObjectKey(spec),
    direction: DismissDirection.horizontal,
    resizeDuration: null,
    onDismissed: (_) => _handleSwipe(),
    child: Semantics(
      container: true,
      liveRegion: true,
      child: Material(
        // The overlay is outside the app's Material, which the action button inks into.
        type: MaterialType.transparency,
        child: _ToastCard(spec),
      ),
    ),
  );
}

class _ToastCard extends StatelessWidget {
  const _ToastCard(this.spec);

  final _ToastSpec spec;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final (accent, icon) = AppToast._resolve(
      spec.type,
      context.statusColors,
      colorScheme.error,
    );

    return Container(
      padding: const EdgeInsets.all(AppDesign.space12),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          accent.withValues(alpha: AppToast._surfaceTint),
          theme.brightness == Brightness.dark
              ? colorScheme.surfaceContainerHighest
              : colorScheme.surfaceContainerLowest,
        ),
        borderRadius: spec.shape.radius(rounded: AppDesign.borderRadius16),
        border: Border.all(
          color: accent.withValues(alpha: AppToast._borderOpacity),
        ),
        boxShadow: context.shadows.overlay,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _statusIcon(icon, accent),
          const SizedBox(width: AppDesign.space12),
          Expanded(child: _texts(theme)),
          if (spec.actionLabel != null && spec.onAction != null) ...[
            const SizedBox(width: AppDesign.space8),
            _actionButton(theme, accent),
          ],
          if (spec.showClose)
            IconButton(
              onPressed: AppToast.dismiss,
              icon: const Icon(Icons.close, size: AppDesign.iconSmall),
              color: colorScheme.onSurfaceVariant,
              visualDensity: VisualDensity.compact,
              tooltip: AppTexts.of(context).dismiss,
            ),
        ],
      ),
    );
  }

  Widget _statusIcon(IconData icon, Color accent) => Container(
    padding: const EdgeInsets.all(AppDesign.space8),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: AppDesign.tonalOpacity),
      borderRadius: AppDesign.borderRadius8,
    ),
    child: Icon(icon, color: accent, size: AppDesign.iconSmall),
  );

  Widget _texts(ThemeData theme) {
    final title = spec.title;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDesign.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          Text(
            spec.message,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: title == null
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(ThemeData theme, Color accent) => TextButton(
    onPressed: _runAction,
    style: TextButton.styleFrom(
      foregroundColor: accent,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: AppDesign.space12),
      shape: RoundedRectangleBorder(borderRadius: AppDesign.borderRadius8),
    ),
    child: Text(
      spec.actionLabel!,
      style: theme.textTheme.labelLarge?.copyWith(
        color: accent,
        fontWeight: FontWeight.bold,
      ),
    ),
  );

  void _runAction() {
    HapticFeedback.selectionClick();
    AppToast.dismiss();
    spec.onAction!();
  }
}
''');
}
