/// Returns the generated appAppBar template.
String appAppBarTemplate() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../buttons/app_icon_button.dart';

/// The app's [AppBar]: one title treatment, an optional supporting line, and a
/// back button that only appears when there is something to go back to.
class AppAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AppAppBar({
    super.key,
    this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.centerTitle = false,
    this.showBack = true,
    this.onBack,
    this.bottom,
    this.backgroundColor,
    this.backIcon = Icons.arrow_back,
    this.backVariant = AppVariant.primary,
    this.backType = AppIconButtonType.tonal,
    this.backShape,
    this.backSize = AppSize.medium,
  });

  final String? title;

  /// Small supporting line under [title] — a count, a status, a date.
  final String? subtitle;

  /// Replaces the automatic back button entirely.
  final Widget? leading;
  final List<Widget> actions;
  final bool centerTitle;

  /// Shows a back button when the route can actually pop.
  final bool showBack;

  /// Overrides the default `Navigator.maybePop` — e.g. to confirm unsaved work.
  final VoidCallback? onBack;

  /// A [TabBar] or any other bar below the toolbar.
  final PreferredSizeWidget? bottom;

  /// Null leaves the bar to `appBarTheme`, which is where an app decides what
  /// all of its bars look like.
  final Color? backgroundColor;

  /// Swap for `Icons.arrow_back_ios_new` on an iOS-leaning design, or
  /// `Icons.close` when the screen reads as a dismissable sheet.
  final IconData backIcon;

  /// Color role of the back button.
  final AppVariant backVariant;

  /// How the back button wears its color.
  final AppIconButtonType backType;
  final AppIconButtonShape? backShape;
  final AppSize backSize;

  @override
  Size get preferredSize => Size.fromHeight(
    kToolbarHeight +
        (subtitle == null ? 0 : AppDesign.space12) +
        (bottom?.preferredSize.height ?? 0),
  );

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final canPop = Navigator.of(context).canPop();
    final showsOwnBack = leading == null && showBack && canPop;

    return AppBar(
      backgroundColor: backgroundColor,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0.5,
      centerTitle: centerTitle,
      toolbarHeight: preferredSize.height - (bottom?.preferredSize.height ?? 0),
      automaticallyImplyLeading: false,
      // The default 56pt leading slot clips the larger button sizes.
      leadingWidth: showsOwnBack
          ? AppIconButton.tapTargetOf(backSize) + AppDesign.space16
          : null,
      leading:
          leading ??
          (showsOwnBack
              ? Center(
                  child: AppIconButton(
                    icon: backIcon,
                    onPressed: onBack ?? () => Navigator.maybePop(context),
                    variant: backVariant,
                    type: backType,
                    shape: backShape,
                    size: backSize,
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                  ),
                )
              : null),
      title: title == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: centerTitle
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  title!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
      actions: actions,
      bottom: bottom,
    );
  }
}
''';
