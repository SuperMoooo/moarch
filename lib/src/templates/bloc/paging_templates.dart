import '../core/core_templates.dart';

/// Templates for loading a list page by page from a bloc.
///
/// The counterpart to `templates/riverpod/paging_templates.dart`: the same
/// `PagedList` state value, written by a mixin on `Bloc` instead of one on
/// `AsyncNotifier`.
class PagingTemplates {
  PagingTemplates._();

  /// Returns the generated pagedList template — `core/utils/paged_list.dart`.
  ///
  /// The first page is the screen's load event, run through `runAction` like
  /// any other, so a refresh re-dispatches it and the four first-load screens
  /// stay `AppStatusView`'s. The mixin owns only "load more", with the same
  /// one-page-at-a-time and stale-page rules as Riverpod's. It needs no
  /// `bloc_concurrency` transformer: the loading flag is emitted before the
  /// first `await`, so a second event arriving meanwhile already sees it.
  static String pagedList() =>
      r'''
import 'package:bloc/bloc.dart';

import '../constants/app_texts.dart';
import '../errors/app_exception.dart';
import '../network/paginated.dart';

''' +
      CoreTemplates.pagedListState +
      r'''

/// "Load more" for a [Bloc] whose state holds a [PagedList].
mixin PagedBlocMixin<E, S, T> on Bloc<E, S> {
  /// Loads the page after the one keyed [next].
  Future<Paginated<T>> fetchPage(Object? next);

  /// The paged list inside [state].
  PagedList<T> pagedOf(S state);

  /// [state] holding [paged] instead.
  S withPaged(S state, PagedList<T> paged);

  /// Appends the next page.
  Future<void> loadMore(Emitter<S> emit) async {
    final paged = pagedOf(state);
    if (!paged.hasMore || paged.isLoadingMore) return;

    final loading = paged.loading();
    emit(withPaged(state, loading));

    PagedList<T> settled;
    try {
      settled = loading.append(await fetchPage(paged.next));
    } on AppException catch (e) {
      settled = loading.failed(e.message);
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      settled = loading.failed(AppTexts.current.unexpectedError);
    }

    if (emit.isDone || !identical(pagedOf(state), loading)) return;
    emit(withPaged(state, settled));
  }
}
''';
}
