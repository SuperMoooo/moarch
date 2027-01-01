import '../../utils/dart_source.dart';

/// The tests a project starts with: the behaviour of the network and session
/// code `init` writes, which no screen test would notice breaking.
abstract final class ProjectTestTemplates {
  /// Where [dioClientTest] lives in a project.
  static const String dioClientTestPath =
      'test/unit/core/network/dio_client_test.dart';

  /// Where [authRepositoryTest] lives in a project.
  static const String authRepositoryTestPath =
      'test/unit/features/auth/auth_repository_test.dart';

  /// Where [authRedirectTest] lives in a project.
  static const String authRedirectTestPath =
      'test/unit/config/router/auth_redirect_test.dart';

  /// Where [purchaseServiceTest] lives in a project.
  static const String purchaseServiceTestPath =
      'test/unit/core/services/purchase_service_test.dart';

  /// Where `authRedirect` sends each kind of session.
  static String authRedirectTest({required String projectName}) =>
      '''
import 'package:flutter_test/flutter_test.dart';
import 'package:$projectName/config/router/app_routes.dart';
import 'package:$projectName/config/router/auth_redirect.dart';

void main() {
  String? redirect(SessionStatus session, String location) =>
      authRedirect(session, Uri.parse(location));

  test('waits on the splash while the session is restored', () {
    expect(redirect(SessionStatus.restoring, AppRoutes.splash), isNull);
    expect(
      redirect(SessionStatus.restoring, '/orders/42?tab=items'),
      '/splash?from=%2Forders%2F42%3Ftab%3Ditems',
    );
  });

  test('sends a signed-out user to login, and back once signed in', () {
    final login = redirect(SessionStatus.signedOut, '/orders/42?tab=items')!;

    expect(login, startsWith(AppRoutes.login));
    expect(redirect(SessionStatus.signedIn, login), '/orders/42?tab=items');
  });

  test('keeps the asked location from the splash through login', () {
    final splash = redirect(SessionStatus.restoring, '/orders/42')!;
    final login = redirect(SessionStatus.signedOut, splash)!;

    expect(login, startsWith(AppRoutes.login));
    expect(redirect(SessionStatus.signedIn, login), '/orders/42');
  });

  test('leaves a signed-out user on every public route', () {
    for (final route in AppRoutes.publicRoutes) {
      expect(redirect(SessionStatus.signedOut, route), isNull, reason: route);
    }
  });

  test('holds an unverified user until the address is verified', () {
    expect(
      redirect(SessionStatus.unverified, AppRoutes.home),
      AppRoutes.verifyEmail,
    );
    expect(redirect(SessionStatus.unverified, AppRoutes.verifyEmail), isNull);
    expect(
      redirect(SessionStatus.signedIn, AppRoutes.verifyEmail),
      AppRoutes.home,
    );
  });

  test('never leaves the app through ?from=', () {
    for (final from in ['//evil.example', 'https://evil.example']) {
      expect(
        redirect(SessionStatus.signedIn, '/login?from=\$from'),
        AppRoutes.home,
        reason: from,
      );
    }
  });
}
''';

