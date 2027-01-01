import '../../utils/dart_source.dart';
import 'auth_options.dart';
import 'auth_screen_templates.dart';

/// The auth screens. The layout is one; what differs is how a screen calls
/// its notifier or bloc, and how it hears back.
abstract final class AuthViewTemplates {
  /// `<screen>_view.dart`.
  static String view(AuthScreen screen, AuthOptions options) =>
      switch (screen) {
        AuthScreen.login => _login(options),
        AuthScreen.register => _register(options),
        AuthScreen.forgotPassword => _forgotPassword(options),
        AuthScreen.verifyEmail => _verifyEmail(options),
        AuthScreen.account => _account(options),
        AuthScreen.changePassword => _changePassword(options),
        AuthScreen.changeEmail => _changeEmail(options),
      };

  static String _login(AuthOptions options) {
    final hasProviders = options.withGoogleSignIn || options.withAppleSignIn;
    final google = options.withGoogleSignIn
        ? '''
          const SizedBox(height: AppDesign.space12),
          AppButton(
            variant: AppVariant.secondary,
            type: AppButtonType.outlined,
            label: 'Continue with Google',
            width: double.infinity,
            isDisabled: isBusy,
            onPressed: ${_calling(options, AuthScreen.login, 'signInWithGoogle', 'LoginWithGoogleRequested')},
          ),
'''
        : '';
    final apple = options.withAppleSignIn
        ? '''
          if (defaultTargetPlatform == TargetPlatform.iOS) ...[
            const SizedBox(height: AppDesign.space12),
            AppButton(
              variant: AppVariant.secondary,
              type: AppButtonType.outlined,
              label: 'Continue with Apple',
              prefixIcon: Icons.apple,
              width: double.infinity,
              isDisabled: isBusy,
              onPressed: ${_calling(options, AuthScreen.login, 'signInWithApple', 'LoginWithAppleRequested')},
            ),
          ],
'''
        : '';
    return _screen(
      options,
      screen: AuthScreen.login,
      imports: [
        if (options.withAppleSignIn)
          "import 'package:flutter/foundation.dart';",
        if (options.withRouter)
          "import '../../../../config/router/app_routes.dart';"
        else ...[
          "import '../forgot_password/forgot_password_${options.isBloc ? 'page' : 'view'}.dart';",
          "import '../register/register_${options.isBloc ? 'page' : 'view'}.dart';",
        ],
      ],
      controllers: ['email', 'password'],
      members:
          '''
  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ${_call(options, AuthScreen.login, 'login', 'LoginSubmitted', 'email: _email.text.trim(), password: _password.text')};
  }
''',
      title: 'Sign in',
      fields:
          '''
          ${_emailField(action: 'next')}
          const SizedBox(height: AppDesign.space16),
          ${_currentPasswordField('Password', submits: '_submit()')}
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: isBusy
                  ? null
                  : () => ${_open(options, 'forgotPassword', 'ForgotPassword')},
              child: const Text('Forgot password?'),
            ),
          ),
          const SizedBox(height: AppDesign.space8),
          ${_submitButton('Sign in')}
$google$apple          const SizedBox(height: AppDesign.space${hasProviders ? 24 : 12}),
          AppButton(
            variant: AppVariant.primary,
            type: AppButtonType.ghost,
            label: 'Create an account',
            width: double.infinity,
            isDisabled: isBusy,
            onPressed: () => ${_open(options, 'register', 'Register')},
          ),
''',
    );
  }

  static String _register(AuthOptions options) => _screen(
    options,
    screen: AuthScreen.register,
    controllers: ['email', 'password'],
    members:
        '''
  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ${_call(options, AuthScreen.register, 'register', 'RegisterSubmitted', 'email: _email.text.trim(), password: _password.text')};
  }
''',
    title: 'Create your account',
    fields:
        '''
          ${_emailField(action: 'next')}
          const SizedBox(height: AppDesign.space16),
          ${_newPasswordField('Password')}
          const SizedBox(height: AppDesign.space24),
          ${_submitButton('Create account')}
''',
  );

