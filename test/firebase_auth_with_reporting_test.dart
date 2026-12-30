import 'package:moarch/src/templates/auth/firebase_auth_templates.dart';
import 'package:moarch/src/templates/core/error_templates.dart';
import 'package:test/test.dart';

void main() {
  test('the Firebase Auth factory reports a message it has in scope', () {
    final source = ErrorTemplates.appException(
      hasFirebaseAuth: true,
      hasCrashlytics: true,
    );
    final factory = source.substring(
      source.indexOf('factory AppException.fromFirebaseAuthError'),
    );
    final declaresMessage = factory.contains('final message =');

    expect(factory, contains('FirebaseCrashlytics.instance.recordError('));
    expect(
      declaresMessage || !factory.contains('reason: message'),
      isTrue,
      reason: '`message` alone is the instance field, which a factory lacks',
    );
  });

  test('a verification email that fails to send is logged, not swallowed', () {
    final datasource = FirebaseAuthTemplates.remoteDatasource();
    expect(
      datasource,
      contains("appLogger.w('Verification email not sent', error: error)"),
    );
    expect(datasource, contains('/core/utils/app_logger.dart'));
  });
}
