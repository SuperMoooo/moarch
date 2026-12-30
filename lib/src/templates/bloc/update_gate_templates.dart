import '../ui/update_policy_templates.dart';

/// Generates the update gate for the flutter_bloc stack.
///
/// The mirror of `templates/riverpod/update_gate_templates.dart`: the same
/// `UpdatePolicy` and `UpdateRequiredView`, the same fail-open rule, the same
/// `MaterialApp.builder` mounting. The two providers become an
/// `UpdateGateCubit` the gate creates and owns, so nothing has to be
/// registered for it to work.
class UpdateGateTemplates {
  UpdateGateTemplates._();

  /// Returns the `shared/widgets/update_gate.dart` source.
  ///
  /// The cubit is generated against whichever backend the project has:
  /// [withFirestore] watches a document live, [withDio] fetches a config
  /// endpoint at launch and on every return to the foreground. With neither,
  /// it reports no minimum — the gate is identical in all three.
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
      "import 'package:flutter_bloc/flutter_bloc.dart';",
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

    final cubit = withFirestore
        ? _firestoreCubit
        : withDio
        ? _dioCubit
        : _stubCubit;

    return '$imports\n${UpdatePolicyTemplates.policy}\n'
        '$_installedVersion\n$cubit\n$_gate'
        '${UpdatePolicyTemplates.suggestion(withPreferences: withPreferences)}'
        '${UpdatePolicyTemplates.view}';
  }

  static const _installedVersion = r'''
/// The backend's policy, and what the installed version has to do about it.
typedef UpdateDecision = ({UpdateNeed need, UpdatePolicy policy});

/// Lets the app run: what the gate says until it knows better.
const UpdateDecision _noUpdate = (
  need: UpdateNeed.none,
  policy: UpdatePolicy.none(),
);

Future<String?> _installedVersion() async {
  try {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  } catch (_) {
    return null;
  }
}
''';

  static const _firestoreCubit = r'''
/// Watches the one `config/app_version` document, and emits what the installed
/// version has to do about it.
// ignore: prefer_file_naming_conventions
class UpdateGateCubit extends Cubit<UpdateDecision> {
  UpdateGateCubit(this._firestore) : super(_noUpdate) {
    _start();
  }

  final FirebaseFirestore _firestore;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;

  Future<void> _start() async {
    final installed = await _installedVersion();
    if (installed == null || isClosed) return;
    _subscription = _firestore
        .collection('config')
        .doc('app_version')
        .snapshots()
        .listen(
          (snapshot) {
            final data = snapshot.data();
            _apply(
              installed,
              data == null
                  ? const UpdatePolicy.none()
                  : UpdatePolicy.fromMap(data),
            );
          },
          // Fails open: see [UpdateGate].
          onError: (Object _) => _apply(installed, const UpdatePolicy.none()),
        );
  }

  void _apply(String installed, UpdatePolicy policy) {
    if (isClosed) return;
    emit((need: policy.needOf(installed), policy: policy));
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}

UpdateGateCubit _createUpdateGateCubit() =>
    UpdateGateCubit(getIt<FirebaseFirestore>());
''';

  static const _dioCubit = r'''
/// Fetches the version policy at launch and on every return to the foreground,
/// and emits what the installed version has to do about it.
// ignore: prefer_file_naming_conventions
class UpdateGateCubit extends Cubit<UpdateDecision> {
  UpdateGateCubit(this._dio) : super(_noUpdate) {
    _lifecycle = AppLifecycleListener(onResume: check);
    check();
  }

  final Dio _dio;
  late final AppLifecycleListener _lifecycle;
  String? _installed;

  /// Never throws; an unreadable policy is "no minimum".
  Future<void> check() async {
    final installed = _installed ??= await _installedVersion();
    if (installed == null || isClosed) return;

    UpdatePolicy policy;
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.configAppVersion,
      );
      final data = response.data;
      policy = data == null
          ? const UpdatePolicy.none()
          : UpdatePolicy.fromMap(data);
    } catch (_) {
      policy = const UpdatePolicy.none();
    }

    if (!isClosed) emit((need: policy.needOf(installed), policy: policy));
  }

  @override
  Future<void> close() {
    _lifecycle.dispose();
    return super.close();
  }
}

UpdateGateCubit _createUpdateGateCubit() => UpdateGateCubit(getIt<Dio>());
''';

  static const _stubCubit = r'''
/// Where the policy comes from.
// ignore: prefer_file_naming_conventions
class UpdateGateCubit extends Cubit<UpdateDecision> {
  UpdateGateCubit() : super(_noUpdate);

  /// Re-reads the policy.
  Future<void> check() async {
    // TODO: fetch the policy, compare it with `await _installedVersion()`,
    // and emit the result.
  }
}

UpdateGateCubit _createUpdateGateCubit() => UpdateGateCubit();
''';

  static const _gate = r'''
/// Replaces the whole app while the installed version is below the backend's
/// minimum, and suggests the latest one over it.
class UpdateGate extends StatelessWidget {
  /// Wraps [child], which is the app.
  const UpdateGate({required this.child, super.key});

  /// The app being gated.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _createUpdateGateCubit(),
      child: BlocBuilder<UpdateGateCubit, UpdateDecision>(
        builder: (context, decision) {
          final (:need, :policy) = decision;
          if (need == UpdateNeed.required) {
            return UpdateRequiredView(policy: policy);
          }
          return UpdateSuggestion(
            policy: need == UpdateNeed.suggested ? policy : null,
            child: child,
          );
        },
      ),
    );
  }
}
''';
}