  /// The forgot-password screen: Firebase emails a link, the REST API a code
  /// this screen then asks for with the new password.
  static String _forgotPassword(AuthOptions options) {
    final leave = _leaveTo(options, 'login');
    final imports = _routesImport(options);
    if (options.withFirebaseAuth) {
      return _screen(
        options,
        screen: AuthScreen.forgotPassword,
        imports: imports,
        controllers: ['email'],
        leavesWhenFinished: true,
        members:
            '''
  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ${_call(options, AuthScreen.forgotPassword, 'requestLink', 'ForgotPasswordSubmitted', 'email: _email.text.trim()')};
  }

$leave''',
        title: 'Reset your password',
        subtitle: "'We will email you a link to choose a new one.'",
        fields:
            '''
          ${_emailField(action: 'done', submits: '_submit()')}
          const SizedBox(height: AppDesign.space24),
          ${_submitButton('Send the link')}
''',
      );
    }
    return _screen(
      options,
      screen: AuthScreen.forgotPassword,
      imports: imports,
      controllers: ['email', 'code', 'newPassword'],
      leavesWhenFinished: true,
      locals: _isCodeSent(options, AuthScreen.forgotPassword),
      members:
          '''
  void _submit({required bool isCodeSent}) {
    if (!_formKey.currentState!.validate()) return;
    isCodeSent ? _resetPassword() : _sendCode();
  }

  void _sendCode() {
    ${_call(options, AuthScreen.forgotPassword, 'requestCode', 'ForgotPasswordCodeRequested', 'email: _email.text.trim()')};
  }

  void _resetPassword() {
    ${_call(options, AuthScreen.forgotPassword, 'resetPassword', 'ForgotPasswordSubmitted', 'email: _email.text.trim(), code: _code.code, newPassword: _newPassword.text')};
  }

$leave''',
      title: 'Reset your password',
      subtitle: '''
isCodeSent
                ? 'Enter the code we sent to \${_email.text.trim()}.'
                : 'We will email you a code to choose a new one.\'''',
      fields:
          '''
          if (!isCodeSent)
            ${_emailField(action: 'done', submits: '_submit(isCodeSent: false)').replaceFirst(RegExp(r',\s*$'), '')}
          else ...[
            ${_codeField()}
            const SizedBox(height: AppDesign.space16),
            ${_newPasswordField('New password', submits: '_submit(isCodeSent: true)')}
          ],
          const SizedBox(height: AppDesign.space24),
          AppButton(
            variant: AppVariant.primary,
            label: isCodeSent ? 'Change password' : 'Send the code',
            width: double.infinity,
            isLoading: isBusy,
            onPressed: () => _submit(isCodeSent: isCodeSent),
          ),
          if (isCodeSent)
            AppButton(
              variant: AppVariant.primary,
              type: AppButtonType.ghost,
              label: 'Use another email',
              width: double.infinity,
              isDisabled: isBusy,
              onPressed: ${options.isBloc ? '() => context.read<ForgotPasswordBloc>().add(const ForgotPasswordEmailChangeRequested())' : 'ref.read(forgotPasswordNotifierProvider.notifier).changeEmail'},
            ),
''',
    );
  }

