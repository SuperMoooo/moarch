import '../core/core_templates.dart';

/// Templates for loading a list page by page from a notifier.
///
/// The counterpart to `templates/bloc/paging_templates.dart`: the same
/// `PagedList` state value, written by a mixin on `AsyncNotifier` instead of
/// one on `Bloc`.
class PagingTemplates {
  PagingTemplates._();

  /// Returns the generated pagedList template — `core/utils/paged_list.dart`.
  ///
  /// The first page is `build()`'s, so a refresh is `ref.invalidate` and the
  /// four first-load screens stay `AppAsyncView`'s. The mixin owns only "load
  /// more": one page at a time, and a page that lands after the list it
  /// belonged to was refreshed away is dropped rather than appended to the new
  /// one — the race mo_infinite_scroll's generation counter guarded, here
  /// guarded by identity, since a refresh always builds a new `PagedList`.
  static String pagedList() =>
      r'''
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_texts.dart';
import '../errors/app_exception.dart';
import '../network/paginated.dart';

''' +
      CoreTemplates.pagedListState +
      r'''

/// "Load more" for an [AsyncNotifier] whose state holds a [PagedList].
mixin PagedNotifierMixin<S, T> on AsyncNotifier<S> {
  /// Loads the page after the one keyed [next].
  Future<Paginated<T>> fetchPage(Object? next);

  /// The paged list inside [state].
  PagedList<T> pagedOf(S state);

  /// [state] holding [paged] instead.
  S withPaged(S state, PagedList<T> paged);

  /// Appends the next page.
  Future<void> loadMore() async {
    if (state.isLoading) return;
    final current = state.value;
    if (current == null) return;
    final paged = pagedOf(current);
    if (!paged.hasMore || paged.isLoadingMore) return;

    final loading = paged.loading();
    state = AsyncData(withPaged(current, loading));

    PagedList<T> settled;
    try {
      settled = loading.append(await fetchPage(paged.next));
    } on AppException catch (e) {
      settled = loading.failed(e.message);
    } catch (_) {
      settled = loading.failed(AppTexts.current.unexpectedError);
    }

    if (!ref.mounted || state.isLoading) return;
    final latest = state.value;
    if (latest == null || !identical(pagedOf(latest), loading)) return;
    state = AsyncData(withPaged(latest, settled));
  }
}
''';
}
