/// `lib/core/constants/app_texts.dart` — what the app says by itself: the
/// shared widgets, the validators, the errors.
///
/// `l10n extract` moves a screen's strings into the project's translations.
/// These are in code `moarch update` refreshes, or where no `BuildContext`
/// is, so they are kept together here instead.
class AppTextsTemplates {
  AppTextsTemplates._();

  /// Returns the texts, in English, and in Portuguese too for a project
  /// [withLocalization].
  static String appTexts({bool withLocalization = false}) {
    final members = _texts.map((text) => text.english).join('\n');
    if (!withLocalization) {
      return '''
import 'package:flutter/widgets.dart';

/// What the app says by itself: the shared widgets, the validators, the
/// errors. The screens' own words are not here.
class AppTexts {
  const AppTexts();

  /// The texts in use.
  static const AppTexts current = AppTexts();

  /// The texts in the language of [context].
  static AppTexts of(BuildContext context) => current;

$members
}
''';
    }
    final portuguese = _texts
        .map((text) => '  @override\n${text.portuguese}')
        .join('\n');
    return '''
import 'package:flutter/widgets.dart';

/// What the app says by itself: the shared widgets, the validators, the
/// errors. The screens' own words are in the translation files.
///
/// Another language is one more class like [PortugueseTexts], and its case in
/// [_in]. A text it does not override stays in English.
class AppTexts {
  const AppTexts();

  /// The texts in the app's language, for code without a [BuildContext].
  static AppTexts current = const AppTexts();

  /// The texts in the language of [context].
  static AppTexts of(BuildContext context) =>
      _in(Localizations.maybeLocaleOf(context));

  /// Makes the language of [context] the one [current] answers in.
  static void follow(BuildContext context) => current = of(context);

  static AppTexts _in(Locale? locale) => switch (locale?.languageCode) {
    'pt' => const PortugueseTexts(),
    _ => const AppTexts(),
  };

$members
}

/// [AppTexts] in Portuguese.
class PortugueseTexts extends AppTexts {
  const PortugueseTexts();

$portuguese
}
''';
  }

  static _Text _text(String name, String english, String portuguese) => _Text._(
    _member('String get $name', english),
    _member('String get $name', portuguese),
  );

  static _Text _phrase(String signature, String english, String portuguese) =>
      _Text._(
        _member('String $signature', english),
        _member('String $signature', portuguese),
      );

  static String _member(String signature, String text) {
    final literal = text.contains("'") ? '"$text"' : "'$text'";
    final line = '  $signature => $literal;';
    return line.length <= 80 ? line : '  $signature =>\n      $literal;';
  }

