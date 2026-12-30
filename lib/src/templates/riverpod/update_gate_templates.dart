import '../ui/update_policy_templates.dart';

/// Generates the update gate — the backend's minimum version, below which the
/// app is replaced by a screen pointing at the store, and its latest one,
/// which is suggested over the app.
class UpdateGateTemplates {
  UpdateGateTemplates._();

  /// Returns the `shared/widgets/update_gate.dart` source.
  ///
  /// The policy provider is generated against whichever backend the project
  /// has: [withFirestore] watches a document live, [withDio] fetches a config
  /// endpoint at launch and on every return to the foreground. With neither,
  /// the provider is a stub that reports no minimum — the gate is identical in
  /// all three, so swapping the source later touches one provider.
  /// [withPreferences] remembers a suggestion the user said no to.
  static String updateGate({
    bool withFirestore = false,
    bool withDio = false,
    bool withPreferences = false,
  }) {
    final imports = [
      "import 'dart:async';\n",
      if (withFirestore)
        "import 'package:cloud_firestore/cloud_firestore.dart';",
      if (withDio && !withFirestore) "import 'package:dio/dio.dart';",
      // defaultTargetPlatform, which picks the policy's platform object.
      "import 'package:flutter/foundation.dart';",
      "import 'package:material_ui/material_ui.dart';",
      "import 'package:flutter_riverpod/flutter_riverpod.dart';",
      "import 'package:package_info_plus/package_info_plus.dart';",
      "import 'package:url_launcher/url_launcher.dart';",
      '',
      if (withFirestore || withDio || withPreferences)
        "import '../../config/di/injector.dart';",
      if (withDio && !withFirestore)
        "import '../../core/constants/api_constants.dart';",
      "import '../../core/constants/app_design.dart';",
      "import '../../core/constants/app_texts.dart';",
      if (withPreferences)
        "import '../../core/services/preferences_service.dart';",
    ].join('\n');

    final provider = withFirestore
        ? _firestoreProvider
        : withDio
        ? _dioProvider
        : _stubProvider;

    return '$imports\n${UpdatePolicyTemplates.policy}\n'
        '$_installedProvider\n$provider\n$_gate'
        '${UpdatePolicyTemplates.suggestion(withPreferences: withPreferences)}'
        '${UpdatePolicyTemplates.view}';
  }

  static const _installedProvider = r'''
/// The installed version (`version` in pubspec.yaml, as built).
final installedVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return info.version;
});
''';

  static const _firestoreProvider = r'''
/// Watches the one `config/app_version` document.
final updatePolicyProvider = StreamProvider<UpdatePolicy>((ref) {
  return getIt<FirebaseFirestore>()
      .collection('config')
      .doc('app_version')
      .snapshots()
      .map((snapshot) {
        final data = snapshot.data();
        if (data == null) return const UpdatePolicy.none();
        return UpdatePolicy.fromMap(data);
      });
});
''';

  static const _dioProvider = r'''
/// Fetches the version policy at launch and on every return to the foreground.
final updatePolicyProvider = StreamProvider<UpdatePolicy>((ref) {
  final dio = getIt<Dio>();
  final controller = StreamController<UpdatePolicy>();

  Future<void> check() async {
    final policy = await _fetchPolicy(dio);
    if (!controller.isClosed) controller.add(policy);
  }

  final lifecycle = AppLifecycleListener(onResume: check);

  ref.onDispose(() {
    lifecycle.dispose();
    controller.close();
  });

  check();
  return controller.stream;
});

Future<UpdatePolicy> _fetchPolicy(Dio dio) async {
  try {
    final response = await dio.get<Map<String, dynamic>>(
      ApiConstants.configAppVersion,
    );
    final data = response.data;
    if (data == null) return const UpdatePolicy.none();
    return UpdatePolicy.fromMap(data);
  } catch (_) {
    return const UpdatePolicy.none();
  }
}
''';

  static const _stubProvider = r'''
/// Where the policy comes from.
final updatePolicyProvider = StreamProvider<UpdatePolicy>((ref) {
  return Stream.value(const UpdatePolicy.none());
});
''';

  static const _gate = r'''
/// Replaces the whole app while the installed version is below the backend's
/// minimum, and suggests the latest one over it.
class UpdateGate extends ConsumerWidget {
  /// Wraps [child], which is the app.
  const UpdateGate({required this.child, super.key});

  /// The app being gated.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Loading and error both read as null, which lets the app through (fail open).
    final installed = ref.watch(installedVersionProvider).value;
    final policy = ref.watch(updatePolicyProvider).value;

    final need = installed == null || policy == null
        ? UpdateNeed.none
        : policy.needOf(installed);
    if (policy != null && need == UpdateNeed.required) {
      return UpdateRequiredView(policy: policy);
    }

    return UpdateSuggestion(
      policy: need == UpdateNeed.suggested ? policy : null,
      child: child,
    );
  }
}
''';
}
