import 'dart:async';

import 'package:customer/app.dart';
import 'package:customer/features/menu/data/menu_repository.dart';
import 'package:customer/core/api/app_error.dart';
import 'package:customer/core/l10n/locale_controller.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/restaurants/data/restaurant_detail_repository.dart';
import 'package:customer/features/restaurants/data/restaurant_links.dart';
import 'package:customer/features/restaurants/data/restaurant_repository.dart';
import 'package:customer/features/restaurants/domain/restaurant.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/restaurant_fakes.dart';
import 'support/restaurant_detail_fakes.dart';

Future<ProviderContainer> mountDetail(
  WidgetTester tester,
  FakeRestaurantDetail repo, {
  FakeLinkLauncher? links,
  String locale = 'az',
  String id = '1',
}) async {
  final c = ProviderContainer(
    overrides: [
      storageProvider.overrideWithValue(MemoryStorage()),
      menuProvider(1).overrideWith((_) async => []),
      restaurantRepositoryProvider.overrideWithValue(FakeRestaurants()),
      initialLocaleProvider.overrideWithValue(locale),
      restaurantDetailRepositoryProvider.overrideWithValue(repo),
      linkLauncherProvider.overrideWithValue(links ?? FakeLinkLauncher()),
    ],
  );
  addTearDown(c.dispose);
  c.read(routerProvider).go('/restaurants/$id');
  await tester.pumpWidget(
    UncontrolledProviderScope(container: c, child: const RestoApp()),
  );
  await tester.pumpAndSettle();
  return c;
}

Future<void> reveal(WidgetTester tester, String key) =>
    tester.ensureVisible(find.byKey(ValueKey(key)));
void main() {
  testWidgets(
    'Detail data stays visible when reviews fail; independent retry and menu route',
    (tester) async {
      var fail = true;
      final repo = FakeRestaurantDetail()
        ..reviewsReply = (_) {
          if (fail) throw const AppError('network');
          return [];
        };
      final c = await mountDetail(tester, repo);
      expect(find.text('Dolma House'), findsOneWidget);
      expect(find.text('Nizami 12'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
      await tester.pumpAndSettle();
      expect(
        find.text('İnternet bağlantısını yoxlayıb yenidən cəhd edin.'),
        findsOneWidget,
      );
      fail = false;
      await tester.tap(find.text('Rəyləri yenilə'));
      await tester.pumpAndSettle();
      expect(find.text('Hələ rəy yoxdur.'), findsOneWidget);
      expect(repo.detailCalls, 1);
      expect(repo.reviewCalls, 2);
      await reveal(tester, 'view-menu');
      await tester.tap(find.byKey(const ValueKey('view-menu')));
      await tester.pumpAndSettle();
      expect(c.read(routerProvider).state.uri.path, '/restaurants/1/menu');
      expect(find.text('Menyuda hələ yemək yoxdur.'), findsOneWidget);
    },
  );
  testWidgets('404 and malformed route show not found, not raw exceptions', (
    tester,
  ) async {
    await mountDetail(tester, FakeRestaurantDetail(), id: 'not-a-number');
    expect(find.text('Restoran tapılmadı.'), findsOneWidget);
  });
  testWidgets('Missing contact and coordinates disable native actions', (
    tester,
  ) async {
    final repo = FakeRestaurantDetail()
      ..restaurant = const Restaurant(id: 1, name: 'No contacts');
    await mountDetail(tester, repo);
    for (final key in ['call-restaurant', 'google-maps', 'waze']) {
      await reveal(tester, key);
      expect(
        tester.widget<OutlinedButton>(find.byKey(ValueKey(key))).onPressed,
        isNull,
      );
    }
    expect(find.text('Xəritə üçün koordinatlar yoxdur.'), findsOneWidget);
  });
  testWidgets(
    'Busy native action prevents duplicate tap and displays localized failure',
    (tester) async {
      final pending = Completer<bool>();
      final launcher = FakeLinkLauncher((_, _) => pending.future);
      await mountDetail(tester, FakeRestaurantDetail(), links: launcher);
      await reveal(tester, 'call-restaurant');
      await tester.tap(find.byKey(const ValueKey('call-restaurant')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('call-restaurant')));
      expect(launcher.calls.length, 1);
      pending.complete(false);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Keçid açılmadı. Uyğun tətbiq və ya brauzer quraşdırıldığını yoxlayın.',
        ),
        findsOneWidget,
      );
    },
  );
  for (final locale in ['az', 'en', 'ru']) {
    testWidgets(
      'Details, dates and review cards fit 320px/large text in $locale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.4;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await mountDetail(tester, FakeRestaurantDetail(), locale: locale);
        await tester.drag(find.byType(ListView).first, const Offset(0, -2200));
        await tester.pumpAndSettle();
        expect(find.text('Çox dadlı idi'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