  /// The verify-email screen, where the router holds a signed-in user until
  /// the address is verified.
  static String _verifyEmail(AuthOptions options) {
    final email = options.isBloc
        ? '''
context.select(
      (AuthBloc bloc) => switch (bloc.state) {
        AuthAuthenticated(:final user) => user?.email,
        _ => null,
      },
    )'''
        : 'ref.watch(authNotifierProvider).value?.user?.email';
    final hasLink = options.withFirebaseAuth;
    return _screen(
      options,
      screen: AuthScreen.verifyEmail,
      hasForm: !hasLink,
      hasAppBar: false,
      readsSession: true,
      endsSession: true,
      locals: '    final email = $email;\n',
      controllers: [if (!hasLink) 'code'],
      members: hasLink
          ? ''
          : '''
  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ${_call(options, AuthScreen.verifyEmail, 'verifyEmail', 'VerifyEmailSubmitted', 'code: _code.code')};
  }
''',
      title: 'Check your inbox',
      subtitle: hasLink
          ? "'Open the link we sent to \${email ?? 'your email address'}, then '\n"
                "                'come back here.'"
          : "'Enter the code we sent to \${email ?? 'your email address'}.'",
      fields:
          '''
          ${hasLink ? '''
AppButton(
            variant: AppVariant.primary,
            label: 'I have verified it',
            width: double.infinity,
            isLoading: isBusy,
            onPressed: ${_calling(options, AuthScreen.verifyEmail, 'checkVerification', 'VerifyEmailChecked')},
          ),''' : '''
${_codeField()}
          const SizedBox(height: AppDesign.space24),
          ${_submitButton('Verify')}'''}
          const SizedBox(height: AppDesign.space12),
          AppButton(
            variant: AppVariant.primary,
            type: AppButtonType.outlined,
            label: 'Send the email again',
            width: double.infinity,
            isDisabled: isBusy,
            onPressed: ${_calling(options, AuthScreen.verifyEmail, 'resendEmail', 'VerifyEmailResendRequested')},
          ),
          const SizedBox(height: AppDesign.space12),
          AppButton(
            variant: AppVariant.primary,
            type: AppButtonType.ghost,
            label: 'Use another account',
            width: double.infinity,
            isDisabled: isBusy,
            onPressed: ${options.isBloc ? '() => context.read<AuthBloc>().add(const AuthLogoutRequested())' : 'ref.read(authNotifierProvider.notifier).logout'},
          ),
''',
    );
  }

  /// The account screen: who is signed in, and the ways out.
  static String _account(AuthOptions options) {
    final user = options.isBloc
        ? '''
context.select(
      (AuthBloc bloc) => switch (bloc.state) {
        AuthAuthenticated(:final user) => user,
        _ => null,
      },
    )'''
        : 'ref.watch(authNotifierProvider).value?.user';
    final name = options.withFirebaseAuth ? 'displayName' : 'name';
    String calling(String method, String event) =>
        _calling(options, AuthScreen.account, method, event);
    String confirmed(String method, String event) =>
        _call(options, AuthScreen.account, method, event, '', isConst: true);

    final logoutEverywhere = options.withFirebaseAuth
        ? ''
        : '''

  Future<void> _logoutEverywhere() async {
    final isConfirmed = await ${_confirm(options, title: 'Sign out everywhere?', message: 'Every phone and tablet signed in to this account is signed out, this one too.', label: 'Sign out')};
    if (!isConfirmed || !mounted) return;
    ${confirmed('logoutEverywhere', 'AccountLogoutEverywhereRequested')};
  }
''';
    return _screen(
      options,
      screen: AuthScreen.account,
      isSettings: true,
      readsSession: true,
      leavesWhenFinished: !options.withRouter,
      imports: [
        if (options.withRouter) ...[
          ..._routesImport(options),
          "import '../../../../shared/widgets/overlays/app_confirm_dialog.dart';",
          "import '../../../../shared/widgets/overlays/app_dialogs.dart';",
        ] else ...[
          "import '../change_email/change_email_${options.isBloc ? 'page' : 'view'}.dart';",
          "import '../change_password/change_password_${options.isBloc ? 'page' : 'view'}.dart';",
        ],
        "import '../../../../shared/widgets/lists/app_list_tile.dart';",
      ],
      locals: '    final user = $user;\n',
      members:
          '''
  String? _editedName;

  void _saveName(String? savedName) {
    if (!_formKey.currentState!.validate()) return;
    final name = _editedName ?? savedName ?? '';
    ${_call(options, AuthScreen.account, 'changeName', 'AccountNameSubmitted', 'name: name.trim()')};
  }
$logoutEverywhere
  Future<void> _deleteAccount() async {
    final isConfirmed = await ${_confirm(options, title: 'Delete your account?', message: 'Your account and its data are deleted. This cannot be undone.', label: 'Delete', isDangerous: true)};
    if (!isConfirmed || !mounted) return;
    ${confirmed('deleteAccount', 'AccountDeleted')};
  }
${options.withRouter ? '' : '''

  void _leave() => Navigator.of(context).popUntil((route) => route.isFirst);
'''}''',
      title: 'Account',
      fields:
          '''
          if (user == null) ...[
            const Text('Your account could not be loaded.'),
            const SizedBox(height: AppDesign.space16),
            AppButton(
              variant: AppVariant.primary,
              label: 'Try again',
              width: double.infinity,
              isDisabled: isBusy,
              onPressed: ${calling('reloadUser', 'AccountReloadRequested')},
            ),
          ] else ...[
            AppInput(
              label: 'Name',
              format: AppInputFormat.personName,
              initialValue: user.$name,
              enabled: !isBusy,
              maxLength: 200,
              showCounter: false,
              textInputAction: TextInputAction.done,
              validator: (value) => AppInput.validate(value, required: true),
              onChanged: (name) => _editedName = name,
              onSubmitted: (_) => _saveName(user.$name),
            ),
            const SizedBox(height: AppDesign.space12),
            AppButton(
              variant: AppVariant.primary,
              type: AppButtonType.outlined,
              label: 'Save name',
              width: double.infinity,
              isDisabled: isBusy,
              onPressed: () => _saveName(user.$name),
            ),
            const SizedBox(height: AppDesign.space24),
            AppListTile(
              title: 'Email',
              subtitle: user.email,
              showChevron: user.hasPassword,
              onTap: user.hasPassword && !isBusy
                  ? () => ${_open(options, 'changeEmail', 'ChangeEmail')}
                  : null,
            ),
            if (user.hasPassword)
              AppListTile(
                title: 'Change password',
                showChevron: true,
                onTap: isBusy
                    ? null
                    : () => ${_open(options, 'changePassword', 'ChangePassword')},
              ),
          ],
          const Divider(height: AppDesign.space32),
          AppListTile(
            title: 'Sign out',
            onTap: isBusy ? null : ${calling('logout', 'AccountLogoutRequested')},
          ),${options.withFirebaseAuth ? '' : '''

          AppListTile(
            title: 'Sign out everywhere',
            onTap: isBusy ? null : _logoutEverywhere,
          ),'''}
          AppListTile(
            title: 'Delete account',
            danger: true,
            onTap: isBusy ? null : _deleteAccount,
          ),
          if (isBusy) const LinearProgressIndicator(),
''',
    );
  }

