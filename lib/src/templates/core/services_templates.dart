import '../../utils/dart_source.dart';
import '../../utils/state_management.dart';

/// Services Template
///
/// These service bodies are identical in both stacks — only how the service
/// is *reached* differs — so each takes a [StateManagement] rather than being
/// copied into `templates/riverpod/` and `templates/bloc/`. Riverpod declares
/// a provider beside the class; a bloc project registers it in
/// `config/di/injector.dart` and pulls it out with `getIt<Thing>()`.
///
/// The genuinely different service — the language holder, a `Notifier` on one
/// side and a `Cubit` on the other — lives in each stack's own
/// `app_templates.dart` instead.
class ServicesTemplates {
  ServicesTemplates._();

  /// The `flutter_riverpod` import line, or nothing for a bloc project.
  /// Returns a notification service scaffold.
  ///
  /// It holds nothing of its own: the locator is global, so a tap handler
  /// calls `getIt<Thing>()` where it needs one.
  static String notificationsService() {
    const constructor = '''  NotificationService();

  // Reach other services from here with `getIt<Thing>()`, e.g. to navigate
  // on tap.
''';

    const ensureInitHint = 'Call getIt<NotificationService>().init() first.';

    return DartSource.format('''
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../core/constants/app_constants.dart';
import '../../core/utils/app_logger.dart';
$_notificationsPreamble${_notificationsBody(constructor, ensureInitHint)}''');
  }

  /// Everything above the class: the platform notes, the logger and the
  /// top-level background handler.
  static const String _notificationsPreamble = r'''

// Platform setup is done by `moarch init` (older projects: `moarch doctor
// --fix`). On iOS, never override userNotificationCenter(_:didReceive:)
// without calling super, or taps stop reaching the plugins.

final _log = appLogger.scoped('Notifications');

// Must stay top-level.
@pragma('vm:entry-point')
void _backgroundHandler(NotificationResponse response) {
  _log.i('Background tap | id: ${response.id} | payload: ${response.payload}');
}

enum NotificationPriority { defaultPriority, high }

''';

  /// The service class. Only its constructor and the init-failure hint vary
  /// with the stack, so the rest is written once.
  static String _notificationsBody(String constructor, String hint) =>
      '''
class NotificationService {
$constructor
  bool _initialized = false;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _defaultChannelId = 'default_channel';
  static const String _defaultChannelName = 'Default Notifications';
  static const String _defaultChannelDesc = 'General app notifications';

  static const String _scheduledChannelId = 'scheduled_channel';
  static const String _scheduledChannelName = 'Scheduled Notifications';
  static const String _scheduledChannelDesc = 'Reminders and scheduled alerts';

  static const String _highPriorityChannelId = 'high_priority_channel';
  static const String _highPriorityChannelName = 'High Priority';
  static const String _highPriorityChannelDesc = 'Urgent notifications';

  static const int defaultId = 0;
  static const int scheduledId = 1;
  static const int periodicId = 2;
$_notificationsMethods
  void _ensureInit() {
    if (!_initialized) {
      throw StateError(
        'NotificationService not initialized. '
        '$hint',
      );
    }
  }
}
''';

