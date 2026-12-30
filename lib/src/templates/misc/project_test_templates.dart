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

  /// What `buildDioClient` sends again and what it does not.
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

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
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
}