  static String _changePassword(AuthOptions options) => _screen(
    options,
    screen: AuthScreen.changePassword,
    imports: _routesImport(options),
    controllers: ['currentPassword', 'newPassword'],
    leavesWhenFinished: true,
    members:
        '''
  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ${_call(options, AuthScreen.changePassword, 'changePassword', 'ChangePasswordSubmitted', 'currentPassword: _currentPassword.text, newPassword: _newPassword.text')};
  }

${_leaveTo(options, 'account')}''',
    title: 'Change your password',
    subtitle: "'Your other devices are signed out.'",
    fields:
        '''
          ${_currentPasswordField('Current password', controller: '_currentPassword')}
          const SizedBox(height: AppDesign.space16),
          ${_newPasswordField('New password')}
          const SizedBox(height: AppDesign.space24),
          ${_submitButton('Change password')}
''',
  );

  /// The change-email screen: Firebase emails the new address a link, the REST
  /// API a code this screen then asks for.
  static String _changeEmail(AuthOptions options) {
    const screen = AuthScreen.changeEmail;
    const arguments = 'newEmail: _email.text.trim(), password: _password.text';
    final leave = _leaveTo(options, 'account');
    final addressFields =
        '''
${_emailField(label: 'New email', action: 'next')}
          const SizedBox(height: AppDesign.space16),
          ${_currentPasswordField('Password', submits: options.withFirebaseAuth ? '_submit()' : '_submit(isCodeSent: false)')}''';
    if (options.withFirebaseAuth) {
      return _screen(
        options,
        screen: screen,
        imports: _routesImport(options),
        controllers: ['email', 'password'],
        leavesWhenFinished: true,
        members:
            '''
  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ${_call(options, screen, 'requestLink', 'ChangeEmailSubmitted', arguments)};
  }

$leave''',
        title: 'Change your email',
        subtitle:
            "'We will send a link to the new address. Once you open it, sign in '\n"
            "                'again with that address.'",
        fields:
            '''
          $addressFields
          const SizedBox(height: AppDesign.space24),
          ${_submitButton('Send the link')}
''',
      );
    }
    return _screen(
      options,
      screen: screen,
      imports: _routesImport(options),
      controllers: ['email', 'password', 'code'],
      leavesWhenFinished: true,
      locals: _isCodeSent(options, screen),
      members:
          '''
  void _submit({required bool isCodeSent}) {
    if (!_formKey.currentState!.validate()) return;
    isCodeSent ? _confirmChange() : _sendCode();
  }

  void _sendCode() {
    ${_call(options, screen, 'requestCode', 'ChangeEmailCodeRequested', arguments)};
  }

  void _confirmChange() {
    ${_call(options, screen, 'confirmChange', 'ChangeEmailSubmitted', 'code: _code.code')};
  }

$leave''',
      title: 'Change your email',
      subtitle: '''
isCodeSent
                ? 'Enter the code we sent to \${_email.text.trim()}.'
                : 'We will send a code to the new address.\'''',
      fields:
          '''
          if (!isCodeSent) ...[
            $addressFields
          ] else
            ${_codeField()}
          const SizedBox(height: AppDesign.space24),
          AppButton(
            variant: AppVariant.primary,
            label: isCodeSent ? 'Change email' : 'Send the code',
            width: double.infinity,
            isLoading: isBusy,
            onPressed: () => _submit(isCodeSent: isCodeSent),
          ),
          if (isCodeSent)
            AppButton(
              variant: AppVariant.primary,
              type: AppButtonType.ghost,
              label: 'Use another email',
              width: double.infinity,
              isDisabled: isBusy,
              onPressed: ${_calling(options, screen, 'useAnotherEmail', 'ChangeEmailAddressReopened')},
            ),
''',
    );
  }