  static const String _notificationsMethods = r'''
  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false, // Asked for in requestPermissions().
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (response) {
        _log.i('Tapped | id: ${response.id} | payload: ${response.payload}');
      },
      onDidReceiveBackgroundNotificationResponse: _backgroundHandler,
    );

    await _createNotificationChannels();

    _initialized = true;
    _log.i('Initialized');
  }

  Future<void> _createNotificationChannels() async {
    if (!Platform.isAndroid) return;

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _defaultChannelId,
        _defaultChannelName,
        description: _defaultChannelDesc,
        importance: Importance.defaultImportance,
        playSound: true,
      ),
    );

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _scheduledChannelId,
        _scheduledChannelName,
        description: _scheduledChannelDesc,
        importance: Importance.high,
        playSound: true,
      ),
    );

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _highPriorityChannelId,
        _highPriorityChannelName,
        description: _highPriorityChannelDesc,
        importance: Importance.max,
        playSound: true,
        enableLights: true,
        enableVibration: true,
      ),
    );
  }

  /// Ask for notification permission — call it after onboarding, not on boot.
  Future<bool> requestPermissions() async {
    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }

    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestNotificationsPermission() ?? false;
    }

    return false;
  }

  /// Show a notification right now.
  Future<void> show({
    int id = defaultId,
    required String title,
    required String body,
    String? payload,
    NotificationPriority priority = NotificationPriority.defaultPriority,
  }) async {
    _ensureInit();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _buildDetails(priority),
      payload: payload,
    );
    _log.i('Shown (id: $id)');
  }

  /// Schedule at an exact [scheduledDate]. [timeZoneName] is an IANA name like
  /// 'Europe/Lisbon'; defaults to local.
  Future<void> scheduleAt({
    int id = scheduledId,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
    String? timeZoneName,
  }) async {
    _ensureInit();

    final location = timeZoneName != null
        ? tz.getLocation(timeZoneName)
        : tz.local;
    final tzDate = tz.TZDateTime.from(scheduledDate, location);

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzDate,
      notificationDetails: _buildScheduledDetails(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: payload,
    );

    _log.i('Scheduled at $tzDate (id: $id)');
  }

  /// Schedule a notification [delay] from now.
  Future<void> scheduleAfter({
    int id = scheduledId,
    required String title,
    required String body,
    Duration delay = const Duration(seconds: 5),
    String? payload,
  }) async {
    await scheduleAt(
      id: id,
      title: title,
      body: body,
      scheduledDate: DateTime.now().add(delay),
      payload: payload,
    );
  }

  /// Schedule a daily notification at [hour]:[minute].
  Future<void> scheduleDailyAt({
    int id = scheduledId,
    required String title,
    required String body,
    required int hour,
    required int minute,
    String? payload,
  }) async {
    _ensureInit();
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: _nextInstanceOfTime(hour, minute),
      notificationDetails: _buildScheduledDetails(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: payload,
    );
    _log.i('Daily scheduled at $hour:$minute (id: $id)');
  }

  /// Schedule a weekly notification on [day]
  /// (DateTime.monday..DateTime.sunday) at [hour]:[minute].
  Future<void> scheduleWeeklyAt({
    int id = scheduledId,
    required String title,
    required String body,
    required int day,
    required int hour,
    required int minute,
    String? payload,
  }) async {
    _ensureInit();
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: _nextInstanceOfDay(day, hour, minute),
      notificationDetails: _buildScheduledDetails(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: payload,
    );
    _log.i('Weekly scheduled (day $day at $hour:$minute, id: $id)');
  }

  /// Show a repeating notification at a fixed [interval].
  Future<void> showPeriodic({
    int id = periodicId,
    required String title,
    required String body,
    RepeatInterval interval = RepeatInterval.hourly,
    String? payload,
  }) async {
    _ensureInit();

    await _plugin.periodicallyShow(
      id: id,
      title: title,
      body: body,
      repeatInterval: interval,
      notificationDetails: _buildDetails(NotificationPriority.defaultPriority),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: payload,
    );

    _log.i('Periodic ($interval) started (id: $id)');
  }

  /// Cancel a specific notification by [id].
  Future<void> cancel(int id) async {
    await _plugin.cancel(id: id);
    _log.i('Cancelled (id: $id)');
  }

  /// Cancel all pending and shown notifications.
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
    _log.i('Cancelled all');
  }

  /// Notifications that are scheduled but not yet shown.
  Future<List<PendingNotificationRequest>> getPending() =>
      _plugin.pendingNotificationRequests();

  NotificationDetails _buildDetails(NotificationPriority priority) {
    final isHigh = priority == NotificationPriority.high;

    return NotificationDetails(
      android: AndroidNotificationDetails(
        isHigh ? _highPriorityChannelId : _defaultChannelId,
        isHigh ? _highPriorityChannelName : _defaultChannelName,
        channelDescription: isHigh
            ? _highPriorityChannelDesc
            : _defaultChannelDesc,
        importance: isHigh ? Importance.max : Importance.defaultImportance,
        priority: isHigh ? Priority.high : Priority.defaultPriority,
        ticker: 'ticker',
        color: AppConstants.primary,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: isHigh,
        interruptionLevel: isHigh
            ? InterruptionLevel.timeSensitive
            : InterruptionLevel.active,
      ),
    );
  }

  NotificationDetails _buildScheduledDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _scheduledChannelId,
        _scheduledChannelName,
        channelDescription: _scheduledChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  tz.TZDateTime _nextInstanceOfDay(int day, int hour, int minute) {
    tz.TZDateTime scheduledDate = _nextInstanceOfTime(hour, minute);
    while (scheduledDate.weekday != day) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

''';

