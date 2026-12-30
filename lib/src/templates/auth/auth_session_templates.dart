import '../../utils/dart_source.dart';
import 'auth_options.dart';

/// `features/auth/presentation/shared/`: who is signed in, for the router and
/// every screen. It follows the repository's `sessionChanges`, so the screens
/// that start a session only call the repository.
abstract final class AuthSessionTemplates {
  /// `auth_state.dart`.
  static String state(AuthOptions options) =>
      options.isBloc ? _blocState(options) : _riverpodState(options);

  /// `auth_notifier.dart` (Riverpod).
  static String notifier(AuthOptions options) => DartSource.format('''
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../config/di/injector.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/action_notifier.dart';
import '../../../../core/utils/app_logger.dart';
import '../../data/models/${options.userFile}';
import '../../data/repositories/auth_repository.dart';
import 'auth_state.dart';

final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

/// The session. Signing in and up belong to their own screens: they call the
/// repository, and this follows it.
class AuthNotifier extends AsyncNotifier<AuthState>
    with ActionNotifierMixin<AuthState> {
  AuthRepository get _repo => getIt<AuthRepository>();

  @override
  FutureOr<AuthState> build() async {
    final changes = _repo.sessionChanges.listen(
      (user) => state = AsyncData(_stateFrom(user)),
    );
    ref.onDispose(changes.cancel);

    try {
      if (!await _repo.isLoggedIn()) return const AuthState();
      final user = await _loadUser();
${options.withPushNotifications ? '      _syncDeviceToken();\n' : ''}      return AuthState(authenticated: true, user: user);
    } on AuthException {
      return const AuthState();
    } catch (error, stackTrace) {
      // A session that cannot be read is no session: the user signs in again.
      appLogger.e('Session not read', error: error, stackTrace: stackTrace);
      return const AuthState();
    }
  }

  /// Reads the signed-in user again, after the profile changed or when the app
  /// started offline and [AuthState.user] is still null.
  Future<void> reloadUser() => runAction(() => _repo.reloadUser());

  Future<void> logout() => runAction(() => _repo.logout());

  Future<void> deleteAccount() => runAction(() => _repo.deleteAccount());

  AuthState _stateFrom(${options.userClass}? user) {
    if (user == null) {
${options.withPushNotifications ? '      _isDeviceTokenSynced = false;\n' : ''}      return const AuthState();
    }
${options.withPushNotifications ? '    _syncDeviceToken();\n' : ''}    return AuthState(authenticated: true, user: user);
  }

${_loadUser(options)}${_syncDeviceToken(options)}}
''');

  /// `auth_event.dart` (bloc).
  static String event(AuthOptions options) =>
      '''
import 'package:equatable/equatable.dart';

import '../../data/models/${options.userFile}';

/// Everything that can happen to the session.
sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

/// App start: restore the session.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// The repository's session changed: [user] is signed in, or nobody is.
final class AuthSessionChanged extends AuthEvent {
  const AuthSessionChanged(this.user);

  final ${options.userClass}? user;

  @override
  List<Object?> get props => [user];
}

/// Read the signed-in user again, after the profile changed or an offline
/// start.
final class AuthUserReloadRequested extends AuthEvent {
  const AuthUserReloadRequested();
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

final class AuthAccountDeleted extends AuthEvent {
  const AuthAccountDeleted();
}
''';