  static List<String> _routesImport(AuthOptions options) => [
    if (options.withRouter)
      "import '../../../../config/router/app_routes.dart';",
  ];

  /// Closes the screen; [route] is where a deep link that opened it goes.
  static String _leaveTo(AuthOptions options, String route) =>
      options.withRouter
      ? '''
  void _leave() =>
      context.canPop() ? context.pop() : context.go(AppRoutes.$route);
'''
      : '''
  void _leave() => Navigator.of(context).pop();
''';

  /// An expression that asks the user and resolves to a bool. The kit's dialog
  /// needs the router's navigator.
  static String _confirm(
    AuthOptions options, {
    required String title,
    required String message,
    required String label,
    bool isDangerous = false,
  }) => options.withRouter
      ? '''
AppConfirmDialog.show(
      AppDialogs(),
      title: '$title',
      message: '$message',${isDangerous ? '\n      variant: AppVariant.danger,' : ''}
      confirmLabel: '$label',
    )'''
      : '''
showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('$title'),
        content: const Text('$message'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('$label'),
          ),
        ],
      ),
    ) ?? false''';

  static String _isCodeSent(AuthOptions options, AuthScreen screen) =>
      options.isBloc
      ? '    final isCodeSent = context.select(\n'
            '      (${screen.className}Bloc bloc) => bloc.state.isCodeSent,\n'
            '    );\n'
      : '    final isCodeSent =\n'
            '        ref.watch(${screen.varName}NotifierProvider).value?.isCodeSent ?? false;\n';