  /// Returns a Firebase Cloud Messaging (push notifications) service scaffold.
  ///
  /// [withLocalNotifications] — the project also has `NotificationService` —
  /// lets it show the messages the OS will not: a data-only push while the
  /// app is in the background, and anything that arrives while it is in the
  /// foreground on Android. Read off disk, so a project without the local
  /// service refreshes into a file that does not import it.
  static String firebaseNotificationsService({
    bool withLocalNotifications = false,
  }) {
    const constructor = '''  FirebaseNotificationsService();

  // Reach other services from here with `getIt<Thing>()`, e.g. to navigate
  // on tap.
''';

    final imports = withLocalNotifications
        ? '''
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../config/di/injector.dart';
import '../../core/utils/app_logger.dart';
import 'notifications_service.dart';
'''
        : '''
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../core/utils/app_logger.dart';
''';

    final body = withLocalNotifications
        ? _firebaseNotificationsBody.replaceFirst(
            _foregroundLogOnly,
            _foregroundShowsLocally,
          )
        : _firebaseNotificationsBody;

    return '$imports$_firebaseNotificationsPreamble'
        '${withLocalNotifications ? _backgroundShowsLocally : _backgroundLogOnly}'
        'class FirebaseNotificationsService {\n'
        '$constructor$body';
  }

  static const String _firebaseNotificationsPreamble = r'''
// Setup:
// 1. Run `flutterfire configure`.
// 2. iOS: enable the Push Notifications and Background Modes (remote
//    notifications) capabilities in Xcode, and upload your APNs key to
//    Firebase console → Project settings → Cloud Messaging.
// 3. Android: google-services.json from flutterfire is enough.

final _log = appLogger.scoped('FCM');

''';

  /// The background handler without a local notifications plugin to show
  /// anything through.
  static const String _backgroundLogOnly = r'''
// Must stay top-level.
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  // Runs in its own isolate: nothing main() set up exists here — no Firebase
  // app, no locator. A message with a `notification` block is displayed by
  // the OS already; a data-only one shows nothing unless you show it, which
  // needs a local notifications plugin initialized in this isolate.
  if (Firebase.apps.isEmpty) await Firebase.initializeApp();
  _log.i('Background message | id: ${message.messageId}');
}

''';

  /// The background handler that shows data-only pushes, with the setup the
  /// isolate needs for it.
  static const String _backgroundShowsLocally = r'''
// Must stay top-level.
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  await _setUpBackgroundIsolate();
  _log.i('Background message | id: ${message.messageId}');

  // A message with a `notification` block is displayed by the OS already.
  // A data-only one is not — without this it arrives, and nothing shows.
  if (message.notification == null) await _showLocally(message);
}

/// A background message runs in an isolate of its own, with its own memory:
/// nothing `main()` set up exists here — no Firebase app, none of the
/// locator's registrations, no initialized notifications plugin (every `show`
/// on an uninitialized one is silently dropped).
///
/// So this sets up exactly what a push needs and no more — the isolate starts
/// cold for the messages the OS wakes it for. Idempotent: the isolate is
/// reused across messages while it lives.
Future<void> _setUpBackgroundIsolate() async {
  if (Firebase.apps.isEmpty) await Firebase.initializeApp();
  if (!getIt.isRegistered<NotificationService>()) {
    getIt.registerLazySingleton<NotificationService>(NotificationService.new);
  }
  await getIt<NotificationService>().init();
}

/// Shows [message] through the local notifications plugin. The title and
/// body come from its `notification` block, or from `title` / `body` in its
/// data; a message with neither is a silent push and shows nothing. The data
/// goes along as the payload, for the tap handler.
Future<void> _showLocally(RemoteMessage message) async {
  final title = message.notification?.title ?? message.data['title'] as String?;
  final body = message.notification?.body ?? message.data['body'] as String?;
  if (title == null && body == null) return;

  await getIt<NotificationService>().show(
    id: message.messageId.hashCode,
    title: title ?? '',
    body: body ?? '',
    payload: jsonEncode(message.data),
  );
}

''';

  static const String _foregroundLogOnly = r'''
  void _onForegroundMessage(RemoteMessage message) {
    _log.i(
      'Foreground message | title: ${message.notification?.title}',
    );
    // Android shows no system notification for foreground messages — show one
    // yourself with the local NotificationService if you generated it.
  }''';

  static const String _foregroundShowsLocally = r'''
  void _onForegroundMessage(RemoteMessage message) {
    _log.i(
      'Foreground message | title: ${message.notification?.title}',
    );
    // With the app open, Android shows no system notification at all, and iOS
    // shows one only for a message with a `notification` block (see the
    // presentation options in init) — the rest is shown here.
    if (!_isApplePlatform || message.notification == null) {
      _showLocally(message);
    }
  }''';

