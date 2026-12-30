/// The app's public details (who to write to, where the legal pages are),
/// built in and optionally overridden by the backend.
abstract final class AppInfoTemplates {
  /// Where the backend serves the overrides, over REST.
  static const String endpoint = '/config/app-info';

  /// `lib/core/constants/app_info.dart`. [androidApplicationId] fills in the
  /// Google Play page.
  static String appInfo({String? androidApplicationId}) =>
      '''
import 'package:flutter/foundation.dart';

/// The app's public details: who to write to, and where its pages are. Read
/// them with `getIt<AppInfo>()`.
@immutable
class AppInfo {
  const AppInfo({
    required this.companyName,
    required this.supportEmail,
    required this.websiteUrl,
    required this.privacyUrl,
    required this.termsUrl,
    required this.playStoreId,
    required this.appStoreId,
  });

  // TODO: replace every example.com value before the first release. Both stores
  // open the privacy URL when they review the app.
  static const bundled = AppInfo(
    companyName: 'Example, Inc.',
    supportEmail: 'support@example.com',
    websiteUrl: 'https://example.com',
    privacyUrl: 'https://example.com/privacy',
    termsUrl: 'https://example.com/terms',
    playStoreId: '${androidApplicationId ?? ''}',
    appStoreId: '',
  );

  /// Who publishes the app, as the legal pages name them.
  final String companyName;

  /// Where a user writes for help, or to have their account deleted.
  final String supportEmail;

  /// The landing page.
  final String websiteUrl;

  /// The privacy policy.
  final String privacyUrl;

  /// The terms of service.
  final String termsUrl;

  /// The application id on Google Play.
  final String playStoreId;

  /// The numeric id in the App Store page's address.
  final String appStoreId;

  /// This platform's store page, or null until its id is filled in.
  Uri? get storeUrl => switch (defaultTargetPlatform) {
    TargetPlatform.iOS when appStoreId.isNotEmpty => Uri.parse(
      'https://apps.apple.com/app/id\$appStoreId',
    ),
    TargetPlatform.android when playStoreId.isNotEmpty => Uri.parse(
      'https://play.google.com/store/apps/details?id=\$playStoreId',
    ),
    _ => null,
  };

  /// These details with every non-empty text in [values] on top.
  AppInfo overriddenBy(Map<String, Object?> values) {
    String pick(String key, String current) {
      final value = values[key];
      return value is String && value.trim().isNotEmpty
          ? value.trim()
          : current;
    }

    return AppInfo(
      companyName: pick('company_name', companyName),
      supportEmail: pick('support_email', supportEmail),
      websiteUrl: pick('website_url', websiteUrl),
      privacyUrl: pick('privacy_url', privacyUrl),
      termsUrl: pick('terms_url', termsUrl),
      playStoreId: pick('play_store_id', playStoreId),
      appStoreId: pick('app_store_id', appStoreId),
    );
  }
}
''';

  /// `lib/core/services/app_info_service.dart`: [AppInfo] with the backend's
  /// values on top, from a Firestore document or an endpoint.
  static String service({bool withFirestore = false}) {
    final imports = [
      "import 'dart:async';",
      '',
      if (withFirestore)
        "import 'package:cloud_firestore/cloud_firestore.dart';"
      else
        "import 'package:dio/dio.dart';",
      '',
      if (!withFirestore) "import '../constants/api_constants.dart';",
      "import '../constants/app_info.dart';",
      "import '../utils/app_logger.dart';",
    ].join('\n');
    final read = withFirestore
        ? '''
      final snapshot = await _firestore
          .collection('config')
          .doc('app_info')
          .get();
      final data = snapshot.data();'''
        : '''
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.configAppInfo,
      );
      final data = response.data;''';
    final (type, field) = withFirestore
        ? ('FirebaseFirestore', '_firestore')
        : ('Dio', '_dio');
    final source = withFirestore
        ? 'the one `config/app_info` document, which the Firestore rules must\n'
              '/// let anyone read (`allow read: if true;`)'
        : '`GET $endpoint`';
    return '''
$imports

final _log = appLogger.scoped('AppInfo');

/// [AppInfo] with the backend's values on top, read once per launch from
/// $source.
class AppInfoService {
  AppInfoService(this.$field);

  final $type $field;

  AppInfo _current = AppInfo.bundled;

  /// The details as last read; the built-in ones until then, and offline.
  AppInfo get current => _current;

  /// Reads the backend's values in the background.
  void start() => unawaited(refresh());

  /// Reads the backend's values again.
  Future<void> refresh() async {
    try {
$read
      if (data != null) _current = AppInfo.bundled.overriddenBy(data);
    } catch (error, stackTrace) {
      _log.w(
        'Not read, keeping the last details',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
''';
  }

  /// The registration `core_module.dart` gets. [fromBackend] hands out the
  /// service's latest values, so a screen that reads them on build is current.
  static String registration({required bool fromBackend}) => fromBackend
      ? '    ..registerFactory<AppInfo>(() => getIt<AppInfoService>().current)'
      : '    ..registerSingleton<AppInfo>(AppInfo.bundled)';
}