  /// What `buildDioClient` sends again, and who gets the session token.
  static String dioClientTest({
    required String projectName,
    bool withAuthFeature = false,
  }) {
    final refresh = withAuthFeature ? ', refreshSession: refreshSession' : '';
    final refreshTests = withAuthFeature
        ? '''

  test('replays the call once after a refreshed session', () async {
    server.statuses.addAll([401, 200]);

    await buildClient().get<dynamic>('/orders');

    expect(refreshes, 1);
    expect(server.calls, 2);
  });

  test('replays an upload after a refreshed session', () async {
    server.statuses.addAll([401, 200]);

    await buildClient().post<dynamic>(
      '/photos',
      data: FormData.fromMap({
        'photo': MultipartFile.fromString('photo', filename: 'photo.png'),
      }),
    );

    expect(server.calls, 2);
  });

  test('hands back the 401 when the session cannot be refreshed', () async {
    server.statuses.add(401);
    refreshFailure = AppException.noInternet();

    await expectLater(
      buildClient().get<dynamic>('/orders'),
      throwsA(isA<DioException>()),
    );

    expect(server.calls, 1);
  });

  test('keeps the session when another server answers 401', () async {
    server.statuses.add(401);

    await expectLater(
      buildClient().get<dynamic>('https://files.test/upload'),
      throwsA(isA<DioException>()),
    );

    expect(refreshes, 0);
  });'''
        : '';
    return DartSource.format('''
import 'dart:typed_data';

${withAuthFeature ? "import 'package:$projectName/core/errors/app_exception.dart';\n" : ''}import 'package:$projectName/core/network/dio_client.dart';
import 'package:$projectName/core/security/secure_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockTokenStorage extends Mock implements TokenStorage {}

/// Answers with [statuses] in turn.
class _FakeServer implements HttpClientAdapter {
  final statuses = <int>[];
  int calls = 0;
  Object? authorization;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    authorization = options.headers['Authorization'];
    await requestStream?.drain<void>();
    return ResponseBody.fromString('{}', statuses[calls++]);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeServer server;
  late _MockTokenStorage tokens;${withAuthFeature ? '\n  late int refreshes;\n  AppException? refreshFailure;' : ''}

  setUp(() {
    server = _FakeServer();
    tokens = _MockTokenStorage();${withAuthFeature ? '\n    refreshes = 0;\n    refreshFailure = null;' : ''}
    when(() => tokens.accessToken).thenAnswer((_) async => 'token');
  });
${withAuthFeature ? '''

  Future<void> refreshSession() async {
    refreshes++;
    final failure = refreshFailure;
    if (failure != null) throw failure;
  }
''' : ''}
  Dio buildClient() => buildDioClient(tokens$refresh)
    ..options.baseUrl = 'https://api.test'
    ..httpClientAdapter = server;

  test('sends a failed read again', () async {
    server.statuses.addAll([503, 200]);

    await buildClient().get<dynamic>('/orders');

    expect(server.calls, 2);
  });

  test('never sends a write twice by itself', () async {
    server.statuses.add(503);

    await expectLater(
      buildClient().post<dynamic>('/orders'),
      throwsA(isA<DioException>()),
    );

    expect(server.calls, 1);
  });

  test('sends the session token to the API', () async {
    for (final url in ['/orders', 'https://api.test/orders']) {
      server.statuses.add(200);

      await buildClient().get<dynamic>(url);

      expect(server.authorization, 'Bearer token', reason: url);
    }
  });

  test('keeps the session token from every other server', () async {
    for (final url in [
      'https://files.test/upload',
      'https://api.test.evil.test/orders',
      'https://api.test:8443/orders',
      'http://api.test/orders',
    ]) {
      server.statuses.add(200);

      await buildClient().get<dynamic>(url);

      expect(server.authorization, isNull, reason: url);
    }
  });$refreshTests
}
''');
  }

  /// When `AuthRepository` keeps the session and when it ends it.
  static String authRepositoryTest({
    required String projectName,
    bool withPushNotifications = false,
    bool withLocalCache = false,
    bool withZeroTapSignIn = false,
  }) {
    final mocks = [
      ('AuthRemoteDataSource', 'remote'),
      ('TokenStorage', 'tokens'),
      if (withPushNotifications) ('FirebaseNotificationsService', 'push'),
      if (withLocalCache) ('LocalCache', 'cache'),
      if (withZeroTapSignIn) ('SessionRestorer', 'restorer'),
    ];
    final imports = [
      if (withLocalCache) 'core/database/local_cache.dart',
      'core/errors/app_exception.dart',
      'core/security/secure_storage.dart',
      if (withPushNotifications)
        'core/services/firebase_notifications_service.dart',
      'features/auth/data/datasources/auth_remote_datasource.dart',
      'features/auth/data/models/auth_tokens_model.dart',
      'features/auth/data/repositories/auth_repository.dart',
      if (withZeroTapSignIn)
        'features/auth/data/repositories/session_restorer.dart',
    ].map((path) => "import 'package:$projectName/$path';").join('\n');
    return DartSource.format('''
import 'dart:async';

$imports
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

${mocks.map((mock) => 'class _Mock${mock.$1} extends Mock implements ${mock.$1} {}').join('\n\n')}

const _newTokens = AuthTokensModel(accessToken: 'new', refreshToken: 'new');

void main() {
${mocks.map((mock) => '  late _Mock${mock.$1} ${mock.$2};').join('\n')}
  late AuthRepository repository;

  setUp(() {
${mocks.map((mock) => '    ${mock.$2} = _Mock${mock.$1}();').join('\n')}
    repository = AuthRepository(${mocks.map((mock) => mock.$2).join(', ')});
    when(() => tokens.refreshToken).thenAnswer((_) async => 'old');
    when(tokens.clearSession).thenAnswer((_) async {});
    when(
      () => tokens.saveSession(
        accessToken: any(named: 'accessToken'),
        refreshToken: any(named: 'refreshToken'),
      ),
    ).thenAnswer((_) async {});
    when(() => remote.logout(refreshToken: any(named: 'refreshToken')))
        .thenAnswer((_) async {});${withLocalCache ? '\n    when(cache.clearAll).thenAnswer((_) async {});' : ''}${withZeroTapSignIn ? '\n    when(restorer.clearKey).thenAnswer((_) async {});\n    when(restorer.ensureKey).thenAnswer((_) async {});' : ''}
  });

  void answerRefresh(Future<AuthTokensModel> Function() answer) =>
      when(() => remote.refresh(refreshToken: any(named: 'refreshToken')))
          .thenAnswer((_) => answer());

  test('keeps the session while the server is down', () async {
    answerRefresh(
      () async => throw const ServerException(message: '', statusCode: 503),
    );

    expect(await repository.isLoggedIn(), isTrue);
    verifyNever(tokens.clearSession);
  });

  test('keeps the session while offline', () async {
    answerRefresh(() async => throw AppException.noInternet());

    expect(await repository.isLoggedIn(), isTrue);
    verifyNever(tokens.clearSession);
  });

  test('ends the session the server refuses, and says so', () async {
    answerRefresh(
      () async => throw const AuthException(message: '', statusCode: 401),
    );
    final sessionEnd = expectLater(repository.sessionChanges, emits(null));

    await expectLater(repository.refresh(), throwsA(isA<AppException>()));

    verify(tokens.clearSession).called(1);
    await sessionEnd;
  });

  test('stays signed out when a refresh answers after the sign-out', () async {
    final answer = Completer<AuthTokensModel>();
    answerRefresh(() => answer.future);
    final refresh = expectLater(
      repository.refresh(),
      throwsA(isA<AppException>()),
    );
    await pumpEventQueue();

    await repository.logout();
    answer.complete(_newTokens);

    await refresh;
    verifyNever(
      () => tokens.saveSession(
        accessToken: any(named: 'accessToken'),
        refreshToken: any(named: 'refreshToken'),
      ),
    );
  });
}
''');
  }