  /// A titled column with its form, busy state and one-shot messages.
  static String _screen(
    AuthOptions options, {
    required AuthScreen screen,
    required String title,
    required String fields,
    List<String> imports = const [],
    List<String> controllers = const [],
    String members = '',
    String locals = '',
    String? subtitle,
    bool hasForm = true,
    bool? hasAppBar,
    bool readsSession = false,
    bool endsSession = false,
    bool leavesWhenFinished = false,
    bool isSettings = false,
  }) {
    final isBloc = options.isBloc;
    final cls = screen.className;
    final name = '${cls}View';
    final provider = '${screen.varName}NotifierProvider';
    final isBusy = isBloc
        ? 'final isBusy = context.select(\n'
              '      (${cls}Bloc bloc) => bloc.state.status.isLoading,\n'
              '    );'
        : 'final isBusy = ref.watch($provider).value?.isLoadingAction ?? false;';
    final listen = isBloc
        ? ''
        : '''
    ref.listenAction<${cls}State>(
      context,
      $provider,
      errorOf: (state) => state.error,
      successOf: (state) => state.success,
    );
${leavesWhenFinished ? '''
    ref.listen($provider, (previous, next) {
      if (next.value?.isFinished ?? false) _leave();
    });
''' : ''}''';
    final column =
        '''
Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
          Semantics(
            header: true,
            child: Text('$title', style: context.textTheme.headlineMedium),
          ),${subtitle == null ? '' : '''

          const SizedBox(height: AppDesign.space8),
          Text(
            $subtitle,
            style: context.textTheme.bodyLarge?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),'''}
          const SizedBox(height: AppDesign.space32),
$fields
      ],
    )''';
    // Rows line up with the title and the fields.
    final body = isSettings
        ? '''
Theme(
      data: context.theme.copyWith(
        listTileTheme: context.theme.listTileTheme.copyWith(
          contentPadding: const EdgeInsets.symmetric(vertical: AppDesign.space12),
        ),
      ),
      child: $column,
    )'''
        : column;
    final content = hasForm
        ? 'AutofillGroup(child: Form(key: _formKey, child: $body))'
        : body;
    final scaffold =
        '''
Scaffold(
      ${hasAppBar ?? hasForm ? 'appBar: AppBar(),' : ''}
      body: SafeArea(
        child: ${isSettings ? 'Align(\n          alignment: Alignment.topCenter,' : 'Center('}
          child: SingleChildScrollView(
            padding: AppDesign.padding24,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: $content,
            ),
          ),
        ),
      ),
    )''';
    final screenBody = isBloc
        ? '''
BlocListener<${cls}Bloc, ${cls}State>(
      listener: (context, state) {
        final error = state.errorMessage;
        if (error != null) AppToast.error(context, error);

        final success = state.successMessage;
        if (success != null) AppToast.success(context, success);
        ${leavesWhenFinished ? 'if (state.isFinished) _leave();' : ''}
      },
      child: $scaffold,
    )'''
        : scaffold;

    final header = <String>{
      "import 'package:material_ui/material_ui.dart';",
      if (isBloc)
        "import 'package:flutter_bloc/flutter_bloc.dart';"
      else
        "import 'package:flutter_riverpod/flutter_riverpod.dart';",
      if (options.withRouter &&
          imports.any((line) => line.contains('app_routes')))
        "import 'package:go_router/go_router.dart';",
      ...imports,
      "import '../../../../core/constants/app_design.dart';",
      "import '../../../../core/utils/extensions.dart';",
      "import '../../../../shared/widgets/buttons/app_button.dart';",
      if (controllers.contains('code')) ...[
        "import '../../../../core/constants/api_constants.dart';",
        "import '../../../../shared/widgets/inputs/app_otp_input.dart';",
      ],
      if (fields.contains('AppInput('))
        "import '../../../../shared/widgets/inputs/app_input.dart';",
      if (hasForm) ...[
        if (fields.contains('AppInputFormat.'))
          "import '../../../../shared/widgets/inputs/app_input_format.dart';",
      ],
      if (isBloc) ...[
        "import '../../../../shared/widgets/overlays/app_toast.dart';",
        "import '${screen.file}_bloc.dart';",
        "import '${screen.file}_event.dart';",
        "import '${screen.file}_state.dart';",
        if (readsSession) ...[
          "import '../shared/auth_bloc.dart';",
          if (endsSession) "import '../shared/auth_event.dart';",
          "import '../shared/auth_state.dart';",
        ],
      ] else ...[
        "import '../../../../shared/widgets/feedback/action_listener.dart';",
        "import '${screen.file}_notifier.dart';",
        "import '${screen.file}_state.dart';",
        if (readsSession) "import '../shared/auth_notifier.dart';",
      ],
    }.toList()..sort(_packagesFirst);

    final widget = isBloc ? 'StatefulWidget' : 'ConsumerStatefulWidget';
    final state = isBloc ? 'State' : 'ConsumerState';
    return DartSource.format('''
${header.join('\n')}

class $name extends $widget {
  const $name({super.key});

  @override
  $state<$name> createState() => _${name}State();
}

class _${name}State extends $state<$name> {
${hasForm ? '  final _formKey = GlobalKey<FormState>();\n' : ''}${[for (final field in controllers) '  final _$field = ${field == 'code' ? 'AppOtpController' : 'TextEditingController'}();\n'].join()}
${controllers.isEmpty ? '' : '''
  @override
  void dispose() {
    ${[for (final field in controllers) '_$field.dispose();'].join('\n    ')}
    super.dispose();
  }

'''}$members
  @override
  Widget build(BuildContext context) {
$listen
    $isBusy
$locals
    return $screenBody;
  }
}
''');
  }

