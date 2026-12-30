/// The stack-neutral half of the update gate: the policy the backend sends,
/// the version comparison, the screen shown in place of the app, and the
/// suggestion shown over it.
///
/// `templates/riverpod/update_gate_templates.dart` and
/// `templates/bloc/update_gate_templates.dart` wrap these in a provider or a
/// cubit. Nothing here holds state, so unlike the maintenance gate's status
/// class it is written once rather than kept in step twice.
abstract final class UpdatePolicyTemplates {
  /// `UpdatePolicy`, and the `compareVersions` it runs on.
  static const policy = r'''

/// What the installed version has to do about an [UpdatePolicy].
enum UpdateNeed {
  /// Up to date, or nothing is known.
  none,

  /// A newer version is out; the user may carry on without it.
  suggested,

  /// Too old to run.
  required,
}

/// What the backend says about the versions of the app: the oldest one it
/// still supports, and the newest one out.
@immutable
class UpdatePolicy {
  const UpdatePolicy({
    this.minVersion,
    this.latestVersion,
    this.storeUrl,
    this.title,
    this.message,
  });

  /// Nothing to update to.
  const UpdatePolicy.none()
    : minVersion = null,
      latestVersion = null,
      storeUrl = null,
      title = null,
      message = null;

  /// Reads this platform's policy, failing open: anything unparseable is "no
  /// version".
  factory UpdatePolicy.fromMap(Map<String, dynamic> map) {
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => 'ios',
      _ => 'android',
    };
    final specific = map[platform];
    final merged = <String, dynamic>{
      ...map,
      if (specific is Map) ...specific.cast<String, dynamic>(),
    };
    return UpdatePolicy(
      minVersion: _text(merged['min_version']),
      latestVersion: _text(merged['latest_version']),
      storeUrl: _text(merged['store_url']),
      title: _text(merged['title']),
      message: _text(merged['message']),
    );
  }

  static String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// The oldest version allowed to run, e.g. `2.4.0`, or null for none.
  final String? minVersion;

  /// The newest version in the store, or null to suggest none.
  final String? latestVersion;

  /// Where the update button sends the user, or null to show no button.
  final String? storeUrl;

  /// Heading of the screen or the suggestion, or null for the default.
  final String? title;

  /// Body text of the screen or the suggestion, or null for the default.
  final String? message;

  /// What [installed] has to do.
  UpdateNeed needOf(String installed) {
    if (_isOlder(installed, minVersion)) return UpdateNeed.required;
    if (_isOlder(installed, latestVersion)) return UpdateNeed.suggested;
    return UpdateNeed.none;
  }

  static bool _isOlder(String installed, String? version) {
    if (version == null) return false;
    final order = compareVersions(installed, version);
    return order != null && order < 0;
  }
}

/// Compares two `major.minor.patch` versions (negative when [first] is older), or
/// null when either is not one.
int? compareVersions(String first, String second) {
  List<int>? parse(String version) {
    final core = version.trim().split(RegExp('[+-]')).first;
    final parts = <int>[];
    for (final part in core.split('.')) {
      final number = int.tryParse(part);
      if (number == null) return null;
      parts.add(number);
    }
    return parts;
  }

  final left = parse(first);
  final right = parse(second);
  if (left == null || right == null) return null;

  for (var i = 0; i < left.length || i < right.length; i++) {
    final leftPart = i < left.length ? left[i] : 0;
    final rightPart = i < right.length ? right[i] : 0;
    if (leftPart != rightPart) return leftPart - rightPart;
  }
  return 0;
}
''';

  /// `UpdateSuggestion` — the card over the app when a newer version is out.
  ///
  /// [withPreferences] remembers a refusal across launches; without it the
  /// card comes back on the next one.
  static String suggestion({required bool withPreferences}) => _suggestion
      .replaceFirst(
        '{{dismissed}}',
        withPreferences
            ? '''
  static const _dismissedKey = 'dismissed_update';

  late String? _dismissedVersion = getIt<PreferencesService>().getString(
    _dismissedKey,
  );
'''
            : '''
  String? _dismissedVersion;
''',
      )
      .replaceFirst(
        '{{save}}',
        withPreferences
            ? '''

    unawaited(getIt<PreferencesService>().setString(_dismissedKey, version));'''
            : '',
      );

  static const _suggestion = r'''

/// Shows a newer version over the app until the user takes it or says no,
/// once per version. Always mounted, so the app under it is never rebuilt.
class UpdateSuggestion extends StatefulWidget {
  /// Suggests [policy]'s latest version over [child], or nothing when null.
  const UpdateSuggestion({
    required this.policy,
    required this.child,
    super.key,
  });

  /// The policy with the version to suggest, or null for none.
  final UpdatePolicy? policy;

  /// The app.
  final Widget child;

  @override
  State<UpdateSuggestion> createState() => _UpdateSuggestionState();
}

class _UpdateSuggestionState extends State<UpdateSuggestion> {
{{dismissed}}
  void _dismiss(String version) {
    setState(() => _dismissedVersion = version);{{save}}
  }

  @override
  Widget build(BuildContext context) {
    final policy = widget.policy;
    final version = policy?.latestVersion;
    final isShown = version != null && version != _dismissedVersion;
    return Stack(
      children: [
        widget.child,
        if (policy != null && isShown)
          _UpdateCard(policy: policy, onDismiss: () => _dismiss(version)),
      ],
    );
  }
}

class _UpdateCard extends StatelessWidget {
  const _UpdateCard({required this.policy, required this.onDismiss});

  final UpdatePolicy policy;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        minimum: AppDesign.padding16,
        child: Material(
          color: theme.colorScheme.surfaceContainerHigh,
          elevation: 3,
          borderRadius: AppDesign.borderRadius16,
          child: Padding(
            padding: AppDesign.padding16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  policy.title ?? AppTexts.of(context).updateAvailable,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppDesign.space4),
                Text(
                  policy.message ??
                      AppTexts.of(context)
                          .versionInStore('${policy.latestVersion}'),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppDesign.space8),
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: AppDesign.space8,
                  children: [
                    TextButton(
                      onPressed: onDismiss,
                      child: Text(AppTexts.of(context).notNow),
                    ),
                    if (policy.storeUrl != null)
                      FilledButton(
                        onPressed: () => unawaited(_openStore(policy)),
                        child: Text(AppTexts.of(context).update),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
''';

  /// `UpdateRequiredView` — the screen that replaces the app.
  static const view = r'''

Future<void> _openStore(UpdatePolicy policy) async {
  final uri = Uri.tryParse(policy.storeUrl ?? '');
  if (uri == null) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// The screen shown in place of the app while it is below the minimum.
class UpdateRequiredView extends StatelessWidget {
  /// Renders [policy] full-screen.
  const UpdateRequiredView({required this.policy, super.key});

  /// The policy that closed the gate, for its copy and store link.
  final UpdatePolicy policy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: AppDesign.padding24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.system_update_outlined,
                  size: AppDesign.iconLarge * 2,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: AppDesign.space24),
                Text(
                  policy.title ?? AppTexts.of(context).updateRequired,
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppDesign.space8),
                Text(
                  policy.message ?? AppTexts.of(context).versionUnsupported,
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                if (policy.storeUrl != null) ...[
                  const SizedBox(height: AppDesign.space32),
                  FilledButton(
                    onPressed: () => unawaited(_openStore(policy)),
                    child: Text(AppTexts.of(context).update),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
''';
}