  /// What `AuthRepository` over Firebase does before it signs out or deletes.
  static String firebaseAuthRepositoryTest({
    required String projectName,
    bool withFirestore = false,
    bool withPushNotifications = false,
    bool withLocalCache = false,
  }) {
    final mocks = [
      ('AuthRemoteDataSource', 'remote'),
      if (withPushNotifications) ('FirebaseNotificationsService', 'push'),
      if (withLocalCache) ('LocalCache', 'cache'),
    ];
    final imports = [
      if (withLocalCache) 'core/database/local_cache.dart',
      'core/errors/app_exception.dart',
      if (withPushNotifications)
        'core/services/firebase_notifications_service.dart',
      'features/auth/data/datasources/auth_remote_datasource.dart',
      'features/auth/data/models/auth_user_model.dart',
      'features/auth/data/repositories/auth_repository.dart',
    ].map((path) => "import 'package:$projectName/$path';").join('\n');
    final pushTests = withPushNotifications
        ? '''

  test('takes this device off the user before signing out', () async {
    when(push.unregister).thenAnswer((_) async => 'device');

    await repository.logout();

    verifyInOrder([
      () => remote.removeDeviceToken(userId: 'u1', token: 'device'),
      remote.logout,
    ]);
  });

  test('signs out when the device cannot be unregistered', () async {
    when(push.unregister).thenThrow(AppException.noInternet());

    await repository.logout();

    verify(remote.logout).called(1);
  });'''
        : '';
    return DartSource.format('''
$imports
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

${mocks.map((mock) => 'class _Mock${mock.$1} extends Mock implements ${mock.$1} {}').join('\n\n')}

class _MockUser extends Mock implements AuthUserModel {}

void main() {
${mocks.map((mock) => '  late _Mock${mock.$1} ${mock.$2};').join('\n')}
  late AuthRepository repository;

  setUp(() {
${mocks.map((mock) => '    ${mock.$2} = _Mock${mock.$1}();').join('\n')}
    repository = AuthRepository(${mocks.map((mock) => mock.$2).join(', ')});
    final user = _MockUser();
    when(() => user.id).thenReturn('u1');
    when(() => remote.currentUser).thenReturn(user);
    when(remote.prepareDeletion).thenAnswer((_) async {});
    when(remote.delete).thenAnswer((_) async {});
    when(remote.logout).thenAnswer((_) async {});${withFirestore ? '\n    when(() => remote.deleteProfile(any())).thenAnswer((_) async {});' : ''}${withPushNotifications ? '''

    when(
      () => remote.removeDeviceToken(
        userId: any(named: 'userId'),
        token: any(named: 'token'),
      ),
    ).thenAnswer((_) async {});''' : ''}${withLocalCache ? '\n    when(cache.clearAll).thenAnswer((_) async {});' : ''}
  });

  test('deletes nothing when Firebase will not delete the account', () async {
    when(remote.prepareDeletion).thenThrow(AppException.sessionExpired());

    await expectLater(
      repository.deleteAccount(),
      throwsA(isA<AppException>()),
    );

    verifyNever(remote.delete);${withFirestore ? '\n    verifyNever(() => remote.deleteProfile(any()));' : ''}
  });

  test('deletes the account once Firebase allows it', () async {
    await repository.deleteAccount();

    verifyInOrder([
      remote.prepareDeletion,${withFirestore ? "\n      () => remote.deleteProfile('u1')," : ''}
      remote.delete,
    ]);
  });$pushTests
}
''');
  }

