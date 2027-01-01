import '../../utils/dart_source.dart';
import 'auth_options.dart';

/// One of the auth feature's screens.
enum AuthScreen {
  /// Signs in.
  login('login', 'Login'),

  /// Creates the account.
  register('register', 'Register'),

  /// Asks for a password reset.
  forgotPassword('forgot_password', 'ForgotPassword'),

  /// Holds a signed-in user until their address is verified.
  verifyEmail('verify_email', 'VerifyEmail'),

  /// Shows who is signed in, and ends the session or the account.
  account('account', 'Account'),

  /// Sets a new password with the current one.
  changePassword('change_password', 'ChangePassword'),

  /// Moves the account to another address.
  changeEmail('change_email', 'ChangeEmail');

  const AuthScreen(this.file, this.className);

  /// Its folder under `presentation/`, and the start of its file names.
  final String file;

  /// The start of its class names.
  final String className;

  /// The start of its variable names.
  String get varName => className[0].toLowerCase() + className.substring(1);
}

/// The state and the notifier or bloc of each auth screen. They call the
/// repository; the session follows it, and the router the session.
abstract final class AuthScreenTemplates {
  /// `<screen>_state.dart`.
  static String state(AuthScreen screen, AuthOptions options) {
    final flags = _flags(screen, options);
    return options.isBloc
        ? _blocState(screen, flags)
        : _riverpodState(screen, flags);
  }

  /// `<screen>_notifier.dart` (Riverpod).
  static String notifier(AuthScreen screen, AuthOptions options) {
    final cls = screen.className;
    final provider = '${screen.varName}NotifierProvider';
    final actions = _actions(screen, options);
    return DartSource.format('''
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../config/di/injector.dart';
import '../../../../core/utils/action_notifier.dart';
import '../../data/repositories/auth_repository.dart';
import '${screen.file}_state.dart';

final $provider =
    AsyncNotifierProvider.autoDispose<${cls}Notifier, ${cls}State>(${cls}Notifier.new);

class ${cls}Notifier extends AsyncNotifier<${cls}State>
    with ActionNotifierMixin<${cls}State> {
  AuthRepository get _repo => getIt<AuthRepository>();

  @override
  FutureOr<${cls}State> build() => const ${cls}State();

${[for (final action in actions) action.asMethod()].join('\n')}${_hasCode(screen, options) ? '''

  /// Back to asking for the address.
  void ${_returnToAddress(screen).method}() =>
      state = AsyncData(state.requireValue.copyWith(isCodeSent: false));
''' : ''}}
''');
  }

  /// `<screen>_event.dart` (bloc).
  static String event(AuthScreen screen, AuthOptions options) {
    final base = '${screen.className}Event';
    return DartSource.format('''
import 'package:equatable/equatable.dart';

sealed class $base extends Equatable {
  const $base();

  @override
  List<Object?> get props => const [];
}

${[for (final action in _actions(screen, options)) action.asEvent(base)].join('\n')}${_hasCode(screen, options) ? '''

/// Back to asking for the address.
final class ${_returnToAddress(screen).event} extends $base {
  const ${_returnToAddress(screen).event}();
}
''' : ''}''');
  }

  /// `<screen>_bloc.dart` (bloc).
  static String bloc(AuthScreen screen, AuthOptions options) {
    final cls = screen.className;
    final actions = _actions(screen, options);
    final droppable = options.withConcurrency
        ? ', transformer: droppable()'
        : '';
    return DartSource.format('''
import 'package:bloc/bloc.dart';
${options.withConcurrency ? "import 'package:bloc_concurrency/bloc_concurrency.dart';\n" : ''}
import '../../../../core/utils/app_status.dart';
import '../../data/repositories/auth_repository.dart';
import '${screen.file}_event.dart';
import '${screen.file}_state.dart';

class ${cls}Bloc extends Bloc<${cls}Event, ${cls}State>
    with ActionBlocMixin<${cls}Event, ${cls}State> {
  ${cls}Bloc(this._repo) : super(const ${cls}State()) {
${[for (final action in actions) '    on<${action.event}>(${action.handler}$droppable);'].join('\n')}${_hasCode(screen, options) ? '''

    on<${_returnToAddress(screen).event}>(
      (event, emit) => emit(state.copyWith(isCodeSent: false)),
    );''' : ''}
  }

  final AuthRepository _repo;

${[for (final action in actions) action.asHandler(cls)].join('\n')}}
''');
  }

