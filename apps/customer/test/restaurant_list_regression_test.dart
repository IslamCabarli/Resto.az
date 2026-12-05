import 'dart:async';

import 'package:customer/app.dart';
import 'package:customer/core/l10n/generated/app_localizations.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/restaurants/data/location_service.dart';
import 'package:customer/features/restaurants/data/restaurant_repository.dart';
import 'package:customer/features/restaurants/domain/restaurant.dart';
import 'package:customer/features/restaurants/domain/restaurant_filters.dart';
import 'package:customer/features/restaurants/presentation/restaurant_filters_sheet.dart';
import 'package:customer/features/restaurants/presentation/restaurant_list_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/restaurant_fakes.dart';

class DeferredLocation implements LocationService {
  final result = Completer<Coordinates>();
  @override
  Future<Coordinates> locate() => result.future;
}

Future<ProviderContainer> mountList(
  WidgetTester tester,
  FakeRestaurants repo,
  LocationService location,
) async {
  final c = ProviderContainer(
    overrides: [
      storageProvider.overrideWithValue(MemoryStorage()),
      restaurantRepositoryProvider.overrideWithValue(repo),
      locationServiceProvider.overrideWithValue(location),
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: c, child: const RestoApp()),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  for (final editSort in [false, true]) {
    testWidgets(
      'Filter apply preserves a newly completed location; edited sort=$editSort',
      (tester) async {
        final location = DeferredLocation();
        final repo = FakeRestaurants();
        await mountList(tester, repo, location);
        await tester.enterText(
          find.byKey(const ValueKey('restaurant-search')),
          'Dolma',
        );
        await tester.tap(find.text('Yaxınımda'));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('open-filters')));
        // Do not pumpAndSettle while the location progress indicator is active.
        await tester.pump(const Duration(milliseconds: 500));
        await tester.enterText(
          find.byKey(const ValueKey('min-budget')),
          '20,50',
        );
        if (editSort) {
          final dropdown = find.byType(DropdownButtonFormField<RestaurantSort>);
          await tester.ensureVisible(dropdown);
          await tester.pump(const Duration(milliseconds: 500));
          await tester.tap(dropdown);
          await tester.pump(const Duration(milliseconds: 500));
          final choice = find
              .byKey(const ValueKey('sort-option-priceAsc'))
              .last;
          await tester.ensureVisible(choice);
          await tester.pump(const Duration(milliseconds: 500));
          await tester.tap(choice);
          await tester.pump(const Duration(milliseconds: 500));
        }
        location.result.complete(Coordinates(40.3777, 49.892));
        await tester.pumpAndSettle();
        expect(repo.calls.last.filters.parameters(1)['sort'], 'distance');
        await tester.ensureVisible(find.byKey(const ValueKey('apply-filters')));
        await tester.tap(find.byKey(const ValueKey('apply-filters')));
        await tester.pumpAndSettle();
        final f = repo.calls.last.filters;
        expect(f.minMinor, 2050);
        expect(f.query, 'Dolma');
        expect(f.location!.latitude, 40.3777);
        expect(f.location!.longitude, 49.892);
        expect(f.parameters(1)['sort'], editSort ? 'price_asc' : 'distance');
        await tester.tap(find.text('Məkan aktivdir · söndür'));
        await tester.pumpAndSettle();
        final off = repo.calls.last.filters.parameters(1);
        expect(off.containsKey('lat'), isFalse);
        expect(off.containsKey('lng'), isFalse);
        expect(off['sort'], editSort ? 'price_asc' : 'rating');
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'An explicit sort applied before the GPS result is not overwritten',
    (tester) async {
      final location = DeferredLocation();
      final repo = FakeRestaurants();
      await mountList(tester, repo, location);
      await tester.tap(find.text('Yaxınımda'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('open-filters')));
      await tester.pump(const Duration(milliseconds: 500));
      final dropdown = find.byType(DropdownButtonFormField<RestaurantSort>);
      await tester.ensureVisible(dropdown);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(dropdown);
      await tester.pump(const Duration(milliseconds: 500));
      final choice = find.byKey(const ValueKey('sort-option-priceAsc')).last;
      await tester.ensureVisible(choice);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(choice);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.ensureVisible(find.byKey(const ValueKey('apply-filters')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey('apply-filters')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(repo.calls.last.filters.sort, RestaurantSort.priceAsc);
      expect(repo.calls.last.filters.location, isNull);
      location.result.complete(Coordinates(40.3777, 49.892));
      await tester.pumpAndSettle();
      expect(repo.calls.last.filters.location!.latitude, 40.3777);
      expect(repo.calls.last.filters.parameters(1)['sort'], 'price_asc');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Reset search ignores a late GPS result and never sends it', (
    tester,
  ) async {
    final location = DeferredLocation();
    final repo = FakeRestaurants((_, _) => restaurantPage(total: 0, ids: []));
    final c = await mountList(tester, repo, location);
    await tester.tap(find.text('Yaxınımda'));
    await tester.pump();
    await tester.ensureVisible(find.text('Axtarışı sıfırla'));
    await tester.tap(find.text('Axtarışı sıfırla'));
    await tester.pumpAndSettle();
    final callsAfterReset = repo.calls.length;
    location.result.complete(Coordinates(40.3777, 49.892));
    await tester.pumpAndSettle();
    expect(c.read(restaurantFiltersProvider).location, isNull);
    expect(repo.calls.length, callsAfterReset);
    expect(repo.calls.every((r) => r.filters.location == null), isTrue);
    expect(tester.takeException(), isNull);
  });

  test(
    'An advancing fully overlapping page does not hide later unique results',
    () async {
      final repo = FakeRestaurants(
        (_, page) => RestaurantPage(
          restaurantPage(ids: page == 3 ? [3, 4] : [1, 2]).items,
          PageMeta(page: page, perPage: 2, total: 6),
        ),
      );
      final c = ProviderContainer(
        overrides: [restaurantRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      final sub = c.listen(restaurantListProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(restaurantListProvider.future);
      await c.read(restaurantListProvider.notifier).loadMore();
      expect(
        c.read(restaurantListProvider).requireValue.page.items.map((r) => r.id),
        [1, 2],
      );
      expect(c.read(restaurantListProvider).requireValue.hasMore, isTrue);
      await c.read(restaurantListProvider.notifier).loadMore();
      expect(
        c.read(restaurantListProvider).requireValue.page.items.map((r) => r.id),
        [1, 2, 3, 4],
      );
      expect(repo.calls.map((r) => r.page), [1, 2, 3]);
      expect(c.read(restaurantListProvider).requireValue.hasMore, isFalse);
    },
  );

  for (final locale in ['az', 'en', 'ru']) {
    testWidgets(
      'All sort labels fit their menu and selection at 320px/200% in $locale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: RestaurantFiltersSheet(
                filters: RestaurantFilters(
                  location: Coordinates(40.3777, 49.892),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final dropdown = find.byType(DropdownButtonFormField<RestaurantSort>);
        final l = AppLocalizations.of(
          tester.element(find.byType(RestaurantFiltersSheet)),
        );
        for (final sort in RestaurantSort.values) {
          await tester.ensureVisible(dropdown);
          await tester.tap(dropdown);
          await tester.pumpAndSettle();
          final choice = find.byKey(ValueKey('sort-option-${sort.name}')).last;
          await tester.ensureVisible(choice);
          await tester.pumpAndSettle();
          final text = find
              .descendant(of: choice, matching: find.text(sortLabel(l, sort)))
              .last;
          final itemRect = tester.getRect(choice).inflate(0.5);
          final textRect = tester.getRect(text);
          expect(
            itemRect.contains(textRect.topLeft) &&
                itemRect.contains(textRect.bottomRight),
            isTrue,
            reason:
                '$locale / ${sort.name} must not be clipped inside a fixed-height menu row',
          );
          await tester.tap(choice);
          await tester.pumpAndSettle();
          expect(
            tester.state<FormFieldState<RestaurantSort>>(dropdown).value,
            sort,
          );
          final selectedText = find.text(sortLabel(l, sort)).hitTestable();
          expect(selectedText, findsOneWidget);
          final selectedRect = tester.getRect(selectedText);
          final fieldRect = tester.getRect(dropdown).inflate(0.5);
          expect(
            fieldRect.contains(selectedRect.topLeft) &&
                fieldRect.contains(selectedRect.bottomRight),
            isTrue,
          );
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
}