  static const String _firebaseNotificationsBody = r'''
  static const int _tokenRetries = 5;
  static const Duration _tokenRetryDelay = Duration(seconds: 1);

  bool _initialized = false;

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  bool get _isApplePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  /// Shorthand for [getDeviceToken] with the default settings.
  Future<String?> get token => getDeviceToken();

  /// The FCM registration token for this device — send it to your backend.
  ///
  /// On Apple platforms FCM cannot mint a token until APNs has handed the app
  /// its own — which only happens once [requestPermissions] has been accepted
  /// — so that one is awaited first. Returns null after [retries].
  Future<String?> getDeviceToken({
    int retries = _tokenRetries,
    Duration retryDelay = _tokenRetryDelay,
  }) async {
    if (_isApplePlatform) {
      final apnsToken = await getApnsToken(
        retries: retries,
        retryDelay: retryDelay,
      );
      if (apnsToken == null) {
        _log.e('No FCM token: APNs token never arrived');
        return null;
      }
    }

    for (var attempt = 1; attempt <= retries; attempt++) {
      try {
        // On web, pass your VAPID key here: getToken(vapidKey: '...').
        final fcmToken = await _messaging.getToken();
        if (fcmToken != null) {
          _log.i('FCM token acquired');
          return fcmToken;
        }
        _log.w('FCM token null (attempt $attempt/$retries)');
      } catch (error, stackTrace) {
        _log.w(
          'FCM token failed (attempt $attempt/$retries)',
          error: error,
          stackTrace: stackTrace,
        );
      }
      if (attempt < retries) {
        await Future<void>.delayed(retryDelay * attempt);
      }
    }

    _log.e('No FCM token after $retries attempts');
    return null;
  }

  /// The raw APNs token — iOS and macOS only, null everywhere else.
  ///
  /// Polled, because registration is still in flight for a moment after the
  /// permission prompt. [getDeviceToken] already waits for it.
  Future<String?> getApnsToken({
    int retries = _tokenRetries,
    Duration retryDelay = _tokenRetryDelay,
  }) async {
    if (!_isApplePlatform) return null;

    for (var attempt = 1; attempt <= retries; attempt++) {
      try {
        final apnsToken = await _messaging.getAPNSToken();
        if (apnsToken != null) {
          _log.i('APNs token acquired');
          return apnsToken;
        }
        _log.w('APNs token not ready (attempt $attempt/$retries)');
      } catch (error, stackTrace) {
        _log.w(
          'APNs token failed (attempt $attempt/$retries)',
          error: error,
          stackTrace: stackTrace,
        );
      }
      if (attempt < retries) {
        await Future<void>.delayed(retryDelay * attempt);
      }
    }

    _log.w(
      'No APNs token after $retries attempts. Has requestPermissions() been '
      'called and accepted? If it has, check the Push Notifications capability '
      'in Xcode and the APNs key in the Firebase console.',
    );
    return null;
  }

  Future<void> init() async {
    if (_initialized) return;

    // Safe if Firebase was already initialized elsewhere (e.g. Crashlytics).
    // Pass DefaultFirebaseOptions.currentPlatform after `flutterfire configure`.
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }

    FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);

    // iOS: show the system banner while the app is in the foreground.
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Set when a notification opened the app from a terminated state.
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) _onMessageOpened(initialMessage);

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpened);

    _messaging.onTokenRefresh.listen((token) {
      _log.i('Token refreshed');
      // TODO: send the new token to your backend.
    });

    _initialized = true;
    _log.i('Initialized');
  }

  /// Ask for push permission — call it after onboarding, not on boot.
  ///
  /// True when granted, or provisionally granted on iOS. On Apple platforms
  /// APNs hands out no token until this has been accepted, so ask before
  /// reading [getDeviceToken].
  Future<bool> requestPermissions() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  /// Receive messages sent to a topic (server side: send to /topics/topic).
  Future<void> subscribeToTopic(String topic) =>
      _messaging.subscribeToTopic(topic);

  Future<void> unsubscribeFromTopic(String topic) =>
      _messaging.unsubscribeFromTopic(topic);

  void _onForegroundMessage(RemoteMessage message) {
    _log.i(
      'Foreground message | title: ${message.notification?.title}',
    );
    // Android shows no system notification for foreground messages — show one
    // yourself with the local NotificationService if you generated it.
  }

  void _onMessageOpened(RemoteMessage message) {
    _log.i('Opened from notification | data: ${message.data}');
    // TODO: navigate based on message.data.
  }
}
''';

  /// Returns the generated mediaService template.
  static String mediaService() => '''
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import 'permission_service.dart';

$_mediaServiceBody''';