  /// `<screen>_page.dart` (bloc).
  static String page(AuthScreen screen) {
    final cls = screen.className;
    return '''
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../config/di/injector.dart';
import '${screen.file}_bloc.dart';
import '${screen.file}_view.dart';

/// Owns the bloc: leaving the route closes it.
class ${cls}Page extends StatelessWidget {
  const ${cls}Page({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<${cls}Bloc>(),
      child: const ${cls}View(),
    );
  }
}
''';
  }

  /// The REST API emails a code this screen asks for; Firebase emails a link.
  static bool _hasCode(AuthScreen screen, AuthOptions options) =>
      !options.withFirebaseAuth &&
      (screen == AuthScreen.forgotPassword || screen == AuthScreen.changeEmail);

  static ({String method, String event}) _returnToAddress(AuthScreen screen) =>
      screen == AuthScreen.changeEmail
      ? (method: 'useAnotherEmail', event: 'ChangeEmailAddressReopened')
      : (method: 'changeEmail', event: 'ForgotPasswordEmailChangeRequested');

  /// Without a router nothing else closes the account screen at sign-out.
  static bool _canFinish(AuthScreen screen, AuthOptions options) =>
      switch (screen) {
        AuthScreen.forgotPassword ||
        AuthScreen.changePassword ||
        AuthScreen.changeEmail => true,
        AuthScreen.account => !options.withRouter,
        _ => false,
      };

  /// The screen's own fields, all booleans that start false.
  static List<({String name, String doc})> _flags(
    AuthScreen screen,
    AuthOptions options,
  ) => [
    if (_hasCode(screen, options))
      (name: 'isCodeSent', doc: 'The code was emailed: ask for it.'),
    if (_canFinish(screen, options))
      (name: 'isFinished', doc: 'Nothing is left to do here.'),
  ];

