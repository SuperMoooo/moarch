import 'package:moarch/src/templates/core/core_templates.dart';
import 'package:moarch/src/templates/core/error_templates.dart';
import 'package:moarch/src/templates/core/services_templates.dart';
import 'package:moarch/src/templates/riverpod/feature_templates.dart';
import 'package:moarch/src/templates/ui/modals_templates.dart';
import 'package:moarch/src/templates/ui/shared_templates.dart';
import 'package:moarch/src/templates/riverpod/app_templates.dart' as riverpod;
import 'package:moarch/src/templates/bloc/app_templates.dart' as bloc;
import 'package:test/test.dart';

void main() {
  _materialUiTests();
  test('mainDart adds notification initialization when requested', () {
    final output = riverpod.AppTemplates.mainDart(
      withRouter: false,
      withNotificationsService: true,
    );

    expect(
      output,
      contains("import 'core/services/notifications_service.dart';"),
    );
    // Out of the locator, so main() needs no container of its own — one
    // ProviderScope over the app is all Riverpod is here for.
    expect(output, contains('await getIt<NotificationService>().init();'));
    expect(output, contains('await setupInjector();'));
    expect(output, isNot(contains('ProviderContainer')));
    expect(
      output,
      contains('const ProviderScope(retry: _noRetry, child: App())'),
    );
    // Guarded: a plugin that throws must not strand the app on the splash.
    expect(output, contains('await _initNotifications();'));
    expect(output, contains('} catch (error, stackTrace) {'));
  });

  test('mainDart removes the native splash after runApp', () {
    // Removing it before the first frame is painted shows a blank window for
    // as long as the first build takes — visible on a cold start, where the
    // router parks on a loading route while the session is restored.
    for (final output in [
      riverpod.AppTemplates.mainDart(),
      riverpod.AppTemplates.mainDart(withRouter: false),
    ]) {
      expect(
        output.indexOf('runApp('),
        lessThan(output.indexOf('FlutterNativeSplash.remove();')),
      );
    }
  });

  test('the notification permission is left for the app to ask', () {
    final output = ServicesTemplates.notificationsService();

    // On iOS a first-launch denial can only be undone in Settings, so init()
    // sets the plugin up and nothing more.
    expect(output, contains('Future<void> init() async {'));
    expect(output, isNot(contains('await requestPermissions();')));
    expect(output, contains('Future<bool> requestPermissions() async {'));
  });

  test('mainDart omits notification initialization by default', () {
    final output = riverpod.AppTemplates.mainDart(withRouter: false);

    expect(
      output,
      isNot(contains("import 'core/services/notifications_service.dart';")),
    );
    expect(output, isNot(contains('getIt<NotificationService>()')));
    expect(output, isNot(contains('ProviderContainer')));
  });

  test('mainDart wires easy_localization when requested', () {
    final output = riverpod.AppTemplates.mainDart(
      withRouter: false,
      withEasyLocalization: true,
    );

    expect(
      output,
      contains("import 'package:easy_localization/easy_localization.dart';"),
    );
    expect(output, contains('await EasyLocalization.ensureInitialized();'));
    expect(output, contains('EasyLocalization('));
    expect(output, contains("path: 'assets/translations'"));
    expect(output, contains('locale: context.locale'));
    expect(output, contains('EasyLocalization.of(context)!.delegate,'));
    // Must not pull in the flutter_localizations wiring.
    expect(output, isNot(contains('flutter_localizations')));
    expect(output, isNot(contains('AppLocalizations.delegate')));
    expect(output, contains('...GlobalMaterialLocalizations.delegates,'));
  });

  test(
    'mainDart prefers easy_localization when both localizations are set',
    () {
      final output = riverpod.AppTemplates.mainDart(
        withRouter: true,
        withLocalization: true,
        withEasyLocalization: true,
      );

      expect(output, contains('EasyLocalization('));
      expect(output, isNot(contains('flutter_localizations')));
      expect(output, isNot(contains('languageProvider')));
    },
  );

  test('mainDart omits easy_localization by default', () {
    final output = riverpod.AppTemplates.mainDart(withRouter: false);

    expect(output, isNot(contains('EasyLocalization')));
    expect(
      output,
      contains('runApp(const ProviderScope(retry: _noRetry, child: App()));'),
    );
  });

  test('mainDart adds Firebase notification initialization when requested', () {
    final output = riverpod.AppTemplates.mainDart(
      withRouter: false,
      withFirebaseNotifications: true,
    );

    expect(
      output,
      contains("import 'core/services/firebase_notifications_service.dart';"),
    );
    expect(
      output,
      contains('await getIt<FirebaseNotificationsService>().init();'),
    );
    expect(output, isNot(contains('ProviderContainer')));
    expect(
      output,
      contains('const ProviderScope(retry: _noRetry, child: App())'),
    );
  });

  test('mainDart omits Firebase notification initialization by default', () {
    final output = riverpod.AppTemplates.mainDart(withRouter: false);

    expect(
      output,
      isNot(
        contains("import 'core/services/firebase_notifications_service.dart';"),
      ),
    );
    expect(output, isNot(contains('getIt<FirebaseNotificationsService>()')));
  });

  test('mainDart wires Crashlytics into error handlers when requested', () {
    final output = riverpod.AppTemplates.mainDart(
      withRouter: false,
      withCrashlytics: true,
    );

    expect(
      output,
      contains(
        "import 'package:firebase_crashlytics/firebase_crashlytics.dart';",
      ),
    );
    expect(output, contains('await Firebase.initializeApp();'));
    expect(
      output,
      contains(
        'FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(\n'
        '    !kDebugMode,\n'
        '  );',
      ),
    );
    expect(
      output,
      contains(
        'FirebaseCrashlytics.instance.recordError(error, stackTrace, fatal: true);',
      ),
    );
    expect(
      output,
      contains(
        'FirebaseCrashlytics.instance.recordFlutterFatalError(details);',
      ),
    );
  });

  test('mainDart omits Crashlytics by default', () {
    final output = riverpod.AppTemplates.mainDart(withRouter: false);

    expect(output, isNot(contains('FirebaseCrashlytics')));
    expect(output, isNot(contains('Firebase.initializeApp')));
  });

  test('appException is a sealed family with one class per kind', () {
    final output = ErrorTemplates.appException(hasDio: true);

    // Sealed is what makes a switch over a failure exhaustive: nothing outside
    // the generated file can add a kind the branches have not already seen.
    expect(
      output,
      contains('sealed class AppException implements Exception {'),
    );
    for (final kind in [
      'NetworkException',
      'ServerException',
      'NotFoundException',
      'AuthException',
      'CancelledException',
      'UnknownException',
    ]) {
      expect(output, contains('final class $kind extends AppException {'));
      // Each kind is reachable from the enum getter, so adding one without
      // mapping it stops compiling rather than quietly reading as `unknown`.
      expect(output, contains('$kind() => AppExceptionType.'));
    }
  });

  test(
    'appException keeps the type enum for branches written before it sealed',
    () {
      final output = ErrorTemplates.appException(hasDio: true);

      expect(
        output,
        contains(
          'enum AppExceptionType { network, server, notFound, auth, cancelled, unknown }',
        ),
      );
      expect(output, contains('AppExceptionType get type => switch (this) {'));
    },
  );

  test('appException factories hand back the kind they name', () {
    final output = ErrorTemplates.appException(hasDio: true);

    expect(
      output,
      contains('NetworkException(message: AppTexts.current.noInternet)'),
    );
    expect(
      output,
      contains('CancelledException(message: AppTexts.current.cancelled)'),
    );
    expect(output, contains('message: AppTexts.current.sessionExpired,'));
    expect(
      output,
      contains(
        'return UnknownException(message: AppTexts.current.unexpectedError);',
      ),
    );
    // A 404 is its own kind: a screen usually draws that as empty, not broken.
    expect(
      output,
      contains(
        '404 => NotFoundException(\n'
        '          message: message,\n'
        '          statusCode: statusCode,\n'
        '          code: code,\n'
        '        )',
      ),
    );
  });

  test('appException never shows a developer message to the user', () {
    final output = ErrorTemplates.appException(hasDio: true);

    expect(output, isNot(contains('dioError.message')));
    expect(output, isNot(contains('error.toString()')));
  });

  test('appException reads the error body moarch-py sends, and its code', () {
    final output = ErrorTemplates.appException(hasDio: true);

    // `{"error": {"code", "message"}}` first, then a flat body.
    expect(output, contains("final Object? nested = body['error'];"));
    expect(
      output,
      contains(
        'final Map<Object?, Object?> fields = nested is Map ? nested : body;',
      ),
    );
    expect(output, contains('final String? code;'));
    // Locked and refused accounts reach the auth flow, told apart by code.
    expect(
      output,
      contains(
        '401 || 403 || 423 => AuthException(\n'
        '          message: message,\n'
        '          statusCode: statusCode,\n'
        '          code: code,\n'
        '        )',
      ),
    );
  });

  test('appException without Dio has no body parser', () {
    final output = ErrorTemplates.appException(
      hasDio: false,
      hasFirebase: true,
    );

    expect(output, isNot(contains('_ServerError')));
  });

  test('appException records to Crashlytics when requested', () {
    final output = ErrorTemplates.appException(
      hasDio: true,
      hasFirebase: true,
      hasCrashlytics: true,
    );

    expect(
      output,
      contains(
        "import 'package:firebase_crashlytics/firebase_crashlytics.dart';",
      ),
    );
    expect(
      output,
      contains('FirebaseCrashlytics.instance.recordError(error, stackTrace);'),
    );
    expect(
      output,
      contains(
        'FirebaseCrashlytics.instance.recordError(\n'
        '        dioError,\n'
        '        dioError.stackTrace,\n'
        '        reason: message,\n'
        '      );',
      ),
    );
    expect(
      output,
      contains(
        'FirebaseCrashlytics.instance.recordError(\n'
        '      error,\n'
        '      error.stackTrace,\n'
        '      reason: message,\n'
        '    );',
      ),
    );
  });

  test('appException omits Crashlytics by default', () {
    final output = ErrorTemplates.appException(hasDio: true, hasFirebase: true);

    expect(output, isNot(contains('FirebaseCrashlytics')));
  });

  test('appLogger fronts the logger package with a façade', () {
    final output = CoreTemplates.appLogger();

    // Call sites bind to AppLogger, so the backend stays swappable.
    expect(output, contains('final appLogger = AppLogger._();'));
    expect(
      output,
      contains('AppLogger scoped(String name) => AppLogger._(name);'),
    );
    for (final method in ['t', 'd', 'i', 'w', 'e']) {
      expect(
        output,
        contains(
          'void $method(String message, {Object? error, StackTrace? stackTrace})',
        ),
      );
    }
    // The package's own Logger is private to this file.
    expect(output, contains('final _logger = Logger('));
  });

  test('appLogger redacts credentials at the sink', () {
    final output = CoreTemplates.appLogger();

    expect(output, contains('String _redact(String message)'));
    expect(output, contains('accessToken'));
    expect(output, contains("'Bearer ***REDACTED***'"));
    // Applied by the output, not left to call sites.
    expect(output, contains("_redact(event.lines.join('\\n'))"));
  });

  test('appLogger keeps warnings and errors in release builds', () {
    final output = CoreTemplates.appLogger();

    expect(
      output,
      contains('level: kReleaseMode ? Level.warning : Level.trace'),
    );
  });

  test('appLogger mirrors into Crashlytics when requested', () {
    final output = CoreTemplates.appLogger(withCrashlytics: true);

    expect(
      output,
      contains(
        "import 'package:firebase_crashlytics/firebase_crashlytics.dart';",
      ),
    );
    expect(
      output,
      contains("import 'package:firebase_core/firebase_core.dart';"),
    );
    expect(output, contains(', _CrashlyticsOutput()]'));
    expect(output, contains('FirebaseCrashlytics.instance.log('));
    // Services log during start-up, before main() initializes Firebase.
    expect(output, contains('if (Firebase.apps.isEmpty) return;'));
  });

  test('appLogger omits Crashlytics by default', () {
    final output = CoreTemplates.appLogger();

    expect(output, isNot(contains('FirebaseCrashlytics')));
    expect(output, isNot(contains('firebase_core')));
    expect(output, contains('final _sinks = <LogOutput>[_DeveloperOutput()];'));
  });

  test('dioClient leaves redaction to the logger', () {
    final output = CoreTemplates.dioClient();

    expect(output, contains("final _log = appLogger.scoped('Dio');"));
    // The interceptor hands over raw bodies; app_logger.dart scrubs them.
    expect(output, isNot(contains('_redactSensitive')));
    expect(
      output,
      contains('logPrint: (message) => _log.d(message.toString()),'),
    );
  });

  test('generated modals use the interface expected for testability', () {
    final output = ModalsTemplates.appBottomModals();

    expect(output, contains('implements IAppBottomModals'));
  });

  test('generated feature templates favor the safe API flow in datasource', () {
    final output = FeatureTemplates.remoteDatasource(
      'sample',
      'Sample',
      'sample',
    );

    expect(output, contains('safeApiCall<'));
    expect(output, contains('apiCall: () async'));
  });

  test('shared templates expose empty and success states', () {
    expect(emptyViewTemplate(), contains('class EmptyView'));
  });

  test('the empty view pulls to refresh only when asked', () {
    final output = emptyViewTemplate();

    expect(output, contains('final RefreshCallback? onRefresh;'));
    expect(
      output,
      contains('if (onRefresh != null && constraints.hasBoundedHeight) {'),
    );
    expect(output, contains('RefreshIndicator.adaptive('));
    // A pull has to work on content shorter than the screen.
    expect(output, contains('physics: const AlwaysScrollableScrollPhysics(),'));
    expect(
      output,
      contains('BoxConstraints(minHeight: constraints.maxHeight)'),
    );
  });

  test('the paginated envelope parses leniently and keeps its keys open', () {
    final output = CoreTemplates.paginated();

    // The keys are the fields most likely to be wrong for any given backend —
    // `results`, `items`, `cursor` — so they are arguments, not literals.
    expect(output, contains("String dataKey = 'data',"));
    expect(output, contains("String cursorKey = 'next_cursor',"));
    expect(output, contains("String offsetKey = 'offset',"));

    // An unguarded `json['page'] as int` turns a stringified count into a
    // TypeError that safeApiCall reports as an unknown failure. Counts are
    // read through _asInt and fall back rather than throw.
    expect(output, isNot(contains('as int')));
    expect(output, contains('final String v => int.tryParse(v),'));
    // A null or absent list is an empty page, not a cast failure.
    expect(
      output,
      contains('raw is List ? raw.map(fromJsonT).toList() : <T>[]'),
    );
  });

  test('the paginated envelope covers page, offset and cursor backends', () {
    final output = CoreTemplates.paginated();

    // One type for all three: the key of the next page, opened only by the
    // datasource. Null is the end.
    expect(output, contains('final Object? next;'));
    expect(output, contains('bool get hasMore => next != null;'));
    expect(output, contains('factory Paginated.fromPageJson('));
    expect(output, contains('factory Paginated.fromOffsetJson('));
    expect(output, contains('factory Paginated.fromCursorJson('));
    // An empty cursor string is the last page, not a key to send back.
    expect(output, contains("cursor == null || cursor == '' ? null : cursor"));
    // Without a total, a short page ends the list (mo_infinite_scroll's rule),
    // and an empty one always does — so load-more cannot loop forever.
    expect(output, contains('if (items.isEmpty) return false;'));
    expect(output, contains('return limit == null || items.length >= limit;'));
    expect(output, contains('Paginated<R> map<R>(R Function(T item) toItem)'));
  });

  test('PagedList appends a page and keeps its place through an edit', () {
    const output = CoreTemplates.pagedListState;

    expect(output, contains('class PagedList<T> {'));
    expect(output, contains('items: [...items, ...page.items],'));
    expect(output, contains('PagedList<T> failed(String message)'));
    expect(output, contains('PagedList<T> withItems(List<T> items)'));
    // Loading again clears a failed page's error: `loading()` does not
    // carry it over.
    expect(
      output,
      contains(
        'PagedList<T> loading() => PagedList(\n'
        '    items: items,\n'
        '    next: next,\n'
        '    hasMore: hasMore,\n'
        '    isLoadingMore: true,\n'
        '  );',
      ),
    );
  });

  test('permissionService reports three states and never opens settings '
      'on its own', () {
    final output = ServicesTemplates.permissionService();

    expect(output, contains('enum DevicePermissionStatus {'));
    expect(output, contains('Future<DevicePermissionStatus> status('));
    expect(output, contains('Future<DevicePermissionStatus> request('));
    expect(
      output,
      contains('Future<bool> openSettings() => openAppSettings();'),
    );
    expect(
      output,
      contains(
        '        PermissionStatus.permanentlyDenied ||\n'
        '        PermissionStatus.restricted => DevicePermissionStatus.blocked,',
      ),
    );
    // Settings are opened only through openSettings, never from request.
    expect('openAppSettings('.allMatches(output), hasLength(1));
    expect(output, isNot(contains('Future<bool> request(')));
  });

  test('mediaService checks the permission status it gets back', () {
    final output = ServicesTemplates.mediaService();

    expect(
      output,
      contains('await _permissionService.request(Permission.camera);'),
    );
    expect(output, contains('if (!status.isGranted) {'));
    expect(output, isNot(contains('permission: Permission.')));
  });
}

void _materialUiTests() {
  test('mainDart imports material_ui and bridges legacy dependencies', () {
    for (final output in [
      riverpod.AppTemplates.mainDart(),
      bloc.AppTemplates.mainDart(withLocalization: true),
    ]) {
      expect(
        output,
        contains("import 'package:material_ui/material_ui.dart';"),
      );
      expect(output, isNot(contains("import 'package:flutter/material.dart'")));
      expect(output, isNot(contains('MaterialUiCompatibilityBridge')));
    }
    // flutter_localizations' three delegates became material_ui's bundle.
    final l10n = riverpod.AppTemplates.mainDart(withLocalization: true);
    expect(l10n, contains('AppLocalizations.delegate,'));
    expect(l10n, contains('...GlobalMaterialLocalizations.delegates,'));
    expect(l10n, isNot(contains('flutter_localizations')));
  });
}