  static const String _mediaServiceBody =
      r'''/// Picks images, videos and files, asking for the permission each one needs.
///
/// A pick the user was not allowed to make returns null, the same as a
/// cancel. To tell them apart, and to offer the settings for a blocked
/// permission, read `PermissionService.status` after a null.
class MediaService {
  MediaService(this._permissionService);

  final PermissionService _permissionService;
  final ImagePicker _imagePicker = ImagePicker();

  /// Pick an image from gallery or camera.
  Future<File?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
  }) async {
    if (source == ImageSource.camera) {
      final status = await _permissionService.request(Permission.camera);
      if (!status.isGranted) {
        return null;
      }
    } else if (Platform.isAndroid || Platform.isIOS) {
      final status = await _permissionService.request(Permission.photos);
      if (!status.isGranted) {
        return null;
      }
    }

    final XFile? file = await _imagePicker.pickImage(
      source: source,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      imageQuality: imageQuality,
    );

    return file != null ? File(file.path) : null;
  }

  /// Pick multiple images from gallery.
  Future<List<File>?> pickMultiImage({
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
  }) async {
    if (Platform.isAndroid || Platform.isIOS) {
      final status = await _permissionService.request(Permission.photos);
      if (!status.isGranted) {
        return null;
      }
    }

    final List<XFile> files = await _imagePicker.pickMultiImage(
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      imageQuality: imageQuality,
    );

    return files.map((file) => File(file.path)).toList();
  }

  /// Pick a video from gallery or camera.
  Future<File?> pickVideo({
    required ImageSource source,
    Duration? maxDuration,
  }) async {
    if (source == ImageSource.camera) {
      final status = await _permissionService.request(Permission.camera);
      if (!status.isGranted) {
        return null;
      }
    } else if (Platform.isAndroid || Platform.isIOS) {
      final status = await _permissionService.request(Permission.photos);
      if (!status.isGranted) {
        return null;
      }
    }

    final XFile? file = await _imagePicker.pickVideo(
      source: source,
      maxDuration: maxDuration,
    );

    return file != null ? File(file.path) : null;
  }

  /// Pick one or more files from the device.
  Future<List<File>?> pickFiles({
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    bool allowMultiple = false,
  }) async {
    if (Platform.isAndroid) {
      final status = await _permissionService.request(Permission.photos);
      if (!status.isGranted) {
        return null;
      }
    }

    // A cancelled dialog is an empty list.
    final List<PlatformFile> files;
    if (allowMultiple) {
      files = await FilePicker.pickFiles(
        type: type,
        allowedExtensions: allowedExtensions,
      );
    } else {
      final PlatformFile? file = await FilePicker.pickFile(
        type: type,
        allowedExtensions: allowedExtensions,
      );
      files = file == null ? const [] : [file];
    }

    // `path` is null for a file not on local disk (web, cloud documents); read
    // those with `readAsBytes` or `xFile`.
    return files
        .where((file) => file.path != null)
        .map((file) => File(file.path!))
        .toList();
  }
}
''';

  /// Returns the generated launchUrlService template.
  static String launchUrlService() => '''
import 'package:url_launcher/url_launcher.dart';

import '../../core/security/validation_service.dart';

$_launchUrlServiceBody''';

  static const String _launchUrlServiceBody = r'''class UrlLauncherService {
  UrlLauncherService();

  /// Launch a URL string.
  Future<void> launch(String url, {LaunchMode? mode}) async {
    // InputType.url allows only http/https.
    final ValidationResult res = ValidationService.validate(
      url,
      inputType: InputType.url,
    );

    if (!res.isValid) return;

    final uri = Uri.parse(res.sanitizedValue);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: mode ?? LaunchMode.externalApplication);
      } else {
        await launchUrl(uri, mode: LaunchMode.inAppWebView);
      }
    } catch (e) {
      // error feedback
    }
  }
}
''';

  /// `lib/core/services/preferences_service.dart` — the app's small,
  /// non-secret settings, loaded before `runApp` so they read synchronously.
  static String preferencesService() => '''
import 'package:shared_preferences/shared_preferences.dart';

/// Small, non-secret settings (theme mode, onboarding flags). Tokens belong in
/// `core/security/secure_storage.dart`.
///
/// Loaded before `runApp`, so every read is synchronous.
class PreferencesService {
  PreferencesService._(this._prefs);

  final SharedPreferencesWithCache _prefs;

  /// Reads the stored values into memory.
  static Future<PreferencesService> create() async => PreferencesService._(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    ),
  );

  String? getString(String key) => _prefs.getString(key);

  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  bool? getBool(String key) => _prefs.getBool(key);

  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  Future<void> remove(String key) => _prefs.remove(key);
}
''';

