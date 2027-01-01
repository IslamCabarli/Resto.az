import 'dart:async';

import 'package:customer/app.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/features/restaurants/data/location_service.dart';
import 'package:customer/features/restaurants/data/restaurant_repository.dart';
import 'package:customer/features/restaurants/domain/restaurant_filters.dart';
import 'package:customer/features/restaurants/presentation/restaurant_list_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'auth_test.dart' show FakeAuth, userJson;
import 'checkout_widget_test.dart' show key, tap;
import 'restaurant_list_regression_test.dart' show DeferredLocation;
import 'support/fakes.dart';
import 'support/restaurant_fakes.dart';

class _Browse {
  _Browse({FakeRestaurants? restaurants})
    : repo = restaurants ?? FakeRestaurants();
  final FakeRestaurants repo;
  final gps = DeferredLocation();
  final auth = FakeAuth();
  final storage = MemoryStorage()..values[StorageKeys.token] = 'test-only';
  late final c = ProviderContainer(
    overrides: [
      testApi,
      storageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(auth),
      restaurantRepositoryProvider.overrideWithValue(repo),
      locationServiceProvider.overrideWithValue(gps),
    ],
  );

  Future<void> start(WidgetTester t) async {
    addTearDown(c.dispose);
    c.read(dioProvider).httpClientAdapter = FakeAdapter((_) => (503, {}));
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const RestoApp()),
    );
    await t.pumpAndSettle();
    expect(c.read(sessionProvider).requireValue?.id, 7);
  }

  Future<void> search(WidgetTester t) async {
    await t.enterText(key('restaurant-search'), 'previous-search');
    await t.pump(const Duration(milliseconds: 450));
    c
        .read(restaurantFiltersProvider.notifier)
        .set(
          const RestaurantFilters(
            query: 'previous-search',
            minMinor: 2300,
            discountOnly: true,
          ).withLocation(Coordinates(0.01, 0.01)),
        );
    await t.pumpAndSettle();
    expect(repo.calls.last.filters.location, isNotNull);
  }

  void expectClean(WidgetTester t, int after) {
    expect(find.text('previous-search'), findsNothing);
    expect(
      t.widget<TextField>(key('restaurant-search')).controller!.text,
      isEmpty,
    );
    final clean = const RestaurantFilters().parameters(1);
    expect(c.read(restaurantFiltersProvider).parameters(1), clean);
    for (final r in repo.calls.skip(after)) {
      expect(r.filters.parameters(1), clean);
    }
  }
}

void main() {
  for (final change in [
    'logout',
    'switch',
    'profile logout',
    'delete',
    'expired restore',
  ]) {
    testWidgets('$change clears previous search, budget and coordinates', (
      t,
    ) async {
      final b = _Browse();
      await b.start(t);
      await b.search(t);
      if (change == 'profile logout') {
        b.c.read(routerProvider).go('/profile');
        await t.pumpAndSettle();
      }
      final count = b.repo.calls.length;
      final session = b.c.read(sessionProvider.notifier);
      if (change == 'switch') {
        await session.accept((
          token: 'test-next',
          user: AuthUser.fromJson({...userJson, 'id': 8}),
        ));
      } else if (change == 'expired restore') {
        b.auth.restoreError = const AppError('unauthorized', status: 401);
        await session.retry();
      } else if (change == 'delete') {
        b.c.read(dioProvider).httpClientAdapter = FakeAdapter(
          (_) => (204, null),
        );
        final deletion = session.deleteAccount(7);
        await t.pumpAndSettle();
        await deletion;
      } else {
        await session.logout();
      }
      b.c.read(routerProvider).go('/');
      await t.pumpAndSettle();
      b.c.invalidate(restaurantListProvider);
      await t.pumpAndSettle();
      expect(b.repo.calls.length, greaterThan(count));
      b.expectClean(t, count);
    });
  }

  testWidgets(
    'a location lookup behind the profile cannot leak into guest search',
    (t) async {
      final b = _Browse();
      await b.start(t);
      await t.tap(find.text('Yaxınımda'));
      await t.pump();
      final router = b.c.read(routerProvider);
      final profile = router.push<void>('/profile');
      await t.pump(const Duration(milliseconds: 550));
      final count = b.repo.calls.length;
      await b.c.read(sessionProvider.notifier).logout();
      b.gps.result.complete(Coordinates(0.01, 0.01));
      await t.pump(const Duration(milliseconds: 500));
      router.pop();
      await t.pumpAndSettle();
      await profile;
      b.expectClean(t, count);
    },
  );

  testWidgets('no delayed GPS or debounced text after sign out', (t) async {
    final b = _Browse();
    await b.start(t);
    await t.tap(find.text('Yaxınımda'));
    await t.pump();
    await t.enterText(key('restaurant-search'), 'previous-search');
    final count = b.repo.calls.length;
    await b.c.read(sessionProvider.notifier).logout();
    b.gps.result.complete(Coordinates(0.01, 0.01));
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    b.expectClean(t, count);
    expect(find.text('Yaxınımda'), findsOneWidget);
  });

  testWidgets('a late page with the old owner cannot replace the public list', (
    t,
  ) async {
    final latePage = Completer<RestaurantPage>();
    final b = _Browse(
      restaurants: FakeRestaurants(
        (filters, page) =>
            filters.location == null ? restaurantPage() : latePage.future,
      ),
    );
    await b.start(t);
    b.c
        .read(restaurantFiltersProvider.notifier)
        .set(const RestaurantFilters().withLocation(Coordinates(0.01, 0.01)));
    await t.pump();
    final old = b.repo.calls.last.cancelToken!;
    final count = b.repo.calls.length;
    await b.c.read(sessionProvider.notifier).logout();
    await t.pump();
    latePage.complete(restaurantPage(ids: [98]));
    await t.pumpAndSettle();
    expect(old.isCancelled, isTrue);
    b.expectClean(t, count);
    expect(
      b.c.read(restaurantListProvider).requireValue.page.items.single.id,
      1,
    );
  });

  testWidgets('old filter sheet closes and cannot reapply the budget', (
    t,
  ) async {
    final b = _Browse();
    await b.start(t);
    await b.search(t);
    await tap(t, key('open-filters'));
    expect(key('min-budget'), findsOneWidget);
    final count = b.repo.calls.length;
    await b.c.read(sessionProvider.notifier).logout();
    await t.pumpAndSettle();
    expect(key('min-budget'), findsNothing);
    b.expectClean(t, count);
  });

  testWidgets(
    'failed logout and same owner profile updates preserve the search',
    (t) async {
      final b = _Browse();
      await b.start(t);
      await b.search(t);
      b.auth.logoutError = const AppError('network');
      final session = b.c.read(sessionProvider.notifier);
      await expectLater(session.logout(), throwsA(isA<AppError>()));
      await session.accept((
        token: 'test-same',
        user: AuthUser.fromJson({...userJson, 'name': 'Updated'}),
      ));
      await t.pumpAndSettle();
      expect(find.text('previous-search'), findsOneWidget);
      expect(b.c.read(restaurantFiltersProvider).location, isNotNull);
    },
  );
}
