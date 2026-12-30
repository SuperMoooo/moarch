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
          AppInput(
            label: 'Password',
            format: AppInputFormat.password,
            controller: _password,
            enabled: !isBusy,
            textInputAction: TextInputAction.done,
            // Only that there is one: an old password may predate the rules.
            validator: (value) => AppInput.validate(value, required: true),
            onSubmitted: (_) => _submit(),
          ),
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
    final leave = options.withRouter
        ? '''
  void _leave() =>
      context.canPop() ? context.pop() : context.go(AppRoutes.login);
'''
        : '''
  void _leave() => Navigator.of(context).pop();
''';
    final imports = [
      if (options.withRouter)
        "import '../../../../config/router/app_routes.dart';",
    ];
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
      locals: _isCodeSent(options),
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
    ${_call(options, AuthScreen.forgotPassword, 'resetPassword', 'ForgotPasswordSubmitted', 'code: _code.text.trim(), newPassword: _newPassword.text')};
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
            AppInput(
              key: const ValueKey('code'),
              label: 'Code',
              controller: _code,
              enabled: !isBusy,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.oneTimeCode],
              validator: (value) => AppInput.validate(value, required: true),
            ),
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
    return _screen(
      options,
      screen: AuthScreen.verifyEmail,
      hasForm: false,
      readsSession: true,
      locals: '    final email = $email;\n',
      title: 'Check your inbox',
      subtitle:
          "'Open the link we sent to \${email ?? 'your email address'}, then '\n"
          "                'come back here.'",
      fields:
          '''
          AppButton(
            variant: AppVariant.primary,
            label: 'I have verified it',
            width: double.infinity,
            isLoading: isBusy,
            onPressed: ${_calling(options, AuthScreen.verifyEmail, 'checkVerification', 'VerifyEmailChecked')},
          ),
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

  static String _isCodeSent(AuthOptions options) => options.isBloc
      ? '    final isCodeSent = context.select(\n'
            '      (ForgotPasswordBloc bloc) => bloc.state.isCodeSent,\n'
            '    );\n'
      : '    final isCodeSent =\n'
            '        ref.watch(forgotPasswordNotifierProvider).value?.isCodeSent ?? false;\n';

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
    bool readsSession = false,
    bool leavesWhenFinished = false,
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
    final content = hasForm
        ? 'AutofillGroup(child: Form(key: _formKey, child: $column))'
        : column;
    final scaffold =
        '''
Scaffold(
      ${hasForm ? 'appBar: AppBar(),' : ''}
      body: SafeArea(
        child: Center(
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
    final body = isBloc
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
      if (hasForm) ...[
        "import '../../../../shared/widgets/inputs/app_input.dart';",
        "import '../../../../shared/widgets/inputs/app_input_format.dart';",
      ],
      if (isBloc) ...[
        "import '../../../../shared/widgets/overlays/app_toast.dart';",
        "import '${screen.file}_bloc.dart';",
        "import '${screen.file}_event.dart';",
        "import '${screen.file}_state.dart';",
        if (readsSession) ...[
          "import '../shared/auth_bloc.dart';",
          "import '../shared/auth_event.dart';",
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
${hasForm ? '  final _formKey = GlobalKey<FormState>();\n' : ''}${[for (final field in controllers) '  final _$field = TextEditingController();\n'].join()}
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
    return $body;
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
    String arguments,
  ) => options.isBloc
      ? 'context.read<${screen.className}Bloc>().add($event($arguments))'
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

  static String _emailField({required String action, String? submits}) =>
      '''
AppInput(
            label: 'Email',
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