  static List<_AuthAction> _actions(AuthScreen screen, AuthOptions options) =>
      switch (screen) {
        AuthScreen.login => [
          const _AuthAction(
            method: 'login',
            event: 'LoginSubmitted',
            handler: '_onSubmitted',
            fields: ['email', 'password'],
            call: 'login',
          ),
          if (options.withGoogleSignIn)
            const _AuthAction(
              method: 'signInWithGoogle',
              event: 'LoginWithGoogleRequested',
              handler: '_onGoogle',
              call: 'signInWithGoogle',
            ),
          if (options.withAppleSignIn)
            const _AuthAction(
              method: 'signInWithApple',
              event: 'LoginWithAppleRequested',
              handler: '_onApple',
              call: 'signInWithApple',
            ),
        ],
        AuthScreen.register => const [
          _AuthAction(
            method: 'register',
            event: 'RegisterSubmitted',
            handler: '_onSubmitted',
            fields: ['email', 'password'],
            call: 'register',
          ),
        ],
        AuthScreen.forgotPassword => [
          if (options.withFirebaseAuth)
            const _AuthAction(
              method: 'requestLink',
              event: 'ForgotPasswordSubmitted',
              handler: '_onSubmitted',
              fields: ['email'],
              call: 'requestPasswordReset',
              message: 'Check your email for the reset link',
              changes: 'isFinished: true',
            )
          else ...const [
            _AuthAction(
              method: 'requestCode',
              event: 'ForgotPasswordCodeRequested',
              handler: '_onCodeRequested',
              fields: ['email'],
              call: 'requestPasswordReset',
              message: 'Check your email for the reset code',
              changes: 'isCodeSent: true',
            ),
            _AuthAction(
              method: 'resetPassword',
              event: 'ForgotPasswordSubmitted',
              handler: '_onSubmitted',
              fields: ['email', 'code', 'newPassword'],
              call: 'resetPassword',
              message: 'Password changed. Sign in with it.',
              changes: 'isFinished: true',
            ),
          ],
        ],
        AuthScreen.verifyEmail => [
          if (options.withFirebaseAuth)
            _AuthAction(
              method: 'checkVerification',
              event: 'VerifyEmailChecked',
              handler: '_onChecked',
              call: 'reloadUser',
              message: options.withEmailVerification
                  ? 'Not verified yet. Open the link in the email.'
                  : null,
              unless: options.withEmailVerification
                  ? 'user.emailVerified'
                  : null,
            )
          else
            const _AuthAction(
              method: 'verifyEmail',
              event: 'VerifyEmailSubmitted',
              handler: '_onSubmitted',
              fields: ['code'],
              call: 'verifyEmail',
              message: 'Email verified',
            ),
          const _AuthAction(
            method: 'resendEmail',
            event: 'VerifyEmailResendRequested',
            handler: '_onResendRequested',
            call: 'resendVerificationEmail',
            message: 'Verification email sent',
          ),
        ],
        AuthScreen.account => [
          const _AuthAction(
            method: 'changeName',
            event: 'AccountNameSubmitted',
            handler: '_onNameSubmitted',
            fields: ['name'],
            call: 'changeName',
            message: 'Name saved',
          ),
          const _AuthAction(
            method: 'reloadUser',
            event: 'AccountReloadRequested',
            handler: '_onReloadRequested',
            call: 'reloadUser',
          ),
          for (final (method, event, handler) in [
            ('logout', 'AccountLogoutRequested', '_onLogoutRequested'),
            if (!options.withFirebaseAuth)
              (
                'logoutEverywhere',
                'AccountLogoutEverywhereRequested',
                '_onLogoutEverywhereRequested',
              ),
            ('deleteAccount', 'AccountDeleted', '_onDeleted'),
          ])
            _AuthAction(
              method: method,
              event: event,
              handler: handler,
              call: method,
              changes: _canFinish(screen, options) ? 'isFinished: true' : null,
            ),
        ],
        AuthScreen.changePassword => const [
          _AuthAction(
            method: 'changePassword',
            event: 'ChangePasswordSubmitted',
            handler: '_onSubmitted',
            fields: ['currentPassword', 'newPassword'],
            call: 'changePassword',
            message: 'Password changed',
            changes: 'isFinished: true',
          ),
        ],
        AuthScreen.changeEmail => [
          if (options.withFirebaseAuth)
            const _AuthAction(
              method: 'requestLink',
              event: 'ChangeEmailSubmitted',
              handler: '_onSubmitted',
              fields: ['newEmail', 'password'],
              call: 'requestEmailChange',
              message: 'Open the link we sent to your new address',
              changes: 'isFinished: true',
            )
          else ...const [
            _AuthAction(
              method: 'requestCode',
              event: 'ChangeEmailCodeRequested',
              handler: '_onCodeRequested',
              fields: ['newEmail', 'password'],
              call: 'requestEmailChange',
              message: 'Check your new address for the code',
              changes: 'isCodeSent: true',
            ),
            _AuthAction(
              method: 'confirmChange',
              event: 'ChangeEmailSubmitted',
              handler: '_onSubmitted',
              fields: ['code'],
              call: 'confirmEmailChange',
              message: 'Email changed',
              changes: 'isFinished: true',
            ),
          ],
        ],
      };

  static String _riverpodState(
    AuthScreen screen,
    List<({String name, String doc})> flags,
  ) {
    final cls = '${screen.className}State';
    return DartSource.format('''
import '../../../../core/utils/action_notifier.dart';

class $cls implements ActionState<$cls> {
  const $cls({
    ${flags.map((flag) => 'this.${flag.name} = false,').join('\n')}
    this.isLoadingAction = false,
    this.error,
    this.success,
  });

${flags.map((flag) => '/// ${flag.doc}\nfinal bool ${flag.name};\n').join('\n')}
  final bool isLoadingAction;

  /// One-shot: cleared by any copyWith that omits them.
  final String? error;
  final String? success;

  $cls copyWith({
    ${flags.map((flag) => 'bool? ${flag.name},').join('\n')}
    bool? isLoadingAction,
    String? error,
    String? success,
  }) {
    return $cls(
      ${flags.map((flag) => '${flag.name}: ${flag.name} ?? this.${flag.name},').join('\n')}
      isLoadingAction: isLoadingAction ?? this.isLoadingAction,
      error: error,
      success: success,
    );
  }

  @override
  $cls copyWithLoading({required bool isLoading}) =>
      copyWith(isLoadingAction: isLoading);

  @override
  $cls copyWithError(String message) => copyWith(error: message);
}
''');
  }

