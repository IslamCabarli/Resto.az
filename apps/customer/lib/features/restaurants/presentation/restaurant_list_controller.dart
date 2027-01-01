import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resto_core/resto_core.dart';

import '../data/restaurant_repository.dart';
import '../domain/restaurant_filters.dart';

// A failed logout retains the same owner. A restore retry, however, can
// pass through loading before resolving to a different account or guest.
bool leftDiscoveryOwner(
  AsyncValue<AuthUser?>? before,
  AsyncValue<AuthUser?> after,
) {
  final owner = before?.asData?.value?.id;
  return owner != null && after.asData?.value?.id != owner;
}

class FiltersController extends Notifier<RestaurantFilters> {
  @override
  RestaurantFilters build() => const RestaurantFilters();
  void set(RestaurantFilters value) => state = value;
}

final restaurantFiltersProvider =
    NotifierProvider<FiltersController, RestaurantFilters>(
      FiltersController.new,
    );

class RestaurantListData {
  const RestaurantListData(
    this.page, {
    this.loadingMore = false,
    this.pageError,
    this.exhausted = false,
  });
  final RestaurantPage page;
  final bool loadingMore, exhausted;
  final Object? pageError;
  bool get hasMore => !exhausted && page.items.isNotEmpty && page.meta.hasMore;
}

final restaurantListProvider =
    AsyncNotifierProvider<RestaurantListController, RestaurantListData>(
      RestaurantListController.new,
      retry: (_, _) => null,
    );

class RestaurantListController extends AsyncNotifier<RestaurantListData> {
  int _generation = 0;
  @override
  Future<RestaurantListData> build() async {
    final generation = ++_generation;
    final filters = ref.watch(restaurantFiltersProvider);
    ref.watch(
      localeProvider,
    ); // Refetch translated data without recreating the router.
    final repository = ref.watch(restaurantRepositoryProvider);
    final cancel = CancelToken();
    ref.onDispose(() {
      cancel.cancel();
      if (_generation == generation) _generation++;
    });
    return RestaurantListData(
      await repository.list(filters, 1, cancelToken: cancel),
    );
  }

  Future<void> loadMore() async {
    final current = state.asData?.value;
    if (current == null ||
        !current.hasMore ||
        current.loadingMore ||
        state.isLoading) {
      return;
    }
    final generation = _generation;
    final filters = ref.read(restaurantFiltersProvider);
    final repository = ref.read(restaurantRepositoryProvider);
    final cancel = CancelToken();
    ref.onDispose(cancel.cancel);
    state = AsyncData(RestaurantListData(current.page, loadingMore: true));
    try {
      final page = await repository.list(
        filters,
        current.page.meta.page + 1,
        cancelToken: cancel,
      );
      if (!ref.mounted || generation != _generation) return;
      final ids = current.page.items.map((r) => r.id).toSet();
      final additions = page.items.where((r) => ids.add(r.id)).toList();
      state = AsyncData(
        RestaurantListData(
          RestaurantPage(
            List.unmodifiable([...current.page.items, ...additions]),
            page.meta,
          ),
          // A valid advancing page may overlap entirely while rankings change.
          // Empty server pages terminate; duplicate IDs alone do not hide page 3.
          exhausted: page.items.isEmpty,
        ),
      );
    } catch (error) {
      if (ref.mounted && generation == _generation) {
        state = AsyncData(RestaurantListData(current.page, pageError: error));
      }
    }
  }
}