  /// `auth_bloc.dart` (bloc).
  static String bloc(AuthOptions options) {
    final droppable = options.withConcurrency
        ? ', transformer: droppable()'
        : '';
    return DartSource.format('''
import 'dart:async';

import 'package:bloc/bloc.dart';
${options.withConcurrency ? "import 'package:bloc_concurrency/bloc_concurrency.dart';\n" : ''}
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/app_logger.dart';
import '../../data/models/${options.userFile}';
import '../../data/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// The session. Signing in and up belong to their own screens: they call the
/// repository, and this follows it.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repo) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthSessionChanged>(_onSessionChanged);
    on<AuthUserReloadRequested>(_onUserReload$droppable);
    on<AuthLogoutRequested>(_onLogout$droppable);
    on<AuthAccountDeleted>(_onDeleteAccount$droppable);
    _sessionChanges = _repo.sessionChanges.listen(
      (user) => add(AuthSessionChanged(user)),
    );
  }

  final AuthRepository _repo;
  late final StreamSubscription<${options.userClass}?> _sessionChanges;

  @override
  Future<void> close() async {
    await _sessionChanges.cancel();
    return super.close();
  }

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    try {
      if (!await _repo.isLoggedIn()) {
        emit(const AuthUnauthenticated());
        return;
      }
      final user = await _loadUser();
${options.withPushNotifications ? '      _syncDeviceToken();\n' : ''}      emit(AuthAuthenticated(user: user));
    } on AuthException {
      emit(const AuthUnauthenticated());
    } catch (error, stackTrace) {
      // A session that cannot be read is no session: the user signs in again.
      appLogger.e('Session not read', error: error, stackTrace: stackTrace);
      emit(const AuthUnauthenticated());
    }
  }

  void _onSessionChanged(AuthSessionChanged event, Emitter<AuthState> emit) {
    final user = event.user;
    if (user == null) {
${options.withPushNotifications ? '      _isDeviceTokenSynced = false;\n' : ''}      emit(const AuthUnauthenticated());
      return;
    }
${options.withPushNotifications ? '    _syncDeviceToken();\n' : ''}    emit(AuthAuthenticated(user: user));
  }

  Future<void> _onUserReload(
    AuthUserReloadRequested event,
    Emitter<AuthState> emit,
  ) => _runInSession(emit, () => _repo.reloadUser());

  Future<void> _onLogout(AuthLogoutRequested event, Emitter<AuthState> emit) =>
      _runInSession(emit, () => _repo.logout());

  Future<void> _onDeleteAccount(
    AuthAccountDeleted event,
    Emitter<AuthState> emit,
  ) => _runInSession(emit, () => _repo.deleteAccount());

  /// Runs [action], putting a failure on the session, which it does not end.
  Future<void> _runInSession(
    Emitter<AuthState> emit,
    Future<void> Function() action,
  ) async {
    final before = state;
    if (before is! AuthAuthenticated) return;
    emit(AuthAuthenticated(user: before.user));
    try {
      await action();
    } on AppException catch (e) {
      final session = state;
      if (session is! AuthAuthenticated) return;
      emit(AuthAuthenticated(user: session.user, errorMessage: e.message));
    }
  }

${_loadUser(options)}${_syncDeviceToken(options)}}
''');
  }

  static String _loadUser(AuthOptions options) =>
      '''
  /// The signed-in user, or null when they could not be loaded: being offline
  /// does not sign anyone out.
  Future<${options.userClass}?> _loadUser() async {
    try {
      return await _repo.me();
    } on AuthException {
      rethrow;
    } on AppException catch (e) {
      appLogger.w('Signed-in user not loaded', error: e);
      return null;
    }
  }
''';

  static String _syncDeviceToken(AuthOptions options) =>
      !options.withPushNotifications
      ? ''
      : '''

  bool _isDeviceTokenSynced = false;

  /// Once per session: the token can change across a reinstall or a restore.
  void _syncDeviceToken() {
    if (_isDeviceTokenSynced) return;
    _isDeviceTokenSynced = true;
    unawaited(_repo.syncDeviceToken());
  }
''';

  static String _emailVerified(AuthOptions options) =>
      options.withEmailVerification ? 'user?.emailVerified ?? true' : 'true';

  static String _riverpodState(AuthOptions options) =>
      '''
import '../../../../core/utils/action_notifier.dart';
import '../../data/models/${options.userFile}';

/// Whether the app has a session.
class AuthState implements ActionState<AuthState> {
  const AuthState({
    this.authenticated = false,
    this.user,
    this.isLoadingAction = false,
    this.error,
  });

  final bool authenticated;

  /// The signed-in user, or null when the app started offline.
  final ${options.userClass}? user;

  final bool isLoadingAction;

  /// Whether the address is verified.
  bool get emailVerified => ${_emailVerified(options)};

  /// One-shot: cleared by any copyWith that omits it.
  final String? error;

  AuthState copyWith({bool? isLoadingAction, String? error}) {
    return AuthState(
      authenticated: authenticated,
      user: user,
      isLoadingAction: isLoadingAction ?? this.isLoadingAction,
      error: error,
    );
  }

  @override
  AuthState copyWithLoading({required bool isLoading}) =>
      copyWith(isLoadingAction: isLoading);

  @override
  AuthState copyWithError(String message) => copyWith(error: message);
}
''';

  static String _blocState(AuthOptions options) =>
      '''
import 'package:equatable/equatable.dart';

import '../../data/models/${options.userFile}';

/// Whether the app has a session.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const [];
}

/// Session restore is still running.
final class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Signed in.
final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated({this.user, this.errorMessage});

  /// The signed-in user, or null when the app started offline.
  final ${options.userClass}? user;

  /// Why the last logout, reload or account deletion failed.
  final String? errorMessage;

  /// Whether the address is verified.
  bool get emailVerified => ${_emailVerified(options)};

  @override
  List<Object?> get props => [user, errorMessage];
}

/// Signed out.
final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}
''';
}