  /// Returns the generated connectivityService template.
  ///
  /// The service itself is registered in the locator in both stacks. Riverpod
  /// additionally gets `hasInternetProvider` over it and bloc a
  /// `ConnectivityCubit` — connectivity *is* state, and a widget wants to
  /// watch it rather than resolve it once.
  ///
  /// [withApiProbe] (a project with Dio) makes "online" mean the API answered
  /// a HEAD, not only that a network interface is up: wifi behind a captive
  /// portal, or a router with no uplink, reads as offline. A Firestore-only
  /// project keeps the interface check, since Firestore queues its own writes.
  static String connectivityService({
    StateManagement stateManagement = StateManagement.riverpod,
    bool withApiProbe = false,
  }) {
    final isBloc = stateManagement.isBloc;

    final imports = isBloc
        ? "import 'package:bloc/bloc.dart';\n"
        : "import 'package:flutter_riverpod/flutter_riverpod.dart';\n";
    final dioImport = withApiProbe ? "import 'package:dio/dio.dart';\n" : '';

    final holder = isBloc ? _connectivityCubit : _hasInternetProvider;

    final locatorImport = isBloc
        ? ''
        : "import '../../config/di/injector.dart';\n";
    final envImport = withApiProbe
        ? "import '../../config/env/app_env.dart';\n"
        : '';

    final checks = withApiProbe ? _probeChecks : _interfaceChecks;

    return '''
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
$dioImport$imports
$locatorImport${envImport}import '../utils/app_logger.dart';

final _log = appLogger.scoped('Connectivity');
$holder
${withApiProbe ? _probeClassHead : _interfaceClassHead}$checks$_connectivityServiceTail''';
  }

  static const String _hasInternetProvider = '''

/// The connection: the current state, then every change.
final hasInternetProvider = StreamProvider<bool>((ref) {
  return getIt<ConnectivityService>().hasInternetStream;
});
''';

  static const String _connectivityCubit = '''

/// The connection as bloc state: `true` while online. `OfflineGate` provides
/// it above the navigator. Starts online (fails open).
// ignore: prefer_file_naming_conventions
class ConnectivityCubit extends Cubit<bool> {
  ConnectivityCubit(this._service) : super(true) {
    _subscription = _service.hasInternetStream.listen(emit);
  }

  final ConnectivityService _service;
  late final StreamSubscription<bool> _subscription;

  /// Reads the connection again (the offline screen's retry).
  Future<void> recheck() async => emit(await _service.hasInternet());

  @override
  Future<void> close() {
    _subscription.cancel();
    return super.close();
  }
}
''';

  static const String _interfaceClassHead =
      r'''/// Whether the device has a network connection, and what to do when it comes
/// back. An interface is not a working internet, so requests still handle
/// `NetworkException`.
class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
''';

  static const String _probeClassHead =
      r'''/// Whether the API can be reached, and what to do when it can again.
///
/// An interface coming up is only the first check: the API then has to answer
/// a HEAD, so wifi behind a captive portal reads as offline. Requests still
/// handle `NetworkException`, since the connection can drop between the check
/// and the call.
class ConnectivityService {
  final Connectivity _connectivity = Connectivity();

  /// Any response counts, even a 404 or a 500: the server answered. Only a
  /// request that gets no response at all means offline.
  final Dio _probe = Dio(
    BaseOptions(
      connectTimeout: _probeTimeout,
      receiveTimeout: _probeTimeout,
      validateStatus: (_) => true,
    ),
  );

  static const _probeTimeout = Duration(seconds: 3);
''';

  static const String _interfaceChecks = r'''

  /// `true` while online: the current state, then each change (repeats dropped).
  Stream<bool> get hasInternetStream => _states().distinct();

  Stream<bool> _states() async* {
    yield await hasInternet();
    yield* _connectivity.onConnectivityChanged.map((results) {
      _log.d('$results');
      return _isOnline(results);
    });
  }

  Future<bool> hasInternet() async =>
      _isOnline(await _connectivity.checkConnectivity());
''';

  static const String _probeChecks = r'''

  /// `true` while online: the current state, then each change (repeats dropped).
  Stream<bool> get hasInternetStream => _states().distinct();

  Stream<bool> _states() async* {
    yield await hasInternet();
    yield* _connectivity.onConnectivityChanged.asyncMap((results) async {
      _log.d('$results');
      return _isOnline(results) && await _reachesApi();
    });
  }

  Future<bool> hasInternet() async =>
      _isOnline(await _connectivity.checkConnectivity()) && await _reachesApi();

  Future<bool> _reachesApi() async {
    try {
      await _probe.head<void>(AppEnv.baseUrl);
      return true;
    } on DioException catch (error) {
      _log.d('API unreachable: ${error.type}');
      return false;
    }
  }
''';

