import '../../utils/state_management.dart';

/// What the auth feature's session and screens vary with.
class AuthOptions {
  /// Creates the options.
  const AuthOptions({
    required this.stateManagement,
    this.withFirebaseAuth = false,
    this.withRouter = true,
    this.withGoogleSignIn = false,
    this.withAppleSignIn = false,
    this.withPushNotifications = false,
    this.withEmailVerification = true,
    this.withConcurrency = false,
  });

  /// The stack the state is written for.
  final StateManagement stateManagement;

  /// Firebase Auth rather than the REST API: it emails a reset link where the
  /// API emails a code.
  final bool withFirebaseAuth;

  /// GoRouter opens the screens, rather than the Navigator.
  final bool withRouter;

  /// The login screen offers Google.
  final bool withGoogleSignIn;

  /// The login screen offers Apple, on iOS.
  final bool withAppleSignIn;

  /// A session that starts registers the device's push token.
  final bool withPushNotifications;

  /// The user model declares `emailVerified`.
  final bool withEmailVerification;

  /// bloc_concurrency is installed: a submit sent twice runs once.
  final bool withConcurrency;

  /// Whether the state is written for bloc.
  bool get isBloc => stateManagement.isBloc;

  /// The signed-in user's class.
  String get userClass => withFirebaseAuth ? 'AuthUserModel' : 'UserModel';

  /// The signed-in user's file in `data/models/`.
  String get userFile =>
      withFirebaseAuth ? 'auth_user_model.dart' : 'user_model.dart';
}