  static String _blocState(
    AuthScreen screen,
    List<({String name, String doc})> flags,
  ) {
    final cls = '${screen.className}State';
    return DartSource.format('''
import 'package:equatable/equatable.dart';

import '../../../../core/utils/app_status.dart';

class $cls extends Equatable implements StatusState<$cls> {
  const $cls({
    this.status = AppStatus.initial,
    ${flags.map((flag) => 'this.${flag.name} = false,').join('\n')}
    this.errorMessage,
    this.successMessage,
  });

  @override
  final AppStatus status;

${flags.map((flag) => '/// ${flag.doc}\nfinal bool ${flag.name};\n').join('\n')}
  /// One-shot: [copyWith] clears it unless it is passed again.
  final String? errorMessage;

  /// One-shot, like [errorMessage].
  final String? successMessage;

  $cls copyWith({
    AppStatus? status,
    ${flags.map((flag) => 'bool? ${flag.name},').join('\n')}
    String? errorMessage,
    String? successMessage,
  }) {
    return $cls(
      status: status ?? this.status,
      ${flags.map((flag) => '${flag.name}: ${flag.name} ?? this.${flag.name},').join('\n')}
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  $cls withStatus(AppStatus status, {String? errorMessage}) =>
      copyWith(status: status, errorMessage: errorMessage);

  @override
  List<Object?> get props => [
    status,
    ${flags.map((flag) => '${flag.name},').join('\n')}
    errorMessage,
    successMessage,
  ];
}
''');
  }
}

/// One thing a screen asks the repository, as a notifier method or as an
/// event and its handler.
class _AuthAction {
  const _AuthAction({
    required this.method,
    required this.event,
    required this.handler,
    required this.call,
    this.fields = const [],
    this.message,
    this.changes,
    this.unless,
  });

  final String method;
  final String event;
  final String handler;

  /// The repository's method.
  final String call;

  /// What it takes, all strings.
  final List<String> fields;

  /// What the user is told once it is done.
  final String? message;

  /// The state fields it changes.
  final String? changes;

  /// The condition on the returned `user` that needs no message.
  final String? unless;

  String get _onDoneParameters =>
      unless == null ? '(current, _)' : '(current, user)';

  String _onDone(String messageField, {bool isBloc = false}) {
    if (message == null && changes == null) return '';
    // A form is ready for the next submit, which only a status that is not
    // success shows as loading.
    final done = [
      if (isBloc) 'status: AppStatus.initial',
      ?changes,
      if (message != null) "$messageField: '$message'",
    ].join(', ');
    final next = unless == null
        ? 'current.copyWith($done)'
        : '$unless ? current : current.copyWith($done)';
    return ', onDone: $_onDoneParameters => $next';
  }

  String asMethod() {
    final parameters = fields.isEmpty
        ? ''
        : '{${fields.map((field) => 'required String $field').join(', ')}}';
    final arguments = fields.map((field) => '$field: $field').join(', ');
    return '  Future<void> $method($parameters) => '
        'runAction(() => _repo.$call($arguments)${_onDone('success')});\n';
  }

  String asEvent(String base) {
    if (fields.isEmpty) {
      return 'final class $event extends $base {\n  const $event();\n}\n';
    }
    return '''
final class $event extends $base {
  const $event({${fields.map((field) => 'required this.$field').join(', ')}});

${fields.map((field) => '  final String $field;').join('\n')}

  @override
  List<Object?> get props => [${fields.join(', ')}];
${fields.any((field) => field.toLowerCase().contains('password')) ? '''

  /// Keeps the password out of the logs.
  @override
  bool get stringify => false;
''' : ''}}
''';
  }

  String asHandler(String cls) {
    final arguments = fields.map((field) => '$field: event.$field').join(', ');
    return '  Future<void> $handler($event event, Emitter<${cls}State> emit) => '
        'runAction(emit, () => _repo.$call($arguments)${_onDone('successMessage', isBloc: true)});\n';
  }
}