  static const String _connectivityServiceTail = r'''

  /// Runs [action] each time the device comes back online — only on the way
  /// back from offline, never on start. Sync what was saved while offline,
  /// retry what failed.
  ///
  /// `main.dart` has the app-wide hook. A feature that owns its own sync can
  /// subscribe too, and cancels the subscription when it goes away:
  ///
  /// ```dart
  /// _reconnect = getIt<ConnectivityService>().onReconnect(_repo.flushQueue);
  /// // in close() / dispose():
  /// _reconnect.cancel();
  /// ```
  StreamSubscription<bool> onReconnect(FutureOr<void> Function() action) {
    bool? previous;
    return hasInternetStream.listen((online) {
      final cameBack = previous == false && online;
      previous = online;
      if (!cameBack) return;
      // The action's errors are its own, but a failed sync must not vanish.
      unawaited(
        Future.sync(action).catchError((Object error, StackTrace stackTrace) {
          _log.e('Reconnect task failed', error: error, stackTrace: stackTrace);
        }),
      );
    });
  }

  static bool _isOnline(List<ConnectivityResult> results) =>
      !results.contains(ConnectivityResult.none);
}
''';

  /// Returns `core/services/app_lifecycle_service.dart`: foreground and
  /// background as streams, so the state holders that revalidate on return
  /// share one binding observer instead of each owning a listener.
  static String appLifecycleService() => r'''
import 'dart:async';

import 'package:flutter/widgets.dart';

/// The app moving between foreground and background, as streams any layer
/// can listen to.
///
/// The case it exists for is revalidating on return. While the app is in the
/// background, its state goes stale in ways it cannot see. A push is handled
/// in an isolate of its own that cannot reach the app's blocs or notifiers,
/// so a badge count or a list it should have refreshed is simply out of date.
/// On Android the process usually survives, so there is no cold start to
/// reload it either. Re-read when the app comes back:
///
/// ```dart
/// // In a notifier's build():
/// final sub = getIt<AppLifecycleService>()
///     .resumed
///     .where((away) => away > const Duration(seconds: 30))
///     .listen((_) => ref.invalidateSelf());
/// ref.onDispose(sub.cancel);
///
/// // In a bloc's constructor — cancel it in close():
/// _resumed = lifecycle.resumed.listen((_) => add(const UnreadStarted()));
/// ```
///
/// Registered as a lazy singleton in `config/di/core_module.dart`, so it
/// starts observing the first time something reads it.
class AppLifecycleService {
  AppLifecycleService() {
    _listener = AppLifecycleListener(onStateChange: _onStateChange);
  }

  late final AppLifecycleListener _listener;
  final _changes = StreamController<AppLifecycleState>.broadcast();
  final _resumed = StreamController<Duration>.broadcast();

  /// When the app last left the foreground, or null while it is in it.
  DateTime? _backgroundedAt;

  /// The state the binding last reported.
  AppLifecycleState? get current => WidgetsBinding.instance.lifecycleState;

  /// Every state change, as it happens.
  Stream<AppLifecycleState> get changes => _changes.stream;

  /// One event each time the app returns to the foreground, with how long it
  /// was away (timed from `hidden` / `paused`, not `inactive`).
  Stream<Duration> get resumed => _resumed.stream;

  void _onStateChange(AppLifecycleState state) {
    _changes.add(state);
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        _backgroundedAt ??= DateTime.now();
      case AppLifecycleState.resumed:
        final since = _backgroundedAt;
        _backgroundedAt = null;
        if (since != null) _resumed.add(DateTime.now().difference(since));
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  /// Stops observing and closes both streams. The locator calls it.
  void dispose() {
    _listener.dispose();
    _changes.close();
    _resumed.close();
  }
}
''';

