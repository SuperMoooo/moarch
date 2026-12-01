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
              "import 'error_view.dart';\n"
        : "import 'package:material_ui/material_ui.dart';\n"
              "import 'package:flutter_riverpod/flutter_riverpod.dart';\n"
              '\n'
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
///
/// The wording lives on the backend on purpose: whoever turns the app off can
/// say why, and change their mind, without waiting for a release. The copy in
/// [MaintenanceView] is only what shows when they send none.
///
/// ```json
/// { "active": true, "title": "Back at 14:00", "message": "Upgrading the database." }
/// ```
@immutable
class MaintenanceStatus {
  const MaintenanceStatus({required this.isActive, this.title, this.message});

  /// The app is available. Also what an unreadable flag resolves to.
  const MaintenanceStatus.up() : isActive = false, title = null, message = null;

  /// Reads the flag, failing open: anything unparseable is `active: false`, and
  /// blank copy falls back to [MaintenanceView]'s defaults.
  factory MaintenanceStatus.fromMap(Map<String, dynamic> map) =>
      MaintenanceStatus(
        isActive: map['active'] as bool? ?? false,
        title: _text(map['title']),
        message: _text(map['message']),
      );

  /// The value as copy, or null if it is missing, not a string, or blank.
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
///
/// A live listener, so flipping the flag empties every open app within a
/// second — no restart, no polling, one document read per change per device.
///
/// The rule for it has to allow **unauthenticated** reads:
///
/// ```
/// match /config/maintenance {
///   allow read: if true;
///   allow write: if false;   // console or admin SDK only
/// }
/// ```
///
/// A rule requiring sign-in would hide the flag from signed-out users, who are
/// exactly the ones you cannot afford to let through during an outage — and
/// the denial fails open.
/// A Riverpod provider over a get_it dependency: the status is state, so it
/// belongs to Riverpod, and Firestore is a dependency, so it comes out of the
/// locator.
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
/// How often the flag is re-read while the app stays in the foreground.
const _pollInterval = Duration(minutes: 5);

/// Polls the availability endpoint, and again when the app returns to the
/// foreground.
///
/// The endpoint must work **without a token**: add
/// `ApiConstants.configMaintenance` to `_kPublicEndpoints` in `dio_client.dart`.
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

/// Never throws. A status that cannot be read is reported as "up" — see
/// [MaintenanceGate] on why this fails open.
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
/// Where the flag comes from. Point this at whatever your backend already has
/// — a config endpoint, a document, Remote Config — and the rest of the file
/// needs no changes.
///
/// It is a `Stream` rather than a `Future` on purpose: the gate is meant to
/// close on an app that is already running, not only at launch. If your source
/// can only be polled, emit on a `Timer.periodic` and on
/// `AppLifecycleListener(onResume:)`.
///
/// Whatever you put here, make it readable **without a token**: a signed-out
/// user still has to be told the app is down.
final maintenanceStatusProvider = StreamProvider<MaintenanceStatus>((ref) {
  return Stream.value(const MaintenanceStatus.up());
});
''';

  static const _gate = r'''
/// Replaces the whole app while the backend reports maintenance.
///
/// Mount it in `MaterialApp.builder`, not inside a route — `builder` wraps the
/// Navigator, so the gate sits above every screen the router can reach,
/// including anything pushed after the flag flips:
///
/// ```dart
/// MaterialApp.router(
///   builder: (context, child) => MaintenanceGate(child: child!),
///   routerConfig: router,
/// )
/// ```
///
/// **It fails open.** While the first status is in flight, and if it cannot be
/// read at all — offline, endpoint down, rules denied — the app runs normally.
/// A fault in the check must not be able to lock out every user at once. The
/// trade-off is the other direction: a backend that is completely unreachable
/// shows your usual error states rather than this screen.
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

    // Replaces the Navigator, so nothing underneath can be reached.
    return MaintenanceView(status: status);
  }
}

/// The screen shown in place of the app. Restyle it here.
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
          title: status.title ?? 'Under maintenance',
          message:
              status.message ??
              'The app is unavailable for a moment while we finish some work. '
                  'Please try again shortly.',
          // Re-reads the flag.
          onRetry: () => ref.invalidate(maintenanceStatusProvider),
        ),
      ),
    );
  }
}
''';
}
