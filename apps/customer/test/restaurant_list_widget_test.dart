import 'package:customer/app.dart';
import 'package:customer/core/l10n/generated/app_localizations.dart';
import 'package:customer/features/restaurants/data/location_service.dart';
import 'package:customer/features/restaurants/data/restaurant_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'support/fakes.dart';
import 'support/restaurant_fakes.dart';

class DeniedLocation implements LocationService {
  int calls = 0;
  @override
  Future<Coordinates> locate() async {
    calls++;
    throw const LocationFailure(LocationIssue.denied);
  }
}

Future<void> mount(
  WidgetTester tester,
  FakeRestaurants repo, {
  String locale = 'az',
  LocationService? location,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storageProvider.overrideWithValue(MemoryStorage()),
        initialLocaleProvider.overrideWithValue(locale),
        restaurantRepositoryProvider.overrideWithValue(repo),
        if (location != null)
          locationServiceProvider.overrideWithValue(location),
      ],
      child: const RestoApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final entry in {
    'az': 'Azərbaycan (demo)',
    'en': 'Azerbaijani (demo)',
    'ru': 'Азербайджанская (демо)',
  }.entries) {
    testWidgets('Real cuisine codes survive an empty result in ${entry.key}', (
      tester,
    ) async {
      final repo = FakeRestaurants((filters, page) {
        if (filters.cuisine != null) return restaurantPage(total: 0, ids: []);
        return const RestaurantPage([
          Restaurant(
            id: 3,
            name: 'Demo',
            cuisines: ['demo-azerbaijani', 'demo-azerbaijani', 'grill'],
          ),
        ], PageMeta(page: 1, perPage: 20, total: 1));
      });
      await mount(tester, repo, locale: entry.key);
      final open = find.byKey(const ValueKey('open-filters'));
      await tester.tap(open);
      await tester.pumpAndSettle();
      final option = find.widgetWithText(ChoiceChip, entry.value);
      expect(option, findsOneWidget);
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pumpAndSettle();
      final apply = find.byKey(const ValueKey('apply-filters'));
      await tester.ensureVisible(apply);
      await tester.pumpAndSettle();
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(
        repo.calls.last.filters.parameters(1)['cuisine'],
        'demo-azerbaijani',
      );
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(option).selected, isTrue);
    });
  }

  testWidgets('Search waits 400ms, coalesces typing and clears query', (
    tester,
  ) async {
    final repo = FakeRestaurants();
    await mount(tester, repo);
    final input = find.byKey(const ValueKey('restaurant-search'));
    await tester.enterText(input, 'Do');
    await tester.pump(const Duration(milliseconds: 399));
    expect(repo.calls.length, 1);
    await tester.enterText(input, 'Dolma');
    await tester.pump(const Duration(milliseconds: 399));
    expect(repo.calls.length, 1);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(repo.calls.last.filters.query, 'Dolma');
    expect(repo.calls.length, 2);
    await tester.tap(find.byTooltip('Axtarışı təmizlə'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(repo.calls.last.filters.query, '');
  });
  for (final invalid in ['-20', '1e2', '12 34', '1234567.899', ' 1234567.89']) {
    testWidgets('pasting $invalid cannot silently apply a different budget', (
      t,
    ) async {
      final repo = FakeRestaurants();
      await mount(t, repo, locale: 'en');
      await t.tap(find.byKey(const ValueKey('open-filters')));
      await t.pumpAndSettle();
      final field = find.byKey(const ValueKey('min-budget'));
      await t.enterText(field, invalid);
      await t.tap(find.byKey(const ValueKey('apply-filters')));
      await t.pumpAndSettle();
      expect(repo.calls, hasLength(1));
      expect(find.text('Enter an amount, e.g. 20.50.'), findsOneWidget);
      await t.enterText(field, '20.50');
      await t.pumpAndSettle();
      expect(find.text('Enter an amount, e.g. 20.50.'), findsNothing);
      await t.tap(find.byKey(const ValueKey('apply-filters')));
      await t.pumpAndSettle();
      expect(repo.calls.last.filters.minMinor, 2050);
    });
  }

  for (final locale in ['az', 'en', 'ru']) {
    testWidgets(
      'invalid maximum returns to view on a small screen in $locale',
      (t) async {
        t.view.physicalSize = const Size(320, 700);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final repo = FakeRestaurants();
        await mount(t, repo, locale: locale);
        final open = find.byKey(const ValueKey('open-filters'));
        await Scrollable.ensureVisible(t.element(open), alignment: 0.5);
        await t.pumpAndSettle();
        await t.tap(open.hitTestable());
        await t.pumpAndSettle();
        final field = find.byKey(const ValueKey('max-budget'));
        final l = AppLocalizations.of(t.element(field));
        await t.enterText(field, '2,333');
        FocusManager.instance.primaryFocus?.unfocus();
        await t.pumpAndSettle();
        final apply = find.byKey(const ValueKey('apply-filters'));
        await Scrollable.ensureVisible(t.element(apply), alignment: 0.5);
        await t.pumpAndSettle();
        await t.tap(apply.hitTestable());
        await t.pumpAndSettle();
        expect(repo.calls, hasLength(1));
        expect(find.text(l.budgetInvalid).hitTestable(), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Budget validation and chips send integer minor fields and reset page',
    (tester) async {
      final repo = FakeRestaurants();
      await mount(tester, repo);
      await tester.tap(find.byKey(const ValueKey('open-filters')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('min-budget')), '50');
      await tester.enterText(find.byKey(const ValueKey('max-budget')), '20');
      await tester.tap(find.byKey(const ValueKey('apply-filters')));
      await tester.pumpAndSettle();
      expect(
        find.text('Minimum maksimumdan böyük ola bilməz.'),
        findsOneWidget,
      );
      expect(repo.calls.length, 1);
      await tester.enterText(find.byKey(const ValueKey('min-budget')), '20,50');
      await tester.enterText(find.byKey(const ValueKey('max-budget')), '50');
      await tester.pumpAndSettle();
      expect(find.text('Minimum maksimumdan böyük ola bilməz.'), findsNothing);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Azərbaycan'));
      await tester.tap(find.byType(SwitchListTile));
      await tester.tap(find.byKey(const ValueKey('apply-filters')));
      await tester.pumpAndSettle();
      final f = repo.calls.last.filters;
      expect(f.minMinor, 2050);
      expect(f.maxMinor, 5000);
      expect(f.cuisine, 'azerbaijani');
      expect(f.discountOnly, isTrue);
      expect(repo.calls.last.page, 1);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Empty, initial error and retry are localized and recover', (
    tester,
  ) async {
    var fail = true;
    final repo = FakeRestaurants((_, _) {
      if (fail) throw const AppError('network');
      return restaurantPage(total: 0, ids: []);
    });
    await mount(tester, repo);
    expect(
      find.text('İnternet bağlantısını yoxlayıb yenidən cəhd edin.'),
      findsOneWidget,
    );
    fail = false;
    await tester.tap(find.text('Yenidən cəhd et'));
    await tester.pumpAndSettle();
    expect(
      find.text('Uyğun restoran tapılmadı. Axtarışı və filtrləri dəyişin.'),
      findsOneWidget,
    );
  });
  testWidgets(
    'Location is never requested on startup; denial does not block browsing',
    (tester) async {
      final location = DeniedLocation();
      final repo = FakeRestaurants();
      await mount(tester, repo, location: location);
      expect(location.calls, 0);
      await tester.tap(find.text('Yaxınımda'));
      await tester.pumpAndSettle();
      expect(location.calls, 1);
      expect(repo.calls.length, 1);
      expect(
        find.text(
          'Məkan icazəsi verilmədi. Restoranlara yenə baxa bilərsiniz.',
        ),
        findsOneWidget,
      );
    },
  );
  for (final locale in ['az', 'en', 'ru']) {
    testWidgets('List and filter sheet fit 320px and large text in $locale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await mount(tester, FakeRestaurants(), locale: locale);
      await tester.tap(find.byKey(const ValueKey('open-filters')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