  /// Returns `core/services/llm_service.dart`: an on-device language model
  /// (Gemma 4 E2B, LiteRT-LM) through flutter_edge_ai, downloaded on first
  /// run rather than bundled.
  static String llmService() => r'''
import 'dart:async';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

import 'edge_ai.dart';

/// The on-device language model: Gemma 4 E2B in the LiteRT-LM format, run by
/// flutter_edge_ai. Prompts and replies never leave the device.
///
/// The model is not in the app bundle: [install] downloads it (~2.6 GB) the
/// first time, and it stays on the device across launches. Check
/// [isInstalled] first to decide whether to show that download.
///
/// Android runs it from API 30 on arm64 devices only. On iOS a model this
/// size needs the increased-memory-limit entitlement, and the Simulator runs
/// it on the CPU.
class LlmService {
  /// The model to run. A catalog build is pinned to a Hugging Face commit and
  /// checked against its size, so a changed upload never reaches users. For
  /// more quality on newer phones, use `LiteRtLmModels.gemma4E4bIt.generic`.
  static final LiteRtLmVariant model = LiteRtLmModels.gemma4E2bIt.generic;

  /// The context window, prompt and reply together. Gemma 4's half-precision
  /// GPU path loses track of positions past 2048 tokens.
  static const int maxTokens = 2048;

  InferenceModel? _model;

  /// Whether the model file is already on the device.
  Future<bool> isInstalled() async {
    await ensureEdgeAi();
    return FlutterEdgeAi.isModelInstalled(model.file.installFilename);
  }

  /// Downloads the model, reporting 0–100 to [onProgress]. Returns at once
  /// when it is already installed.
  ///
  /// Runs as an Android foreground service with a notification: a download
  /// this size outlives the 9 minutes Android gives a background one.
  Future<void> install({void Function(int percent)? onProgress}) async {
    await ensureEdgeAi();
    await FlutterEdgeAi.installModelFromCatalog(model, foreground: true)
        .withProgress((percent) => onProgress?.call(percent))
        .install();
  }

  /// Starts a conversation. A chat keeps its own history, so open one per
  /// conversation and close it when the screen goes away.
  Future<InferenceChat> openChat() async {
    await ensureEdgeAi();
    final loaded = _model ??= await FlutterEdgeAi.getActiveModel(
      defaults: model.runtimeDefaults,
      maxTokens: maxTokens,
      // Text only: the vision and audio encoders cost memory nothing uses.
      supportImage: false,
      supportAudio: false,
    );
    return loaded.openChat();
  }

  /// Streams the reply to [message] in [chat], a piece at a time.
  Stream<String> reply(InferenceChat chat, String message) async* {
    await chat.addQueryChunk(Message.text(text: message, isUser: true));
    await for (final response in chat.generateChatResponseAsync()) {
      if (response is TextResponse) yield response.token;
    }
  }

  /// Frees the model's memory. The next [openChat] loads it again.
  Future<void> dispose() async {
    await _model?.close();
    _model = null;
  }
}
''';

  /// Returns the generated debouncerService template.
  static String debouncerService() => '''
import 'dart:async';

$_debouncerServiceBody''';

  static const String _debouncerServiceBody = r'''class DebouncerService {
  final Duration delay;
  Timer? _timer;

  DebouncerService({this.delay = const Duration(milliseconds: 500)});

  void run(void Function() action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void dispose() {
    _timer?.cancel();
  }
}
''';

  /// Returns the generated permissionService template.
  static String permissionService() => '''
import 'package:permission_handler/permission_handler.dart';

$_permissionServiceBody''';

  static const String _permissionServiceBody =
      r'''/// Where a device permission stands, as a screen needs to tell it apart.
enum DevicePermissionStatus {
  /// Granted, including iOS's limited photo access and provisional
  /// notifications.
  granted,

  /// Not granted yet — asking again shows the system prompt.
  denied,

  /// Refused for good, or restricted by the device's owner: only the system
  /// settings can grant it now. Offer [PermissionService.openSettings].
  blocked;

  /// Whether the app may use the permission now.
  bool get isGranted => this == granted;
}

/// Reads and requests runtime permissions.
///
/// It never opens the system settings on its own: a
/// [DevicePermissionStatus.blocked] result goes back to the screen, which
/// decides whether to explain and offer [openSettings].
class PermissionService {
  /// Where [permission] stands, without asking.
  Future<DevicePermissionStatus> status(Permission permission) async =>
      _statusOf(await permission.status);

  /// Shows the system prompt for [permission] when it can still be asked, and
  /// returns where it stands afterwards. A permission already granted or
  /// blocked comes back as it is, with no prompt.
  Future<DevicePermissionStatus> request(Permission permission) async =>
      _statusOf(await permission.request());

  /// Opens this app's page in the system settings, where a blocked permission
  /// is granted. It returns once the page is open, not when the user comes
  /// back — read [status] again on resume.
  Future<bool> openSettings() => openAppSettings();

  static DevicePermissionStatus _statusOf(PermissionStatus status) =>
      switch (status) {
        PermissionStatus.granted ||
        PermissionStatus.limited ||
        PermissionStatus.provisional => DevicePermissionStatus.granted,
        PermissionStatus.permanentlyDenied ||
        PermissionStatus.restricted => DevicePermissionStatus.blocked,
        PermissionStatus.denied => DevicePermissionStatus.denied,
      };
}
''';
}
