/// Returns the generated emptyView template.
String emptyViewTemplate() => r'''
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_design.dart';
import '../../core/constants/app_texts.dart';

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
    this.onRefresh,
  });

  final String? title;
  final String? message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Reloads when the user pulls down.
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onRefresh = this.onRefresh;

    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Padding(
          padding: AppDesign.padding24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: AppDesign.iconLarge * 2,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: AppDesign.space16),
              Text(
                title ?? AppTexts.of(context).emptyTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDesign.space8),
              Text(
                message ?? AppTexts.of(context).emptyMessage,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppDesign.space24),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        );
        if (onRefresh != null && constraints.hasBoundedHeight) {
          return RefreshIndicator.adaptive(
            onRefresh: onRefresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(child: content),
              ),
            ),
          );
        }
        return Center(
          child: constraints.hasBoundedHeight
              ? SingleChildScrollView(child: content)
              : content,
        );
      },
    );
  }
}
''';
