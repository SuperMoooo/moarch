/// Analytics: one interface the app logs through, implemented with Firebase
/// Analytics and optionally Mixpanel, the navigator observer that logs every
/// screen, and the user's consent.
///
/// None of it holds stack-specific state, so it is the same in both stacks.
abstract final class AnalyticsTemplates {
  /// `lib/core/services/analytics_service.dart`.
  ///
  /// [withMixpanel] adds the second provider, and the service that sends to
  /// both. [withConsent] starts Mixpanel opted out; Firebase starts off
  /// through the manifest and `Info.plist` (`PlatformRequirement`).
  static String analyticsService({
    bool withMixpanel = false,
    bool withConsent = false,
  }) {
    final mixpanelImport = withMixpanel
        ? "\nimport 'package:mixpanel_flutter/mixpanel_flutter.dart';"
        : '';
    final mixpanel = withMixpanel
        ? _mixpanel.replaceFirst('{{opted_out}}', '$withConsent')
        : '';
    return _service
        .replaceFirst('{{mixpanel_import}}', mixpanelImport)
        .replaceFirst('{{mixpanel}}', mixpanel);
  }

  static const String _service = r'''
import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';{{mixpanel_import}}

/// What the app tells analytics: events, who is signed in, which screen.
abstract interface class AnalyticsService {
  /// Turns collection on or off, across launches.
  Future<void> setEnabled({required bool isEnabled});

  /// [name] in snake_case, at most 40 characters; [parameters] values are
  /// strings or numbers.
  Future<void> logEvent(String name, {Map<String, Object>? parameters});

  /// Ties what follows to the account [id], or to nobody when null (sign out).
  Future<void> setUser(String? id);

  /// A screen view.
  Future<void> logScreen(String name);
}

/// [AnalyticsService] on Firebase Analytics.
class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService([FirebaseAnalytics? analytics])
    : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  @override
  Future<void> setEnabled({required bool isEnabled}) =>
      _analytics.setAnalyticsCollectionEnabled(isEnabled);

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) {
    return _analytics.logEvent(name: name, parameters: parameters);
  }

  @override
  Future<void> setUser(String? id) => _analytics.setUserId(id: id);

  @override
  Future<void> logScreen(String name) {
    return _analytics.logScreenView(screenName: name);
  }
}
{{mixpanel}}
/// Logs a screen view each time a page is shown: pushed, replaced, or uncovered
/// by a pop.
class AnalyticsRouteObserver extends NavigatorObserver {
  AnalyticsRouteObserver(this._analytics);

  final AnalyticsService _analytics;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _log(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) _log(newRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) _log(previousRoute);
  }

  void _log(Route<dynamic> route) {
    final name = route.settings.name;
    if (route is PageRoute && name != null) {
      unawaited(_analytics.logScreen(name));
    }
  }
}
''';

  static const String _mixpanel = r'''

/// [AnalyticsService] on Mixpanel. Off unless the token is given at build
/// time: `--dart-define=MIXPANEL_TOKEN=…`.
class MixpanelAnalyticsService implements AnalyticsService {
  static const _token = String.fromEnvironment('MIXPANEL_TOKEN');

  late final Future<Mixpanel?> _mixpanel = _connect();

  static Future<Mixpanel?> _connect() async {
    if (_token.isEmpty) return null;
    return Mixpanel.init(
      _token,
      trackAutomaticEvents: false,
      optOutTrackingDefault: {{opted_out}},
    );
  }

  @override
  Future<void> setEnabled({required bool isEnabled}) async {
    final mixpanel = await _mixpanel;
    if (mixpanel == null) return;
    final hasOptedOut = await mixpanel.hasOptedOutTracking() ?? false;
    // Opting in again would log another opt-in event.
    if (isEnabled == !hasOptedOut) return;
    isEnabled ? mixpanel.optInTracking() : mixpanel.optOutTracking();
  }

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    await (await _mixpanel)?.track(name, properties: parameters);
  }

  @override
  Future<void> setUser(String? id) async {
    final mixpanel = await _mixpanel;
    if (mixpanel == null) return;
    if (id != null) return mixpanel.identify(id);

    // The opt-out outlives the reset, whatever the native SDK clears with it.
    final hasOptedOut = await mixpanel.hasOptedOutTracking() ?? false;
    await mixpanel.reset();
    if (hasOptedOut) mixpanel.optOutTracking();
  }

  @override
  Future<void> logScreen(String name) =>
      logEvent('screen_view', parameters: {'screen_name': name});
}

/// Sends everything to each of [_services].
class CombinedAnalyticsService implements AnalyticsService {
  const CombinedAnalyticsService(this._services);

  final List<AnalyticsService> _services;

  @override
  Future<void> setEnabled({required bool isEnabled}) =>
      _each((service) => service.setEnabled(isEnabled: isEnabled));

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) =>
      _each((service) => service.logEvent(name, parameters: parameters));

  @override
  Future<void> setUser(String? id) => _each((service) => service.setUser(id));

  @override
  Future<void> logScreen(String name) =>
      _each((service) => service.logScreen(name));

  Future<void> _each(Future<void> Function(AnalyticsService service) call) =>
      Future.wait(_services.map(call));
}
''';

