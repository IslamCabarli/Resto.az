import 'package:customer/app.dart';
import 'package:customer/core/api/app_error.dart';
import 'package:customer/core/l10n/generated/app_localizations.dart';
import 'package:customer/core/l10n/locale_controller.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/core/utils/money.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/auth/presentation/session_controller.dart';
import 'package:customer/features/menu/data/menu_repository.dart';
import 'package:customer/features/menu/domain/menu.dart';
import 'package:customer/features/menu/presentation/cart_controller.dart';
import 'package:customer/features/restaurants/data/restaurant_detail_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_test.dart' show FakeAuth, user;
import 'support/fakes.dart';
import 'support/menu_fakes.dart';
import 'support/restaurant_detail_fakes.dart';

Future<ProviderContainer> mount(
  WidgetTester t, {
  String locale = 'az',
  double scale = 1,
  Future<List<MenuCategory>> Function()? load,
}) async {
  t.view.physicalSize = const Size(320, 680);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final c = ProviderContainer(
    overrides: [
      storageProvider.overrideWithValue(MemoryStorage()),
      authRepositoryProvider.overrideWithValue(FakeAuth()),
      initialLocaleProvider.overrideWithValue(locale),
      restaurantDetailRepositoryProvider.overrideWithValue(
        FakeRestaurantDetail(),
      ),
      menuProvider(1)
          .overrideWith((_) async => load == null ? demoMenu(1) : await load()),
      menuProvider(2).overrideWith((_) async => demoMenu(2)),
    ],
  );
  addTearDown(c.dispose);
  c.read(routerProvider).go('/restaurants/1/menu');
  await t.pumpWidget(
    UncontrolledProviderScope(container: c, child: const RestoApp()),
  );
  await t.pumpAndSettle();
  return c;
}

Finder key(String name) => find.byKey(ValueKey(name));
Future<void> press(WidgetTester t, String name) async {
  await t.ensureVisible(key(name));
  await t.pumpAndSettle();
  await t.tap(key(name));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('guest preview survives login, logout clears note and table', (
    t,
  ) async {
    final c = await mount(t);
    c.read(tableProvider.notifier).select((restaurantId: 1, id: 44, number: 5));
    await t.pumpAndSettle();
    await press(t, 'plus-31');
    c.read(cartProvider.notifier).note(31, 'guest');
    final session = c.read(sessionProvider.notifier);
    await session.accept((token: 'test-only', user: user));
    await t.pumpAndSettle();
    expect(c.read(cartProvider).lines[31]!.note, 'guest');
    await session.logout();
    await t.pumpAndSettle();
    expect(c.read(tableProvider), isNull);
    expect(c.read(cartProvider).lines, isEmpty);
  });
  for (final locale in ['az', 'en', 'ru']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        '320px $locale $scale prices, add and remove, note and empty cart',
        (t) async {
          final c = await mount(t, locale: locale, scale: scale);
          final l = AppLocalizations.of(t.element(key('menu-items')));
          final price = find.text(formatMoney(1005, locale: locale));
          expect(
            t.widget<Text>(price).style!.decoration,
            TextDecoration.lineThrough,
          );
          expect(find.text(formatMoney(905, locale: locale)), findsOneWidget);
          expect(key('plus-33'), findsNothing);
          await press(t, 'plus-31');
          await press(t, 'plus-31');
          expect(find.text(l.cartCount(2)), findsOneWidget);
          await press(t, 'open-cart');
          expect(find.text(l.unboundCart), findsOneWidget);
          await t.ensureVisible(key('note-31'));
          await t.enterText(key('note-31'), 'Soğansız');
          await t.pumpAndSettle();
          expect(c.read(cartProvider).lines[31]!.note, 'Soğansız');
          expect(find.text(formatMoney(1810, locale: locale)), findsOneWidget);
          await press(t, 'minus-31');
          expect(c.read(cartProvider).totalMinor, 905);
          await press(t, 'minus-31');
          expect(find.text(l.cartEmpty), findsOneWidget);
          expect(t.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'changing categories, editing two notes and deleting the first preserves the second',
    (t) async {
      final c = await mount(t);
      await press(t, 'plus-31');
      await press(t, 'category-2');
      await press(t, 'plus-32');
      await press(t, 'open-cart');
      for (final id in [31, 32]) {
        await t.ensureVisible(key('note-$id'));
        await t.enterText(key('note-$id'), 'note $id');
        await t.pumpAndSettle();
      }
      await press(t, 'minus-31');
      expect(find.text('note 32'), findsOneWidget);
      expect(find.text('note 31'), findsNothing);
      c.read(routerProvider).pop();
      await t.pumpAndSettle();
      await press(t, 'open-cart');
      expect(find.text('note 32'), findsOneWidget);
    },
  );
  testWidgets(
    'cancel preserves table and cart; accepting starts a separate unbound cart',
    (t) async {
      final c = await mount(t);
      c.read(tableProvider.notifier).select((
        restaurantId: 1,
        id: 44,
        number: 5,
      ));
      await t.pumpAndSettle();
      expect(find.text('Masa 5'), findsOneWidget);
      await press(t, 'plus-31');
      c.read(routerProvider).go('/restaurants/2/menu');
      await t.pumpAndSettle();
      expect(find.text('Masa 5'), findsNothing);
      await press(t, 'plus-31');
      await t.tap(find.text('Səbəti saxla'));
      await t.pumpAndSettle();
      expect(c.read(cartProvider).table?.id, 44);
      await press(t, 'plus-31');
      await t.tap(find.text('Təmizlə və davam et'));
      await t.pumpAndSettle();
      expect(c.read(cartProvider).restaurantId, 2);
      expect(c.read(cartProvider).table, isNull);
      expect(c.read(cartProvider).count, 1);
    },
  );
  testWidgets('safe network failure, retry and empty menu', (t) async {
    var attempt = 0;
    await mount(
      t,
      locale: 'en',
      load: () async {
        if (attempt++ == 0) throw const AppError('network');
        return [];
      },
    );
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(find.text('No dishes on the menu yet.'), findsOneWidget);
  });
}
