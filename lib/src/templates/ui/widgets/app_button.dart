import '../../../utils/dart_source.dart';

/// Returns the generated appButton template.
///
/// When [hasBiometricAuth] is true, adds a `requireAuth` flag that runs
/// BiometricService.verifyUserLocalAuth before [onPressed]; the import and
/// flag are left out otherwise, since core/security/biometric_service.dart
/// is only generated when that feature is selected.
///
/// The service comes out of the locator in both stacks, so there is one
/// button rather than two.
String appButtonTemplate({bool hasBiometricAuth = false}) {
  final biometricImports = !hasBiometricAuth
      ? ''
      : "\nimport '../../../config/di/injector.dart';"
            "\nimport '../../../core/security/biometric_service.dart';";

  final requireAuthParam = hasBiometricAuth
      ? '\n    this.requireAuth = false,'
      : '';

  final requireAuthField = !hasBiometricAuth
      ? ''
      : '\n\n  /// Runs biometric verification before [onPressed]; the press\n'
            '  /// is cancelled when it fails.\n'
            '  final bool requireAuth;';

  final pressHandler = hasBiometricAuth ? '() => _press(context)' : '_press';
  final pressMethod = hasBiometricAuth
      ? r'''
  Future<void> _press(BuildContext context) async {
    HapticFeedback.selectionClick();
    if (requireAuth) {
      final isVerified = await getIt<BiometricService>().verifyUserLocalAuth(
        context,
      );
      if (!isVerified) return;
    }
    onPressed!();
  }'''
      : r'''
  void _press() {
    HapticFeedback.selectionClick();
    onPressed!();
  }''';

  return DartSource.format('''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';$biometricImports

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// Fill treatment of [AppButton].
enum AppButtonType { filled, outlined, ghost }

typedef _ButtonSizeConfig = ({
  double height,
  TextStyle? textStyle,
  double iconSize,
  EdgeInsets padding,
});

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.variant,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isDisabled = false,
    this.type = AppButtonType.filled,
    this.shape = AppShape.rounded,
    this.prefixIcon,
    this.suffixIcon,
    this.width,
    this.size = AppSize.medium,
    this.hint,$requireAuthParam
  });

  final AppVariant variant;
  final String label;

  /// Tap handler; null disables the button.
  final VoidCallback? onPressed;

  /// Replaces the label with a spinner and ignores taps, keeping the button's
  /// size and color.
  final bool isLoading;

  /// Greys the button out and ignores taps, like `onPressed: null`.
  final bool isDisabled;

  final AppButtonType type;
  final AppShape shape;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final double? width;
  final AppSize size;

  /// A line centered above the button, e.g. what the action costs.
  final String? hint;$requireAuthField

  _ButtonSizeConfig _getSizeConfig(TextTheme textTheme) => switch (size) {
    AppSize.small => (
      height: AppDesign.touchTarget,
      textStyle: textTheme.labelLarge,
      iconSize: AppDesign.iconSmall,
      padding: AppDesign.padding12,
    ),
    AppSize.medium => (
      height: AppDesign.touchTarget + AppDesign.space4,
      textStyle: textTheme.titleMedium,
      iconSize: AppDesign.iconSmall + AppDesign.space4,
      padding: AppDesign.padding16,
    ),
    AppSize.large => (
      height: AppDesign.touchTarget + AppDesign.space8,
      textStyle: textTheme.titleMedium,
      iconSize: AppDesign.iconMedium,
      padding: AppDesign.padding16,
    ),
  };

  bool get _isAccented =>
      variant == AppVariant.primary || variant == AppVariant.danger;

  (Color, Color) _colorsOf(ThemeData theme) => switch (variant) {
    AppVariant.primary => (
      theme.colorScheme.primary,
      theme.colorScheme.onPrimary,
    ),
    AppVariant.secondary || AppVariant.tertiary => (
      theme.colorScheme.onSurface,
      theme.colorScheme.surface,
    ),
    AppVariant.danger => (
      theme.colorScheme.error,
      theme.colorScheme.onError,
    ),
  };

  AppButtonType get _effectiveType =>
      variant == AppVariant.tertiary && type == AppButtonType.filled
      ? AppButtonType.outlined
      : type;

  @override
  Widget build(BuildContext context) {
    final button = _button(context);
    if (hint == null) return button;

    final theme = context.theme;
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppDesign.space4),
            child: Text(
              hint!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          button,
        ],
      ),
    );
  }

  Widget _button(BuildContext context) {
    final theme = context.theme;
    final sizeConfig = _getSizeConfig(theme.textTheme);
    final (background, foreground) = _fillOf(theme);
    final canPress = !isDisabled && !isLoading && onPressed != null;
    // A loading button keeps its colors, so only a disabled one looks disabled.
    final showsBusy = isLoading && !isDisabled && onPressed != null;
    final (disabledBackground, disabledForeground) = showsBusy
        ? (background, foreground)
        : _disabledFillOf(theme);

    return SizedBox(
      width: width ?? double.infinity,
      child: ElevatedButton(
        onPressed: canPress ? $pressHandler : null,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          minimumSize: Size(0, sizeConfig.height),
          padding: sizeConfig.padding,
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: disabledBackground,
          disabledForegroundColor: disabledForeground,
          shape: RoundedRectangleBorder(
            borderRadius: shape.radius(),
            side: _borderOf(theme),
          ),
        ),
        child: isLoading
            ? SizedBox.square(
                dimension: sizeConfig.iconSize,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: foreground,
                  semanticsLabel: label,
                ),
              )
            : _content(sizeConfig, foreground),
      ),
    );
  }

$pressMethod

  (Color background, Color foreground) _fillOf(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return switch (_effectiveType) {
      AppButtonType.filled when !_isAccented => (
        colorScheme.surfaceContainerHighest,
        colorScheme.onSurface,
      ),
      AppButtonType.filled => _colorsOf(theme),
      AppButtonType.outlined ||
      AppButtonType.ghost => (Colors.transparent, _colorsOf(theme).\$1),
    };
  }

  (Color background, Color foreground) _disabledFillOf(ThemeData theme) {
    final (background, foreground) = _fillOf(theme);
    return switch (_effectiveType) {
      AppButtonType.filled when !_isAccented => (
        background.withValues(alpha: 0.5),
        foreground.withValues(alpha: AppDesign.disabledOpacity),
      ),
      AppButtonType.filled => (
        background.withValues(alpha: 0.35),
        foreground.withValues(alpha: 0.9),
      ),
      AppButtonType.outlined || AppButtonType.ghost => (
        Colors.transparent,
        foreground.withValues(alpha: 0.4),
      ),
    };
  }

  BorderSide _borderOf(ThemeData theme) {
    if (_effectiveType != AppButtonType.outlined) return BorderSide.none;
    return BorderSide(
      color: _isAccented ? _colorsOf(theme).\$1 : theme.colorScheme.outline,
      width: 1.5,
    );
  }

  Widget _content(_ButtonSizeConfig sizeConfig, Color foreground) {
    Widget sideIcon(IconData icon) =>
        Icon(icon, size: sizeConfig.iconSize, color: foreground);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (prefixIcon != null) ...[
          sideIcon(prefixIcon!),
          const SizedBox(width: AppDesign.space4),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: sizeConfig.textStyle?.copyWith(color: foreground),
          ),
        ),
        if (suffixIcon != null) ...[
          const SizedBox(width: AppDesign.space4),
          sideIcon(suffixIcon!),
        ],
      ],
    );
  }
}
''');
}
