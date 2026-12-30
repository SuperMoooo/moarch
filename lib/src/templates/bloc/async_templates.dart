/// Templates for the bloc stack's status → loading/error/empty/body mapping.
///
/// The counterpart to `templates/riverpod/async_templates.dart`: the same four
/// screens, reached from a status field on the state rather than from an
/// `AsyncValue`. Riverpod's version has to be generic because `AsyncValue<T>`
/// carries the data; this one does not, because the caller already holds the
/// state and closes over it.
class AsyncTemplates {
  AsyncTemplates._();

  /// Returns the generated appStatus template — `core/utils/app_status.dart`.
  ///
  /// One enum for every screen rather than one per feature. That is what lets
  /// [appStatusView] exist at all: a widget cannot switch over an enum it does
  /// not know the type of.
  ///
  /// It also carries `StatusState` and `ActionBlocMixin` — bloc's `runAction`,
  /// the counterpart to Riverpod's `ActionNotifierMixin`. They sit beside the
  /// enum because the helper's whole job is choosing which [AppStatus] a
  /// failure lands on.
  static String appStatus() => r'''
import 'package:bloc/bloc.dart';

import '../constants/app_texts.dart';
import '../errors/app_exception.dart';

/// Where a screen's load is.
enum AppStatus {
  /// Nothing asked for yet.
  initial,

  /// A first load is in flight.
  loading,

  /// The screen has what it needs.
  success,

  /// The load failed; the state's `errorMessage` says why.
  failure;

  /// Whether nothing has been asked for yet.
  bool get isInitial => this == AppStatus.initial;

  /// Whether a first load is in flight.
  bool get isLoading => this == AppStatus.loading;

  /// Whether the screen has what it needs.
  bool get isSuccess => this == AppStatus.success;

  /// Whether the last load failed.
  bool get isFailure => this == AppStatus.failure;
}

/// A state [ActionBlocMixin.runAction] can move between statuses.
abstract interface class StatusState<S> {
  AppStatus get status;
  S withStatus(AppStatus status, {String? errorMessage});
}

/// Shared loading/error handling for bloc event handlers.
mixin ActionBlocMixin<E, S extends StatusState<S>> on Bloc<E, S> {
  /// Runs [action], then puts what it returned on the state with [onDone].
  ///
  /// `current` is the state once [action] is done, with whatever changed on it
  /// meanwhile, already on [AppStatus.success]. Cancelling is not a failure.
  Future<void> runAction<R>(
    Emitter<S> emit,
    Future<R> Function() action, {
    S Function(S current, R result)? onDone,
  }) async {
    final before = state.status;
    if (!before.isSuccess) emit(state.withStatus(AppStatus.loading));
    try {
      final result = await action();
      final current = state.withStatus(AppStatus.success);
      emit(onDone?.call(current, result) ?? current);
    } on CancelledException {
      if (!state.status.isLoading) return;
      emit(state.withStatus(before.isLoading ? AppStatus.initial : before));
    } on AppException catch (e) {
      emit(_failedWith(e.message));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(_failedWith(AppTexts.current.unexpectedError));
    }
  }

  /// A failure on a loaded screen is a message, not the full error screen.
  S _failedWith(String message) => state.withStatus(
    state.status.isSuccess ? AppStatus.success : AppStatus.failure,
    errorMessage: message,
  );
}
''';

  /// Returns the generated appStatusView template.
  ///
  /// The whole point of it: a generated view's `builder` becomes one call
  /// instead of a `switch` whose arms are the same three shells in every
  /// feature anyone will ever scaffold.
  static String appStatusView() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import './empty_view.dart';
import './error_view.dart';
import '../../core/utils/app_status.dart';

/// Draws a screen's [AppStatus] as a skeleton, a failure, an empty state or the
/// body.
class AppStatusView extends StatelessWidget {
  /// Creates the shell around a screen's [builder].
  const AppStatusView({
    super.key,
    required this.status,
    required this.builder,
    this.skeleton,
    this.isEmpty = false,
    this.emptyTitle,
    this.emptyMessage,
    this.emptyIcon,
    this.emptyActionLabel,
    this.onEmptyAction,
    this.onRefresh,
    this.errorTitle,
    this.message,
    this.onRetry,
  });

  /// Which screen to draw.
  final AppStatus status;

  /// The body, drawn on [AppStatus.success].
  final WidgetBuilder builder;

  /// Shimmered while the first load runs.
  final WidgetBuilder? skeleton;

  /// Whether a loaded screen has nothing to draw, e.g. `state.items.isEmpty`.
  final bool isEmpty;

  /// Copy for the empty state.
  final String? emptyTitle;
  final String? emptyMessage;
  final IconData? emptyIcon;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;

  /// Lets the empty state be pulled to reload.
  final RefreshCallback? onRefresh;

  /// Copy for the failed state.
  final String? errorTitle;
  final String? message;

  /// Shows a retry button on failure.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      AppStatus.initial || AppStatus.loading => _loading(context),
      AppStatus.failure => ErrorView(
        title: errorTitle,
        message: message,
        onRetry: onRetry,
      ),
      AppStatus.success when isEmpty => EmptyView(
        title: emptyTitle,
        message: emptyMessage,
        icon: emptyIcon ?? Icons.inbox_outlined,
        actionLabel: emptyActionLabel,
        onAction: onEmptyAction,
        onRefresh: onRefresh,
      ),
      AppStatus.success => builder(context),
    };
  }

  Widget _loading(BuildContext context) {
    final shape = skeleton;
    if (shape == null) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }
    return Skeletonizer(child: shape(context));
  }
}
''';
}