  static int _packagesFirst(String a, String b) {
    int rank(String line) => line.contains("'package:") ? 0 : 1;
    final byRank = rank(a).compareTo(rank(b));
    return byRank != 0 ? byRank : a.compareTo(b);
  }

  static String _call(
    AuthOptions options,
    AuthScreen screen,
    String method,
    String event,
    String arguments, {
    bool isConst = false,
  }) => options.isBloc
      ? 'context.read<${screen.className}Bloc>().add(${isConst ? 'const ' : ''}$event($arguments))'
      : 'ref.read(${screen.varName}NotifierProvider.notifier).$method($arguments)';

  static String _calling(
    AuthOptions options,
    AuthScreen screen,
    String method,
    String event,
  ) => options.isBloc
      ? '() => context.read<${screen.className}Bloc>().add(const $event())'
      : 'ref.read(${screen.varName}NotifierProvider.notifier).$method';

  static String _open(AuthOptions options, String route, String screen) =>
      options.withRouter
      ? 'context.push(AppRoutes.$route)'
      : 'Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const $screen${options.isBloc ? 'Page' : 'View'}()))';

  static String _emailField({
    required String action,
    String label = 'Email',
    String? submits,
  }) =>
      '''
AppInput(
            label: '$label',
            format: AppInputFormat.email,
            controller: _email,
            enabled: !isBusy,
            textInputAction: TextInputAction.$action,
            validator: (value) => AppInput.validate(
              value,
              format: AppInputFormat.email,
              required: true,
            ),${submits == null ? '' : '\n            onSubmitted: (_) => $submits,'}
          ),''';

  static String _currentPasswordField(
    String label, {
    String controller = '_password',
    String? submits,
  }) =>
      '''
AppInput(
            label: '$label',
            format: AppInputFormat.password,
            controller: $controller,
            enabled: !isBusy,
            textInputAction: TextInputAction.${submits == null ? 'next' : 'done'},
            // Only that there is one: an old password may predate the rules.
            validator: (value) => AppInput.validate(value, required: true),${submits == null ? '' : '\n            onSubmitted: (_) => $submits,'}
          ),''';

  static String _codeField() => '''
AppOtpInput(
            key: const ValueKey('code'),
            label: 'Code',
            controller: _code,
            length: ApiConstants.emailCodeLength,
            readOnly: isBusy,
            validator: (code) => code?.length == ApiConstants.emailCodeLength
                ? null
                : 'Enter the whole code',
          ),''';

  static String _newPasswordField(
    String label, {
    String submits = '_submit()',
  }) =>
      '''
AppInput(
            label: '$label',
            format: AppInputFormat.password,
            controller: ${label == 'Password' ? '_password' : '_newPassword'},
            enabled: !isBusy,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            validator: (value) => AppInput.validate(
              value,
              format: AppInputFormat.password,
              required: true,
            ),
            onSubmitted: (_) => $submits,
          ),''';

  static String _submitButton(String label) =>
      '''
AppButton(
            variant: AppVariant.primary,
            label: '$label',
            width: double.infinity,
            isLoading: isBusy,
            onPressed: _submit,
          ),''';
}
