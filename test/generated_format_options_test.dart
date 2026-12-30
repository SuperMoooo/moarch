@Timeout(Duration(minutes: 3))
library;

import 'package:moarch/src/templates/auth/auth_options.dart';
import 'package:moarch/src/templates/auth/auth_screen_templates.dart';
import 'package:moarch/src/templates/auth/auth_session_templates.dart';
import 'package:moarch/src/templates/auth/auth_view_templates.dart';
import 'package:moarch/src/templates/auth/firebase_auth_templates.dart';
import 'package:moarch/src/templates/auth/rest_auth_templates.dart';
import 'support/screens.dart';
import 'dart:io';

import 'package:moarch/src/templates/config/config_templates.dart';
import 'package:moarch/src/templates/config/flavor_templates.dart';
import 'package:moarch/src/templates/core/analytics_templates.dart';
import 'package:moarch/src/templates/core/app_info_templates.dart';
import 'package:moarch/src/templates/core/cache_templates.dart';
import 'package:moarch/src/templates/core/app_texts_templates.dart';
import 'package:moarch/src/templates/core/core_templates.dart';
import 'package:moarch/src/templates/core/feature_flags_templates.dart';
import 'package:moarch/src/templates/core/services_templates.dart';
import 'package:moarch/src/templates/core/sync_templates.dart';
import 'package:moarch/src/templates/config/router_templates.dart';
import 'package:moarch/src/templates/stack_templates.dart';
import 'package:moarch/src/utils/service_options.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// `generated_format_test.dart` scaffolds with every default option at once,
/// and a blank line can be right with two options on and missing with one. So
/// each template that takes options is rendered with none of them, each one
/// alone, each pair and all of them, then checked with the real `dart format`.
void main() {
  for (final stateManagement in StateManagement.values) {
    test(
      'every mix of options is formatted: ${stateManagement.name}',
      () async {
        final stack = StackTemplates(stateManagement);
        final sources = <String, String>{
          ..._mixes('main', stack.mainDart, [
            #withLocalization,
            #withEasyLocalization,
            #withNotificationsService,
            #withFirebaseNotifications,
            #withCrashlytics,
            #withSentry,
            #withFirebase,
            #withMaintenanceGate,
            #withUpdateGate,
            #withOnboarding,
            #withAnalyticsConsent,
            #withMoAdapt,
            #withDarkTheme,
            #withThemeMode,
            #withOfflineGate,
            #withSync,
          ]),
          ..._mixes('dio_client', stack.dioClient, [
            #withAuthFeature,
            #withAppleSignIn,
            #withGoogleSignIn,
            #withPinning,
            #withRequestId,
            #withSentry,
            #withZeroTapSignIn,
          ]),
          for (final options in _authOptions(stateManagement)) ...{
            'auth_state ${_nameOf(options)}': AuthSessionTemplates.state(
              options,
            ),
            if (options.isBloc) ...{
              'auth_event ${_nameOf(options)}': AuthSessionTemplates.event(
                options,
              ),
              'auth_bloc ${_nameOf(options)}': AuthSessionTemplates.bloc(
                options,
              ),
            } else
              'auth_notifier ${_nameOf(options)}':
                  AuthSessionTemplates.notifier(options),
            for (final screen in AuthScreen.values) ...{
              '${screen.file}_state ${_nameOf(options)}':
                  AuthScreenTemplates.state(screen, options),
              if (options.isBloc) ...{
                '${screen.file}_event ${_nameOf(options)}':
                    AuthScreenTemplates.event(screen, options),
                '${screen.file}_bloc ${_nameOf(options)}':
                    AuthScreenTemplates.bloc(screen, options),
                '${screen.file}_page ${_nameOf(options)}':
                    AuthScreenTemplates.page(screen),
              } else
                '${screen.file}_notifier ${_nameOf(options)}':
                    AuthScreenTemplates.notifier(screen, options),
              '${screen.file}_view ${_nameOf(options)}': AuthViewTemplates.view(
                screen,
                options,
              ),
            },
          },
          ..._mixes('maintenance_gate', stack.maintenanceGate, [
            #withFirestore,
            #withDio,
          ]),
          ..._mixes('update_gate', stack.updateGate, [
            #withFirestore,
            #withDio,
            #withPreferences,
          ]),
          for (final withAuth in [false, true])
            ..._mixes(
              'app_router_$withAuth',
              ({bool withAnalytics = false, bool withSentry = false}) =>
                  stack.appRouter(
                    withAuth: withAuth,
                    withAnalytics: withAnalytics,
                    withSentry: withSentry,
                  ),
              [#withAnalytics, #withSentry],
            ),
          'auth_redirect': stack.authRedirect(),
          'auth_routes': stack.authRoutes(),
          for (final withAuth in [false, true])
            'app_routes_$withAuth': RouterTemplates.appRoutes(
              withAuth: withAuth,
            ),
          ..._mixes('core_module', stack.coreModule, [
            #withPreferences,
            #withAnalytics,
            #withMixpanel,
            #withAnalyticsConsent,
            #withAppInfo,
          ]),
          for (final withFirestore in [false, true])
            'feature_flags_$withFirestore': FeatureFlagsTemplates.featureFlags(
              stateManagement: stateManagement,
              withFirestore: withFirestore,
            ),
          for (final useFirestore in [false, true])
            for (final offlineFirst in [false, true])
              'orders_view_${useFirestore}_$offlineFirst': stack.featureView(
                listScreen('orders'),
                hasHolder: true,
                useFirestore: useFirestore,
                offlineFirst: offlineFirst,
              ),
        };

        await _expectFormatted(sources);
      },
    );
  }

  test('every mix of options is formatted: files both stacks share', () async {
    final sources = <String, String>{
      ..._mixes('auth_remote_datasource', RestAuthTemplates.remoteDatasource, [
        #withPushNotifications,
        #withAppleSignIn,
        #withGoogleSignIn,
      ]),
      ..._mixes('auth_repository', RestAuthTemplates.repository, [
        #withPushNotifications,
        #withLocalCache,
        #withAppleSignIn,
        #withGoogleSignIn,
        #withZeroTapSignIn,
      ]),
      ..._mixes(
        'firebase_auth_remote_datasource',
        FirebaseAuthTemplates.remoteDatasource,
        [#withFirestore, #withPushNotifications],
      ),
      ..._mixes('firebase_auth_repository', FirebaseAuthTemplates.repository, [
        #withFirestore,
        #withPushNotifications,
        #withLocalCache,
      ]),
      ..._mixes('app_theme', ConfigTemplates.appTheme, [#withDark]),
      ..._mixes('app_texts', AppTextsTemplates.appTexts, [#withLocalization]),
      ..._mixes('app_design', CoreTemplates.appDesign, [#withDark]),
      ..._mixes('app_logger', CoreTemplates.appLogger, [
        #withCrashlytics,
        #withSentry,
      ]),
      ..._mixes('api_constants', CoreTemplates.apiConstants, [
        #withAuthFeature,
        #withAppleSignIn,
        #withGoogleSignIn,
        #withDeviceToken,
        #withMaintenanceGate,
        #withUpdateGate,
        #withFeatureFlags,
      ]),
      ..._mixes('app_database', CacheTemplates.appDatabase, [
        #withSync,
        #encrypted,
        #keepRecords,
      ]),
      ..._mixes('analytics_service', AnalyticsTemplates.analyticsService, [
        #withMixpanel,
        #withConsent,
      ]),
      'analytics_consent': AnalyticsTemplates.consent(),
      'analytics_consent_gate': AnalyticsTemplates.consentGate(),
      'app_info': AppInfoTemplates.appInfo(
        androidApplicationId: 'com.acme.shop',
      ),
      'app_flavor': FlavorTemplates.appFlavor(['dev', 'staging', 'prod']),
      ..._mixes('local_cache', CacheTemplates.localCache, [#withSync]),
      ..._mixes('safe_firebase_call', CoreTemplates.safeFirebaseCall, [
        #withAuth,
      ]),
      ..._mixes('background_sync', SyncTemplates.backgroundSync, [
        #withRestAuth,
      ]),
      ..._mixes(
        'firebase_notifications',
        ServicesTemplates.firebaseNotificationsService,
        [#withLocalNotifications],
      ),
      for (final option in ServiceOptions.all)
        ..._mixes(
          option.name,
          ({
            bool withDio = false,
            bool withFirestore = false,
            bool withFirebaseAuth = false,
            bool withBiometric = false,
            bool withPreferences = false,
          }) => option.template(
            ServiceVariant(
              withDio: withDio,
              withFirestore: withFirestore,
              withFirebaseAuth: withFirebaseAuth,
              withBiometric: withBiometric,
              withPreferences: withPreferences,
            ),
          ),
          [
            #withDio,
            #withFirestore,
            #withFirebaseAuth,
            #withBiometric,
            #withPreferences,
          ],
        ),
    };

    await _expectFormatted(sources);
  });
}

/// [template] rendered with none of [flags], each alone, each pair and all.
Map<String, String> _mixes(String name, Function template, List<Symbol> flags) {
  final mixes = <Set<Symbol>>[
    {},
    for (final (index, flag) in flags.indexed) ...[
      {flag},
      for (final other in flags.skip(index + 1)) {flag, other},
    ],
    flags.toSet(),
  ];
  return {
    for (final (index, mix) in mixes.indexed)
      '${name}_$index': _render(template, mix),
  };
}

String _render(Function template, Set<Symbol> mix) =>
    Function.apply(template, const [], {for (final flag in mix) flag: true})
        as String;

Future<void> _expectFormatted(Map<String, String> sources) async {
  final directory = await Directory.systemTemp.createTemp('moarch_mixes');
  addTearDown(() => directory.delete(recursive: true));
  for (final MapEntry(key: name, value: source) in sources.entries) {
    await File(p.join(directory.path, '$name.dart')).writeAsString(source);
  }

  final result = await Process.run(
    'dart',
    ['format', '--output=none', '--show=changed', '.'],
    workingDirectory: directory.path,
    runInShell: Platform.isWindows,
  );

  final unformatted = [
    for (final line in (result.stdout as String).split('\n'))
      if (line.startsWith('Changed ')) line.trim(),
  ];
  expect(unformatted, isEmpty);
  expect(result.exitCode, 0, reason: '${result.stderr}');
}

/// What the auth session and screens vary with: none, each, each pair and all.
Iterable<AuthOptions> _authOptions(StateManagement stateManagement) sync* {
  for (var bits = 0; bits < 1 << 7; bits++) {
    bool isOn(int bit) => bits & (1 << bit) != 0;
    final count = [
      for (var bit = 0; bit < 7; bit++) isOn(bit),
    ].where((isOn) => isOn).length;
    if (count > 2 && count < 7) continue;
    yield AuthOptions(
      stateManagement: stateManagement,
      withFirebaseAuth: isOn(0),
      withRouter: isOn(1),
      withGoogleSignIn: isOn(2),
      withAppleSignIn: isOn(3),
      withPushNotifications: isOn(4),
      withEmailVerification: isOn(5),
      withConcurrency: isOn(6),
    );
  }
}

String _nameOf(AuthOptions options) => [
  if (options.withFirebaseAuth) 'firebase',
  if (options.withRouter) 'router',
  if (options.withGoogleSignIn) 'google',
  if (options.withAppleSignIn) 'apple',
  if (options.withPushNotifications) 'push',
  if (options.withEmailVerification) 'verification',
  if (options.withConcurrency) 'concurrency',
].join('_');
