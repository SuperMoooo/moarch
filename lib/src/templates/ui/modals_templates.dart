/// Helper template
class ModalsTemplates {
  ModalsTemplates._();

  /// Template for app Modal
  ///
  /// The helper reaches the navigator through `rootNavigatorKey`, so it needs
  /// no context — and it holds no state, so a project either registers
  /// `AppBottomModals` in the locator or calls the class directly.
  static String appBottomModals() {
    return '''
import 'package:material_ui/material_ui.dart';

import '../../../config/router/app_router.dart';
import '../../../core/constants/app_design.dart';
import '../app_variants.dart';

abstract class IAppBottomModals {
  Future<T?> showAppBottomModal<T>({
    required Widget child,
    bool enableDrag = true,
    bool isDismissible = true,
    bool isScrollControlled = true,
    bool useSafeArea = true,
    double barrierOpacity = 0.5,
    AppShape shape = AppShape.rounded,
  });
}

class AppBottomModals implements IAppBottomModals {
  @override
  Future<T?> showAppBottomModal<T>({
    required Widget child,
    bool enableDrag = true,
    bool isDismissible = true,
    bool isScrollControlled = true,
    bool useSafeArea = true,
    double barrierOpacity = 0.5,
    AppShape shape = AppShape.rounded,
  }) async {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return null;

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      backgroundColor: Colors.transparent,
      elevation: 0,
      useSafeArea: useSafeArea,
      enableDrag: enableDrag,
      isDismissible: isDismissible,
      builder: (_) {
        if (shape == AppShape.square) return child;
        return ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(AppDesign.radius24),
            topRight: Radius.circular(AppDesign.radius24),
          ),
          child: child,
        );
      },
    );
  }
}
''';
  }

