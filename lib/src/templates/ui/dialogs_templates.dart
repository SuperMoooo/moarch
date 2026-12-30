/// Helper template
class DialogsTemplates {
  DialogsTemplates._();

  /// Template for app Dialog
  ///
  /// The helper reaches the navigator through `rootNavigatorKey`, so it needs
  /// no context — and it holds no state, so a project either registers
  /// `AppDialogs` in the locator or calls the class directly.
  static String appDialog() {
    return '''
import 'package:material_ui/material_ui.dart';

import '../../../config/router/app_router.dart';
import '../../../core/constants/app_design.dart';

abstract class IAppDialogs {
  Future<T?> showAppDialog<T>({
    required Widget child,
    bool dismissible = true,
    bool useRootNavigator = true,
    Duration duration = AppDesign.duration300,
    Color? barrierColor,
  });
}

class AppDialogs implements IAppDialogs {
  @override
  Future<T?> showAppDialog<T>({
    required Widget child,
    bool dismissible = true,
    bool useRootNavigator = true,
    Duration duration = AppDesign.duration300,
    Color? barrierColor,
  }) async {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return null;

    return await showGeneralDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      barrierColor:
          barrierColor ??
          Theme.of(context).colorScheme.scrim.withValues(alpha: 0.5),
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: duration,
      useRootNavigator: useRootNavigator,
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOut,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween(begin: 0.92, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}
''';
  }

  /// Template for the confirm/cancel dialog, built from [AppButton] and
  /// [AppLeadingIcon].
  static String confirmDialog() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';
import '../buttons/app_button.dart';
import '../icons/app_leading_icon.dart';
import 'app_dialogs.dart';

/// A confirm/cancel dialog built from [AppButton] and [AppLeadingIcon].
class AppConfirmDialog extends StatelessWidget {
  const AppConfirmDialog({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.variant = AppVariant.primary,
    this.shape = AppShape.rounded,
    this.confirmLabel,
    this.cancelLabel,
  });

  final String title;
  final String? message;
  final IconData? icon;

  /// Colors both the leading icon and the confirm button — pass
  /// [AppVariant.danger] for a destructive action.
  final AppVariant variant;

  /// Corners of the dialog and its buttons.
  final AppShape shape;
  final String? confirmLabel;
  final String? cancelLabel;

  /// Shows the dialog through [dialogs] and resolves to whether the user
  /// confirmed.
  static Future<bool> show(
    IAppDialogs dialogs, {
    required String title,
    String? message,
    IconData? icon,
    AppVariant variant = AppVariant.primary,
    AppShape shape = AppShape.rounded,
    String? confirmLabel,
    String? cancelLabel,
  }) async {
    final confirmed = await dialogs.showAppDialog<bool>(
      child: AppConfirmDialog(
        title: title,
        message: message,
        icon: icon,
        variant: variant,
        shape: shape,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: shape == AppShape.square
            ? BorderRadius.zero
            : AppDesign.borderRadius16,
      ),
      child: Padding(
        padding: AppDesign.padding24,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              AppLeadingIcon(icon: icon!, variant: variant),
              const SizedBox(height: AppDesign.space16),
            ],
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: AppDesign.space8),
              Text(
                message!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: AppDesign.space24),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    variant: AppVariant.secondary,
                    type: AppButtonType.ghost,
                    shape: shape,
                    label: cancelLabel ?? AppTexts.of(context).cancel,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: AppDesign.space12),
                Expanded(
                  child: AppButton(
                    variant: variant,
                    shape: shape,
                    label: confirmLabel ?? AppTexts.of(context).confirm,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
''';
}
