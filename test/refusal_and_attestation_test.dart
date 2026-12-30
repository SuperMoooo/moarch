import 'package:moarch/src/templates/core/error_templates.dart';
import 'package:moarch/src/utils/package_versions.dart';
import 'package:moarch/src/utils/service_options.dart';
import 'package:test/test.dart';

void main() {
  test('only an answer that refuses the session ends it', () {
    final source = ErrorTemplates.appException(hasDio: true);

    expect(source, contains('bool get isRefusal => switch (statusCode) {'));
    expect(source, contains('408 || 429 || null => false,'));
  });

  test('device integrity brings app_attest, at a version moarch knows', () {
    final integrity = ServiceOptions.all.firstWhere(
      (service) => service.packages.contains('app_attest'),
    );

    expect(integrity.packages, contains('safe_device'));
    expect(PackageVersions.entry('app_attest'), startsWith('app_attest: ^'));
  });
}