  /// Template for the platform-shaped action sheet.
  static String appActionSheet() => r'''
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';
import 'app_bottom_sheet_scaffold.dart';

/// Which shape [AppActionSheet] takes.
enum AppActionSheetStyle { adaptive, material, cupertino }

/// One row in an [AppActionSheet].
class AppSheetAction<T> {
  const AppSheetAction({
    required this.label,
    this.value,
    this.icon,
    this.color,
    this.enabled = true,
    this.onTap,
  }) : isDestructive = false;

  /// An action that cannot be taken back — delete, sign out, discard.
  const AppSheetAction.destructive({
    required this.label,
    this.value,
    this.icon,
    this.enabled = true,
    this.onTap,
  }) : isDestructive = true,
       color = null;

  final String label;

  /// What `AppActionSheet.show` resolves to when this row is picked.
  final T? value;

  final IconData? icon;

  /// Overrides the row color.
  final Color? color;

  final bool enabled;

  /// Run after the sheet has closed — never while it is closing, where a
  /// handler that pushes a route or opens a dialog fights the navigator for it.
  final VoidCallback? onTap;

  final bool isDestructive;
}

/// A sheet of actions on the thing you just long-pressed or tapped a three-dot
/// button on.
class AppActionSheet<T> extends StatelessWidget {
  const AppActionSheet({
    super.key,
    required this.actions,
    this.title,
    this.message,
    this.cancelLabel,
    this.showCancel = true,
    this.style = AppActionSheetStyle.adaptive,
    this.shape = AppShape.rounded,
  });

  final List<AppSheetAction<T>> actions;
  final String? title;
  final String? message;
  final String? cancelLabel;

  /// Shows the cancel card.
  final bool showCancel;

  final AppActionSheetStyle style;
  final AppShape shape;

  static const double _cupertinoRowHeight = 56;

  /// Opens the sheet and resolves to the picked row's [AppSheetAction.value] —
  /// or null if it was dismissed.
  static Future<R?> show<R>(
    BuildContext context, {
    required List<AppSheetAction<R>> actions,
    String? title,
    String? message,
    String? cancelLabel,
    bool showCancel = true,
    AppActionSheetStyle style = AppActionSheetStyle.adaptive,
    AppShape shape = AppShape.rounded,
    bool isDismissible = true,
  }) async {
    HapticFeedback.selectionClick();

    final picked = await showModalBottomSheet<AppSheetAction<R>>(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      isDismissible: isDismissible,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AppActionSheet<R>(
        actions: actions,
        title: title,
        message: message,
        cancelLabel: cancelLabel,
        showCancel: showCancel,
        style: style,
        shape: shape,
      ),
    );

    if (picked == null) return null;
    picked.onTap?.call();
    return picked.value;
  }

  Color _colorFor(BuildContext context, AppSheetAction<T> action) {
    final colorScheme = Theme.of(context).colorScheme;
    if (!action.enabled) {
      return colorScheme.onSurface.withValues(alpha: AppDesign.disabledOpacity);
    }
    if (action.isDestructive) return colorScheme.error;
    return action.color ?? colorScheme.onSurface;
  }

  void _pick(BuildContext context, AppSheetAction<T> action) {
    HapticFeedback.selectionClick();
    Navigator.of(context).pop(action);
  }

  @override
  Widget build(BuildContext context) {
    final cupertino = switch (style) {
      AppActionSheetStyle.material => false,
      AppActionSheetStyle.cupertino => true,
      AppActionSheetStyle.adaptive => !Platform.isAndroid,
    };
    return cupertino ? _buildCupertino(context) : _buildMaterial(context);
  }

  Widget _buildMaterial(BuildContext context) {
    final theme = Theme.of(context);
    final note = message;

    return AppBottomSheetScaffold(
      title: title,
      shape: shape,
      // The rows carry their own inset, so their ripple reaches the sheet's edges.
      padding: const EdgeInsets.only(bottom: AppDesign.space8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDesign.space24,
                0,
                AppDesign.space24,
                AppDesign.space8,
              ),
              child: Text(
                note,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final action in actions) _materialRow(context, action),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _materialRow(BuildContext context, AppSheetAction<T> action) {
    final theme = Theme.of(context);
    final color = _colorFor(context, action);
    final icon = action.icon;

    return Material(
      // Its own Material, so the ink paints over the sheet rather than under it.
      color: Colors.transparent,
      child: InkWell(
        onTap: action.enabled ? () => _pick(context, action) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDesign.space24,
            vertical: AppDesign.space16,
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppDesign.iconMedium, color: color),
                const SizedBox(width: AppDesign.space16),
              ],
              Expanded(
                child: Text(
                  action.label,
                  style: theme.textTheme.bodyLarge?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCupertino(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasHeader = title != null || message != null;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppDesign.space8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: _card(
                context,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasHeader) _cupertinoHeader(context),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < actions.length; i++) ...[
                              if (i > 0 || hasHeader)
                                Divider(
                                  height: 1,
                                  color: colorScheme.outlineVariant,
                                ),
                              _cupertinoRow(
                                context,
                                label: actions[i].label,
                                color: _colorFor(context, actions[i]),
                                icon: actions[i].icon,
                                onTap: actions[i].enabled
                                    ? () => _pick(context, actions[i])
                                    : null,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (showCancel) ...[
              const SizedBox(height: AppDesign.space8),
              _card(
                context,
                child: _cupertinoRow(
                  context,
                  label: cancelLabel ?? AppTexts.of(context).cancel,
                  color: colorScheme.onSurface,
                  bold: true,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, {required Widget child}) {
    return ClipRRect(
      borderRadius: shape == AppShape.square
          ? BorderRadius.zero
          : AppDesign.borderRadius16,
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: child,
      ),
    );
  }

  Widget _cupertinoHeader(BuildContext context) {
    final theme = Theme.of(context);
    final heading = title;
    final note = message;

    return Padding(
      padding: const EdgeInsets.all(AppDesign.space16),
      child: Column(
        children: [
          if (heading != null)
            Text(
              heading,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          if (heading != null && note != null)
            const SizedBox(height: AppDesign.space4),
          if (note != null)
            Text(
              note,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }

  Widget _cupertinoRow(
    BuildContext context, {
    required String label,
    required Color color,
    IconData? icon,
    bool bold = false,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: _cupertinoRowHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDesign.space16,
            vertical: AppDesign.space12,
          ),
          child: Row(
            children: [
              if (icon != null) const SizedBox(width: AppDesign.iconMedium),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: color,
                    fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (icon != null)
                Icon(icon, size: AppDesign.iconMedium, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
''';
}
