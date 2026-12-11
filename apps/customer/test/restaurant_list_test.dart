import 'dart:async';

import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/api/app_error.dart';
import 'package:customer/core/l10n/locale_controller.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/restaurants/data/restaurant_repository.dart';
import 'package:customer/features/restaurants/domain/restaurant.dart';
import 'package:customer/features/restaurants/domain/restaurant_filters.dart';
import 'package:customer/features/restaurants/presentation/restaurant_list_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';
import 'support/restaurant_fakes.dart';

void main() {
  test(
    'AZN input is converted to exact integer qepik, invalid input rejected',
    () {
      expect(parseBudgetMinor('20,50'), 2050);
      expect(parseBudgetMinor('0'), 0);
      expect(parseBudgetMinor('12,5'), 1250);
      expect(parseBudgetMinor('9999999.99'), 999999999);
      expect(parseBudgetMinor('0.01'), 1);
      expect(parseBudgetMinor('35'), 3500);
      expect(parseBudgetMinor('  '), isNull);
      expect(budgetInput(3501), '35.01');
      for (final invalid in [
        '-1',
        'NaN',
        '1.001',
        '1e3',
        '.',
        '1,2.3',
        '10000000',
      ]) {
        expect(() => parseBudgetMinor(invalid), throwsFormatException);
      }
    },
  );
  test(
    'Only documented query keys, no location unless explicitly provided',
    () {
      final f = RestaurantFilters(
        query: ' Dolma ',
        minMinor: 2050,
        maxMinor: 5000,
        cuisine: 'azerbaijani',
        discountOnly: true,
        location: Coordinates(40.3777, 49.892),
      );
      expect(f.parameters(2), {
        'q': 'Dolma',
        'min_budget_minor': 2050,
        'max_budget_minor': 5000,
        'cuisine': 'azerbaijani',
        'has_discount': true,
        'lat': 40.3777,
        'lng': 49.892,
        'sort': 'rating',
        'page': 2,
        'per_page': 20,
      });
      expect(
        const RestaurantFilters(sort: RestaurantSort.distance).parameters(1),
        {'sort': 'rating', 'page': 1, 'per_page': 20},
      );
      expect(f.withLocation(null).parameters(1).containsKey('lat'), isFalse);
    },
  );
  test(
    'Restaurant model permits absent optional fields but never float money',
    () {
      final r = Restaurant.fromJson({'id': 1, 'distance_m': null});
      expect(r.averageMinor, isNull);
      expect(r.coordinates, isNull);
      for (final bad in [
        {'id': 1, 'avg_price_per_person_minor': 3500.0},
        {'id': 1, 'rating': 6},
        {'id': 1, 'lat': 91, 'lng': 0},
        {
          'id': 1,
          'cuisines': [7],
        },
      ]) {
        expect(() => Restaurant.fromJson(bad), throwsA(isA<AppError>()));
      }
    },
  );
  test(
    'GET list preserves /api/v1, exact query, public access and locale',
    () async {
      final adapter = FakeAdapter(
        (_) => (
          200,
          {
            'data': [
              {'id': 1, 'avg_price_per_person_minor': 3500},
            ],
            'meta': {'page': 1, 'per_page': 20, 'total': 1},
          },
        ),
      );
      final storage = MemoryStorage()
        ..values[StorageKeys.token] = 'not-for-public-search';
      final c = ProviderContainer(
        overrides: [storageProvider.overrideWithValue(storage)],
      );
      addTearDown(c.dispose);
      c.read(publicDioProvider).httpClientAdapter = adapter;
      final data = await c
          .read(restaurantRepositoryProvider)
          .list(const RestaurantFilters(minMinor: 2001), 1);
      expect(data.items.single.averageMinor, 3500);
      final r = adapter.requests.single;
      expect(r.uri.path, '/api/v1/restaurants');
      expect(r.queryParameters['min_budget_minor'], 2001);
      expect(r.headers['Accept-Language'], 'az');
      expect(r.headers.containsKey('Authorization'), isFalse);
    },
  );
  test(
    'Malformed paging and repeated Prism page are rejected, not appended',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example/api/v1/'));
      dio.httpClientAdapter = FakeAdapter(
        (_) => (
          200,
          {
            'data': [
              {'id': 1},
            ],
            'meta': {'page': 1, 'per_page': 20, 'total': 42},
          },
        ),
      );
      addTearDown(dio.close);
      await expectLater(
        ApiRestaurantRepository(ApiClient(dio))
            .list(const RestaurantFilters(), 2),
        throwsA(isA<AppError>()),
      );
    },
  );
  test('Paging deduplicates IDs, guards double tap, preserves data on error and retries', () async {
    final next = Completer<RestaurantPage>();
    var fail = true;
    final repo = FakeRestaurants((_, page) {
      if (page == 1) return restaurantPage(total: 41);
      if (page == 2) return next.future;
      if (fail) throw const AppError('network');
      return restaurantPage(page: 3, total: 41, ids: [3]);
    });
    final c = ProviderContainer(
      overrides: [restaurantRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    final sub = c.listen(restaurantListProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(restaurantListProvider.future);
    final notifier = c.read(restaurantListProvider.notifier);
    final loading = notifier.loadMore();
    await notifier.loadMore();
    expect(repo.calls.length, 2);
    next.complete(restaurantPage(page: 2, total: 41, ids: [1, 2]));
    await loading;
    expect(
      c.read(restaurantListProvider).requireValue.page.items.map((r) => r.id),
      [1, 2],
    );
    await notifier.loadMore();
    expect(
      c.read(restaurantListProvider).requireValue.pageError,
      isA<AppError>(),
    );
    expect(c.read(restaurantListProvider).requireValue.page.items.length, 2);
    fail = false;
    await notifier.loadMore();
    expect(
      c.read(restaurantListProvider).requireValue.page.items.map((r) => r.id),
      [1, 2, 3],
    );
    expect(c.read(restaurantListProvider).requireValue.hasMore, isFalse);
  });
  test('Filter change cancels old request and a late page cannot pollute new results', () async {
    final oldPage = Completer<RestaurantPage>();
    final repo = FakeRestaurants(
      (filters, page) => page == 2
          ? oldPage.future
          : restaurantPage(
              total: filters.query.isEmpty ? 42 : 1,
              ids: [filters.query.isEmpty ? 1 : 7],
            ),
    );
    final c = ProviderContainer(
      overrides: [restaurantRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    final sub = c.listen(restaurantListProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(restaurantListProvider.future);
    final pending = c.read(restaurantListProvider.notifier).loadMore();
    c
        .read(restaurantFiltersProvider.notifier)
        .set(const RestaurantFilters(query: 'new'));
    await c.read(restaurantListProvider.future);
    expect(repo.calls[1].cancelToken!.isCancelled, isTrue);
    oldPage.complete(restaurantPage(page: 2, total: 42, ids: [2]));
    await pending;
    expect(c.read(restaurantListProvider).requireValue.page.items.single.id, 7);
    expect(repo.calls.last.page, 1);
  });
  test(
    'Locale change refetches and empty page stops further pagination',
    () async {
      final repo = FakeRestaurants(
        (_, page) =>
            restaurantPage(page: page, total: 42, ids: page == 1 ? [1] : []),
      );
      final c = ProviderContainer(
        overrides: [
          restaurantRepositoryProvider.overrideWithValue(repo),
          storageProvider.overrideWithValue(MemoryStorage()),
        ],
      );
      addTearDown(c.dispose);
      final sub = c.listen(restaurantListProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(restaurantListProvider.future);
      await c.read(restaurantListProvider.notifier).loadMore();
      expect(c.read(restaurantListProvider).requireValue.hasMore, isFalse);
      await c.read(localeProvider.notifier).select('en');
      await c.read(restaurantListProvider.future);
      expect(repo.calls.last.page, 1);
      expect(repo.calls.length, 3);
    },
  );
}