  static final List<_Text> _texts = [
    _text('cancel', 'Cancel', 'Cancelar'),
    _text('clear', 'Clear', 'Limpar'),
    _text('confirm', 'Confirm', 'Confirmar'),
    _text('decrease', 'Decrease', 'Diminuir'),
    _text('dismiss', 'Dismiss', 'Fechar'),
    _text('done', 'Done', 'Concluir'),
    _text('getStarted', 'Get started', 'Começar'),
    _text('hide', 'Hide', 'Ocultar'),
    _text('increase', 'Increase', 'Aumentar'),
    _text('next', 'Next', 'Seguinte'),
    _text('notNow', 'Not now', 'Agora não'),
    _text('remove', 'Remove', 'Remover'),
    _text('scan', 'Scan', 'Digitalizar'),
    _text('show', 'Show', 'Mostrar'),
    _text('skip', 'Skip', 'Saltar'),
    _text('syncNow', 'Sync now', 'Sincronizar'),
    _text('tryAgain', 'Try again', 'Tentar novamente'),
    _text('update', 'Update', 'Atualizar'),
    _text('search', 'Search', 'Pesquisar'),
    _text('noMatches', 'Nothing matches that search', 'Sem resultados'),
    _text('nothingToChoose', 'Nothing to choose from', 'Nada para escolher'),
    _text('nothingToShow', 'Nothing to show', 'Nada para mostrar'),
    _text('emptyTitle', 'Nothing here yet', 'Ainda não há nada aqui'),
    _text(
      'emptyMessage',
      'No items are available right now.',
      'De momento não há itens disponíveis.',
    ),
    _text('errorTitle', 'Something went wrong', 'Algo correu mal'),
    _text(
      'unexpectedError',
      'Something went wrong. Please try again.',
      'Algo correu mal. Tente novamente.',
    ),
    _text('selectOption', 'Select an option', 'Selecione uma opção'),
    _text('selectOptions', 'Select options', 'Selecione opções'),
    _text('addFile', 'Add a file', 'Adicionar um ficheiro'),
    _text('signHere', 'Sign here', 'Assine aqui'),
    _text('country', 'Country', 'País'),
    _text('phone', 'Phone', 'Telefone'),
    _text('selectCountry', 'Select a country', 'Selecione um país'),
    _text('searchCountry', 'Search country', 'Pesquisar país'),
    _text(
      'searchCountryOrCode',
      'Search country or code',
      'Pesquisar país ou indicativo',
    ),
    _phrase(
      'countryCode(String country, String code)',
      r'Country: $country, $code',
      r'País: $country, $code',
    ),
    _text('month', 'Month', 'Mês'),
    _text('twoWeeks', '2 weeks', '2 semanas'),
    _text('week', 'Week', 'Semana'),
    _text('play', 'Play', 'Reproduzir'),
    _text('pause', 'Pause', 'Pausa'),
    _phrase(
      'playbackSpeed(String speed)',
      r'Playback speed $speed',
      r'Velocidade $speed',
    ),
    _text(
      'audioFailed',
      'This audio could not be played.',
      'Não foi possível reproduzir este áudio.',
    ),
    _text(
      'processing',
      'We are processing your request...',
      'Estamos a processar o seu pedido...',
    ),
    _text('stillProcessing', 'Still processing...', 'Ainda a processar...'),
    _text('almostDone', 'Almost done...', 'Quase pronto...'),
    _text(
      'thanksForWaiting',
      'Thank you for your patience...',
      'Obrigado pela sua paciência...',
    ),
    _text('maintenanceTitle', 'Under maintenance', 'Em manutenção'),
    _text(
      'maintenanceMessage',
      'The app is unavailable while we finish some work. Try again shortly.',
      'A aplicação está indisponível enquanto terminamos um trabalho. '
          'Tente daqui a pouco.',
    ),
    _text('updateAvailable', 'A new version is out', 'Há uma nova versão'),
    _phrase(
      'versionInStore(String version)',
      r'Version $version is in the store.',
      r'A versão $version está na loja.',
    ),
    _text('updateRequired', 'Update required', 'Atualização necessária'),
    _text(
      'versionUnsupported',
      'This version of the app is no longer supported. Update it to keep going.',
      'Esta versão da aplicação já não é suportada. Atualize para continuar.',
    ),
    _text('requiredField', 'This field is required', 'Campo obrigatório'),
    _text(
      'requiredTick',
      'This box must be ticked',
      'É preciso assinalar esta caixa',
    ),
    _text('requiredChoice', 'Please choose an option', 'Escolha uma opção'),
    _text(
      'requiredRating',
      'Please choose a rating',
      'Escolha uma classificação',
    ),
    _phrase(
      'pickAtLeast(int count)',
      r'Pick at least $count',
      r'Escolha pelo menos $count',
    ),
    _phrase(
      'pickAtMost(int count)',
      r'Pick no more than $count',
      r'Escolha no máximo $count',
    ),
    _phrase(
      'attachAtMost(int count)',
      r"Attach no more than $count file${count == 1 ? '' : 's'}",
      r"Anexe no máximo $count ficheiro${count == 1 ? '' : 's'}",
    ),
    _phrase(
      'rangeTooLong(int days)',
      r'Pick a range of $days days or fewer',
      r'Escolha um intervalo até $days dias',
    ),
    _phrase(
      'phoneDigits(List<int> lengths, String country)',
      r"Enter a ${lengths.join(' or ')} digit number for $country",
      r"Introduza um número de ${lengths.join(' ou ')} dígitos para $country",
    ),
    _text('blank', 'Cannot be blank', 'Não pode ficar em branco'),
    _phrase(
      'tooShort(int min)',
      r'Must be at least $min characters',
      r'Deve ter pelo menos $min caracteres',
    ),
    _phrase(
      'tooLong(int max)',
      r'Must be at most $max characters',
      r'Deve ter no máximo $max caracteres',
    ),
    _text(
      'unsafePath',
      'Contains a path traversal sequence',
      'Contém uma sequência de caminho não permitida',
    ),
    _text(
      'unsafeMarkup',
      'Contains scripts or markup',
      'Contém scripts ou marcação',
    ),
    _text('invalidEmail', 'Invalid email address', 'Email inválido'),
    _text('invalidUrl', 'Invalid URL', 'URL inválido'),
    _text(
      'unsupportedLink',
      'Only http and https links are allowed',
      'Só são permitidas ligações http e https',
    ),
    _text(
      'invalidPhone',
      'Invalid phone number',
      'Número de telefone inválido',
    ),
    _text('invalidNumber', 'Invalid number', 'Número inválido'),
    _text(
      'invalidUsername',
      'Use 3-20 letters, numbers, - or _',
      'Use 3 a 20 letras, números, - ou _',
    ),
    _text('invalidCard', 'Invalid card number', 'Número de cartão inválido'),
    _text('invalidExpiry', 'Invalid expiry date', 'Data de validade inválida'),
    _text('expiredCard', 'Card has expired', 'O cartão expirou'),
    _text(
      'invalidSecurityCode',
      'Invalid security code',
      'Código de segurança inválido',
    ),
    _phrase(
      'passwordTooShort(int min)',
      r'Password must be at least $min characters',
      r'A palavra-passe deve ter pelo menos $min caracteres',
    ),
    _phrase(
      'passwordTooLong(int max)',
      r'Password must be at most $max characters',
      r'A palavra-passe deve ter no máximo $max caracteres',
    ),
    _phrase(
      'passwordTooSimple(int kinds)',
      r'Password needs $kinds of: an upper case letter, a lower case letter, a number, a symbol',
      r'A palavra-passe precisa de $kinds de: maiúscula, minúscula, número, símbolo',
    ),
    _text('noInternet', 'No internet connection', 'Sem ligação à Internet'),
    _text(
      'serverUnreachable',
      'Could not reach the server. Check your connection',
      'Não foi possível contactar o servidor. Verifique a ligação',
    ),
    _text('sessionExpired', 'Session expired', 'A sessão expirou'),
    _text('cancelled', 'Cancelled', 'Cancelado'),
    _text('notFound', 'Not found', 'Não encontrado'),
    _text(
      'alreadyExists',
      'That record already exists',
      'Esse registo já existe',
    ),
    _text(
      'accessDenied',
      "You don't have access to this data",
      'Não tem acesso a estes dados',
    ),
    _text(
      'quotaExceeded',
      'Quota exceeded. Try again later',
      'Limite excedido. Tente mais tarde',
    ),
    _text(
      'signInFirst',
      'Please sign in to continue',
      'Inicie sessão para continuar',
    ),
    _text(
      'signInAgain',
      'Please sign in again to finish this action',
      'Inicie sessão novamente para concluir esta ação',
    ),
    _text(
      'wrongCredentials',
      'Wrong email or password',
      'Email ou palavra-passe incorretos',
    ),
    _text(
      'accountDisabled',
      'This account has been disabled',
      'Esta conta foi desativada',
    ),
    _text(
      'emailTaken',
      'That email is already registered',
      'Esse email já está registado',
    ),
    _text(
      'weakPassword',
      'Password is too weak',
      'A palavra-passe é demasiado fraca',
    ),
    _text(
      'signInMethodOff',
      'This sign-in method is not enabled',
      'Este método de início de sessão não está ativo',
    ),
    _text(
      'accountLinkedElsewhere',
      'That account is already linked to another sign-in method',
      'Essa conta já está associada a outro método de início de sessão',
    ),
    _text(
      'tooManyAttempts',
      'Too many attempts. Try again later',
      'Demasiadas tentativas. Tente mais tarde',
    ),
    _text(
      'authenticationFailed',
      'Authentication failed',
      'A autenticação falhou',
    ),
    _text(
      'authenticationRequired',
      'Authentication required',
      'Autenticação necessária',
    ),
    _text(
      'authenticateToContinue',
      'Please authenticate to continue',
      'Autentique-se para continuar',
    ),
    _text(
      'noLockMethod',
      'Device has no lock method configured',
      'O dispositivo não tem um método de bloqueio configurado',
    ),
  ];
}

class _Text {
  const _Text._(this.english, this.portuguese);

  /// The member in [AppTextsTemplates.appTexts]' English class.
  final String english;

  /// The member that overrides it.
  final String portuguese;
}
