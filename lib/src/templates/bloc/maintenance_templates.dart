/// Generates the maintenance gate — the backend flag that empties the app —
/// for the flutter_bloc stack.
///
/// The mirror of `templates/riverpod/maintenance_templates.dart`: the same
/// `MaintenanceStatus`, the same fail-open rule, the same
/// `MaterialApp.builder` mounting. Riverpod's `StreamProvider` becomes a
/// `MaintenanceCubit` the gate creates and owns, so the gate needs nothing
/// registered anywhere to work.
class MaintenanceTemplates {
  MaintenanceTemplates._();

  /// Returns the `shared/widgets/maintenance_gate.dart` source.
  ///
  /// The cubit's source is generated against whichever backend the project
  /// has: [withFirestore] watches a document live, [withDio] polls a config
  /// endpoint. With neither, it always reports "up" and carries a note on
  /// where to point it — the gate itself is identical in all three, so
  /// swapping the source later touches one class.
  static String maintenanceGate({
    bool withFirestore = false,
    bool withDio = false,
  }) {
    final imports = withFirestore
        ? "import 'dart:async';\n"
              '\n'
              "import 'package:cloud_firestore/cloud_firestore.dart';\n"
              "import 'package:material_ui/material_ui.dart';\n"
              "import 'package:flutter_bloc/flutter_bloc.dart';\n"
              '\n'
              "import '../../config/di/injector.dart';\n"
              "import '../../core/constants/app_texts.dart';\n"
              "import 'error_view.dart';\n"
        : withDio
        ? "import 'dart:async';\n"
              '\n'
              "import 'package:dio/dio.dart';\n"
              "import 'package:material_ui/material_ui.dart';\n"
              "import 'package:flutter_bloc/flutter_bloc.dart';\n"
              '\n'
              "import '../../config/di/injector.dart';\n"
              "import '../../core/constants/api_constants.dart';\n"
              "import '../../core/constants/app_texts.dart';\n"
              "import 'error_view.dart';\n"
        : "import 'package:material_ui/material_ui.dart';\n"
              "import 'package:flutter_bloc/flutter_bloc.dart';\n"
              '\n'
              "import '../../core/constants/app_texts.dart';\n"
              "import 'error_view.dart';\n";

    final cubit = withFirestore
        ? _firestoreCubit
        : withDio
        ? _dioCubit
        : _stubCubit;

    return '$imports$_status\n$cubit\n$_gate';
  }

  static const _status = r'''

/// What the backend says about availability.
@immutable
class MaintenanceStatus {
  const MaintenanceStatus({required this.isActive, this.title, this.message});

  /// The app is available.
  const MaintenanceStatus.up() : isActive = false, title = null, message = null;

  /// Reads the flag, failing open: anything unparseable is `active: false`, and
  /// blank copy falls back to [MaintenanceView]'s defaults.
  factory MaintenanceStatus.fromMap(Map<String, dynamic> map) =>
      MaintenanceStatus(
        isActive: map['active'] as bool? ?? false,
        title: _text(map['title']),
        message: _text(map['message']),
      );

  static String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Whether the app should be blocked.
  final bool isActive;

  /// Heading shown in place of the app, or null for the default.
  final String? title;

  /// Body text shown in place of the app, or null for the default.
  final String? message;
}
''';

  static const _firestoreCubit = r'''
/// Watches the one `config/maintenance` document.
// ignore: prefer_file_naming_conventions
class MaintenanceCubit extends Cubit<MaintenanceStatus> {
  MaintenanceCubit(this._firestore) : super(const MaintenanceStatus.up()) {
    _subscription = _firestore
        .collection('config')
        .doc('maintenance')
        .snapshots()
        .listen(
          (snapshot) {
            final data = snapshot.data();
            emit(
              data == null
                  ? const MaintenanceStatus.up()
                  : MaintenanceStatus.fromMap(data),
            );
          },
          // Fails open: see [MaintenanceGate].
          onError: (Object _) => emit(const MaintenanceStatus.up()),
        );
  }

  final FirebaseFirestore _firestore;
  late final StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>
  _subscription;

  /// Re-reads the flag.
  Future<void> refresh() async {}

  @override
  Future<void> close() {
    _subscription.cancel();
    return super.close();
  }
}

MaintenanceCubit _createMaintenanceCubit() =>
    MaintenanceCubit(getIt<FirebaseFirestore>());
''';

  static const _dioCubit = r'''
const _pollInterval = Duration(minutes: 5);

/// Polls the availability endpoint, and again when the app returns to the
/// foreground.
// ignore: prefer_file_naming_conventions
class MaintenanceCubit extends Cubit<MaintenanceStatus> {
  MaintenanceCubit(this._dio) : super(const MaintenanceStatus.up()) {
    _timer = Timer.periodic(_pollInterval, (_) => refresh());
    _lifecycle = AppLifecycleListener(onResume: refresh);
    refresh();
  }

  final Dio _dio;
  late final Timer _timer;
  late final AppLifecycleListener _lifecycle;

  /// Never throws; an unreadable status is "up".
  Future<void> refresh() async {
    if (isClosed) return;
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.configMaintenance,
      );
      final data = response.data;
      if (isClosed) return;
      emit(
        data == null
            ? const MaintenanceStatus.up()
            : MaintenanceStatus.fromMap(data),
      );
    } catch (_) {
      if (!isClosed) emit(const MaintenanceStatus.up());
    }
  }

  @override
  Future<void> close() {
    _timer.cancel();
    _lifecycle.dispose();
    return super.close();
  }
}

MaintenanceCubit _createMaintenanceCubit() => MaintenanceCubit(getIt<Dio>());
''';

  static const _stubCubit = r'''
/// Where the flag comes from.
// ignore: prefer_file_naming_conventions
class MaintenanceCubit extends Cubit<MaintenanceStatus> {
  MaintenanceCubit() : super(const MaintenanceStatus.up());

  /// What the gate's retry button calls.
  Future<void> refresh() async {
    // TODO: re-read the flag and emit the result.
  }
}

MaintenanceCubit _createMaintenanceCubit() => MaintenanceCubit();
''';

  static const _gate = r'''
/// Replaces the whole app while the backend reports maintenance.
class MaintenanceGate extends StatelessWidget {
  /// Wraps [child], which is the app.
  const MaintenanceGate({required this.child, super.key});

  /// The app being gated.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _createMaintenanceCubit(),
      child: BlocBuilder<MaintenanceCubit, MaintenanceStatus>(
        builder: (context, status) {
          if (!status.isActive) return child;

          return MaintenanceView(status: status);
        },
      ),
    );
  }
}

/// The screen shown in place of the app.
class MaintenanceView extends StatelessWidget {
  /// Renders [status] full-screen.
  const MaintenanceView({required this.status, super.key});

  /// The status that closed the gate, for its title and message.
  final MaintenanceStatus status;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ErrorView(
          icon: Icons.construction_outlined,
          title: status.title ?? AppTexts.of(context).maintenanceTitle,
          message: status.message ?? AppTexts.of(context).maintenanceMessage,
          onRetry: () => context.read<MaintenanceCubit>().refresh(),
        ),
      ),
    );
  }
}
''';
}
