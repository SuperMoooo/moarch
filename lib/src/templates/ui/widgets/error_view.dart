/// Returns the generated errorView template.
String errorViewTemplate() => r'''
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_design.dart';
import '../../core/constants/app_texts.dart';

/// Inline error state — a centered icon, title, message and optional retry.
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    this.title,
    this.message,
    this.icon = Icons.error_outline,
    this.onRetry,
  });

  final String? title;
  final String? message;
  final IconData icon;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: AppDesign.space16),
              Text(
                title ?? AppTexts.of(context).errorTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDesign.space8),
              Text(
                message ?? AppTexts.of(context).unexpectedError,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: AppDesign.space24),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: Text(AppTexts.of(context).tryAgain),
                ),
              ],
            ],
          ),
        );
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