  /// `lib/core/services/analytics_consent.dart`: the user's answer, saved,
  /// and collection turned on or off to match.
  static String consent() => r'''
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'analytics_service.dart';
import 'preferences_service.dart';

/// Whether the user lets the app collect analytics. Nothing is collected
/// until they accept.
class AnalyticsConsent {
  AnalyticsConsent(this._preferences, this._analytics) {
    unawaited(_analytics.setEnabled(isEnabled: _answer.value ?? false));
  }

  static const _key = 'analytics_consent';

  final PreferencesService _preferences;
  final AnalyticsService _analytics;

  late final ValueNotifier<bool?> _answer = ValueNotifier(
    _preferences.getBool(_key),
  );

  /// The user's answer, or null while they have not been asked.
  ValueListenable<bool?> get answer => _answer;

  /// Saves the answer and applies it now.
  Future<void> choose({required bool isAccepted}) async {
    _answer.value = isAccepted;
    await _preferences.setBool(_key, isAccepted);
    await _analytics.setEnabled(isEnabled: isAccepted);
  }
}
''';

  /// `lib/shared/widgets/analytics_consent_gate.dart`: the question, over the
  /// running app, and the switch for the settings screen.
  static String consentGate() => r'''
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/di/injector.dart';
import '../../core/constants/app_design.dart';
import '../../core/constants/app_info.dart';
import '../../core/services/analytics_consent.dart';

/// Asks once whether analytics may be collected, over the app rather than in
/// place of it.
class AnalyticsConsentGate extends StatelessWidget {
  /// Wraps [child], which is the app.
  const AnalyticsConsentGate({required this.child, super.key});

  /// The app the question is shown over.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        ValueListenableBuilder(
          valueListenable: getIt<AnalyticsConsent>().answer,
          builder: (context, answer, _) =>
              answer == null ? const _Question() : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// Lets the user change their answer, for the settings screen.
class AnalyticsConsentSwitch extends StatelessWidget {
  /// Creates the switch.
  const AnalyticsConsentSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final consent = getIt<AnalyticsConsent>();
    return ValueListenableBuilder(
      valueListenable: consent.answer,
      builder: (context, answer, _) => SwitchListTile.adaptive(
        title: const Text('Share usage data'),
        subtitle: const Text('Helps us see what works and what does not.'),
        value: answer ?? false,
        onChanged: (isAccepted) =>
            unawaited(consent.choose(isAccepted: isAccepted)),
      ),
    );
  }
}

class _Question extends StatelessWidget {
  const _Question();

  void _answer({required bool isAccepted}) =>
      unawaited(getIt<AnalyticsConsent>().choose(isAccepted: isAccepted));

  Future<void> _openPolicy() async {
    final uri = Uri.tryParse(getIt<AppInfo>().privacyUrl);
    if (uri != null) await launchUrl(uri);
  }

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
                Text('Share usage data?', style: theme.textTheme.titleMedium),
                const SizedBox(height: AppDesign.space8),
                Text(
                  'It shows us which screens and features are used. You can '
                  'change this in the settings.',
                  style: theme.textTheme.bodyMedium,
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: _openPolicy,
                    child: const Text('Privacy policy'),
                  ),
                ),
                // The two weigh the same: a consent the design pushes for does
                // not count as one under the GDPR.
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _answer(isAccepted: false),
                        child: const Text('No, thanks'),
                      ),
                    ),
                    const SizedBox(width: AppDesign.space12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _answer(isAccepted: true),
                        child: const Text('Allow'),
                      ),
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

  /// The registrations `core_module.dart` gets.
  static List<String> registrations({
    bool withMixpanel = false,
    bool withConsent = false,
  }) => [
    withMixpanel
        ? '    ..registerLazySingleton<AnalyticsService>(\n'
              '      () => CombinedAnalyticsService([\n'
              '        FirebaseAnalyticsService(),\n'
              '        MixpanelAnalyticsService(),\n'
              '      ]),\n'
              '    )'
        : '    ..registerLazySingleton<AnalyticsService>(FirebaseAnalyticsService.new)',
    if (withConsent)
      '    ..registerLazySingleton<AnalyticsConsent>(\n'
          '      () => AnalyticsConsent(\n'
          '        getIt<PreferencesService>(),\n'
          '        getIt<AnalyticsService>(),\n'
          '      ),\n'
          '    )',
  ];

  /// The `observers:` line GoRouter gets in `app_router.dart`, at [indent], or
  /// nothing without either: a screen view for every page, and a Sentry
  /// breadcrumb for every navigation.
  static String routerObservers(
    String indent, {
    required bool withAnalytics,
    required bool withSentry,
  }) {
    final observers = [
      if (withAnalytics) 'AnalyticsRouteObserver(getIt<AnalyticsService>())',
      if (withSentry) 'SentryNavigatorObserver()',
    ];
    if (observers.isEmpty) return '';
    return '\n${indent}observers: [${observers.join(', ')}],';
  }

  /// [router] with the import `SentryNavigatorObserver` needs.
  static String withSentryImport(String router) => router.replaceFirst(
    "import 'package:go_router/go_router.dart';\n",
    "import 'package:go_router/go_router.dart';\n"
        "import 'package:sentry_flutter/sentry_flutter.dart';\n",
  );

  /// [imports] — an import block, package imports first — with the router's
  /// analytics imports merged into its relative ones, in order.
  static String withRouterImports(String imports) {
    const extra = [
      "import '../../core/services/analytics_service.dart';",
      "import '../di/injector.dart';",
    ];
    final lines = imports.split('\n');
    final packages = [
      for (final line in lines)
        if (line.startsWith("import 'package:")) line,
    ];
    final relative = {
      for (final line in lines)
        if (line.startsWith("import '.")) line,
      ...extra,
    }.toList()..sort();
    return [
      if (packages.isNotEmpty) ...[...packages, ''],
      ...relative,
    ].join('\n');
  }
}