  /// Which purchases `PurchaseService` delivers and which it finishes.
  static String purchaseServiceTest({required String projectName}) =>
      DartSource.format('''
import 'dart:async';

import 'package:$projectName/core/services/purchase_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

class _MockStore extends Mock implements InAppPurchase {}

class _MockGooglePlay extends Mock
    implements InAppPurchaseAndroidPlatformAddition {}

class _MockGooglePurchase extends Mock implements GooglePlayPurchaseDetails {}

final _receipt = PurchaseVerificationData(
  localVerificationData: 'receipt',
  serverVerificationData: 'receipt',
  source: 'store',
);

void main() {
  late _MockDio dio;
  late _MockStore store;
  late StreamController<List<PurchaseDetails>> purchases;
  late PurchaseService service;
  late List<PurchaseDetails> delivered;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    dio = _MockDio();
    store = _MockStore();
    purchases = StreamController();
    when(() => store.purchaseStream).thenAnswer((_) => purchases.stream);
    service = PurchaseService(dio, store: store);
    delivered = [];
    service.delivered.listen(delivered.add);
  });

  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    await service.dispose();
    await purchases.close();
  });

  void answerVerification(Future<Object?> Function() valid) => when(
    () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
  ).thenAnswer(
    (_) async => Response(
      requestOptions: RequestOptions(),
      data: {'valid': await valid()},
    ),
  );

  PurchaseDetails purchase({
    PurchaseStatus status = PurchaseStatus.purchased,
  }) => PurchaseDetails(
    productID: 'premium',
    verificationData: _receipt,
    transactionDate: null,
    status: status,
  )..pendingCompletePurchase = true;

  Future<void> receive(PurchaseDetails purchase) async {
    when(() => store.completePurchase(purchase)).thenAnswer((_) async {});
    service.start();
    purchases.add([purchase]);
    await pumpEventQueue();
  }

  test('delivers and finishes a purchase the backend accepts', () async {
    answerVerification(() async => true);
    final bought = purchase();

    await receive(bought);

    expect(delivered, [bought]);
    verify(() => store.completePurchase(bought)).called(1);
  });

  test('finishes a purchase the backend refuses, undelivered', () async {
    answerVerification(() async => false);
    final bought = purchase();

    await receive(bought);

    expect(delivered, isEmpty);
    verify(() => store.completePurchase(bought)).called(1);
  });

  test('leaves a purchase unfinished until the backend answers', () async {
    answerVerification(
      () async => throw DioException(requestOptions: RequestOptions()),
    );
    final bought = purchase();

    await receive(bought);

    expect(delivered, isEmpty);
    verifyNever(() => store.completePurchase(bought));
  });

  test('leaves a payment that is still pending alone', () async {
    final waiting = purchase(status: PurchaseStatus.pending);

    await receive(waiting);

    verifyNever(() => store.completePurchase(waiting));
  });

  test('takes up what Google Play has left unfinished', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    answerVerification(() async => true);
    final googlePlay = _MockGooglePlay();
    final unfinished = _googlePurchase(isFinished: false);
    final finished = _googlePurchase(isFinished: true);
    when(
      () => store.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>(),
    ).thenReturn(googlePlay);
    when(googlePlay.queryPastPurchases).thenAnswer(
      (_) async => QueryPurchaseDetailsResponse(
        pastPurchases: [unfinished, finished],
      ),
    );
    when(() => store.completePurchase(unfinished)).thenAnswer((_) async {});

    service.start();
    await pumpEventQueue();

    expect(delivered, [unfinished]);
    verify(() => store.completePurchase(unfinished)).called(1);
  });
}

GooglePlayPurchaseDetails _googlePurchase({required bool isFinished}) {
  final purchase = _MockGooglePurchase();
  when(() => purchase.productID).thenReturn('premium');
  when(() => purchase.status).thenReturn(PurchaseStatus.purchased);
  when(() => purchase.verificationData).thenReturn(_receipt);
  when(() => purchase.pendingCompletePurchase).thenReturn(!isFinished);
  return purchase;
}
''');
}
