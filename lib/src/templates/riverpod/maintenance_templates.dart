/// Generates the maintenance gate — the backend flag that empties the app.
class MaintenanceTemplates {
  MaintenanceTemplates._();

  /// Returns the `shared/widgets/maintenance_gate.dart` source.
  ///
  /// The status provider is generated against whichever backend the project
  /// has: [withFirestore] watches a document live, [withDio] polls a config
  /// endpoint. With neither, the provider is a stub that always reports "up"
  /// and carries a note on where to point it — the gate itself is identical
  /// in all three, so swapping the source later touches one provider.
  static String maintenanceGate({
    bool withFirestore = false,
    bool withDio = false,
  }) {
    final imports = withFirestore
        ? "import 'package:cloud_firestore/cloud_firestore.dart';\n"
              "import 'package:material_ui/material_ui.dart';\n"
              "import 'package:flutter_riverpod/flutter_riverpod.dart';\n"
              '\n'
              "import '../../config/di/injector.dart';\n"
              "import '../../core/constants/app_texts.dart';\n"
              "import 'error_view.dart';\n"
        : withDio
        ? "import 'dart:async';\n"
              '\n'
              "import 'package:dio/dio.dart';\n"
              "import 'package:material_ui/material_ui.dart';\n"
              "import 'package:flutter_riverpod/flutter_riverpod.dart';\n"
              '\n'
              "import '../../config/di/injector.dart';\n"
              "import '../../core/constants/api_constants.dart';\n"
              "import '../../core/constants/app_texts.dart';\n"
              "import 'error_view.dart';\n"
        : "import 'package:material_ui/material_ui.dart';\n"
              "import 'package:flutter_riverpod/flutter_riverpod.dart';\n"
              '\n'
              "import '../../core/constants/app_texts.dart';\n"
              "import 'error_view.dart';\n";

    final provider = withFirestore
        ? _firestoreProvider
        : withDio
        ? _dioProvider
        : _stubProvider;

    return '$imports$_status\n$provider\n$_gate';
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

  static const _firestoreProvider = r'''
/// Watches the one `config/maintenance` document.
final maintenanceStatusProvider = StreamProvider<MaintenanceStatus>((ref) {
  return getIt<FirebaseFirestore>()
      .collection('config')
      .doc('maintenance')
      .snapshots()
      .map((snapshot) {
        final data = snapshot.data();
        if (data == null) return const MaintenanceStatus.up();
        return MaintenanceStatus.fromMap(data);
      });
});
''';

  static const _dioProvider = r'''
const _pollInterval = Duration(minutes: 5);

/// Polls the availability endpoint, and again when the app returns to the
/// foreground.
final maintenanceStatusProvider = StreamProvider<MaintenanceStatus>((ref) {
  final dio = getIt<Dio>();
  final controller = StreamController<MaintenanceStatus>();

  Future<void> poll() async {
    final status = await _fetchStatus(dio);
    if (!controller.isClosed) controller.add(status);
  }

  final timer = Timer.periodic(_pollInterval, (_) => poll());
  final lifecycle = AppLifecycleListener(onResume: poll);

  ref.onDispose(() {
    timer.cancel();
    lifecycle.dispose();
    controller.close();
  });

  poll();
  return controller.stream;
});

Future<MaintenanceStatus> _fetchStatus(Dio dio) async {
  try {
    final response = await dio.get<Map<String, dynamic>>(
      ApiConstants.configMaintenance,
    );
    final data = response.data;
    if (data == null) return const MaintenanceStatus.up();
    return MaintenanceStatus.fromMap(data);
  } catch (_) {
    return const MaintenanceStatus.up();
  }
}
''';

  static const _stubProvider = r'''
/// Where the flag comes from.
final maintenanceStatusProvider = StreamProvider<MaintenanceStatus>((ref) {
  return Stream.value(const MaintenanceStatus.up());
});
''';

  static const _gate = r'''
/// Replaces the whole app while the backend reports maintenance.
class MaintenanceGate extends ConsumerWidget {
  /// Wraps [child], which is the app.
  const MaintenanceGate({required this.child, super.key});

  /// The app being gated.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Loading and error read as null, and null as "up" (fail open).
    final status =
        ref.watch(maintenanceStatusProvider).value ??
        const MaintenanceStatus.up();

    if (!status.isActive) return child;

    return MaintenanceView(status: status);
  }
}

/// The screen shown in place of the app.
class MaintenanceView extends ConsumerWidget {
  /// Renders [status] full-screen.
  const MaintenanceView({required this.status, super.key});

  /// The status that closed the gate, for its title and message.
  final MaintenanceStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: ErrorView(
          icon: Icons.construction_outlined,
          title: status.title ?? AppTexts.of(context).maintenanceTitle,
          message: status.message ?? AppTexts.of(context).maintenanceMessage,
          onRetry: () => ref.invalidate(maintenanceStatusProvider),
        ),
      ),
    );
  }
}
''';
}
