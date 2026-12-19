// LOCAL disposable Android emulator, demo catalog. No order submission.
import 'package:customer/app.dart';
import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/l10n/locale_controller.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/core/utils/money.dart';
import 'package:customer/features/menu/data/menu_repository.dart';
import 'package:customer/features/menu/presentation/cart_controller.dart';
import 'package:customer/features/restaurants/presentation/restaurant_list_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/fakes.dart' show MemoryStorage;
import 'auth_device_test.dart' show waitFor;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Real demo menu, languages, preview, note and removal', (
    tester,
  ) async {
    final c = ProviderContainer(
      overrides: [storageProvider.overrideWithValue(MemoryStorage())],
    );
    addTearDown(c.dispose);
    expect(
      c.read(configProvider).discoveryBaseUrl,
      'http://10.0.2.2:8000/api/v1/',
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const RestoApp()),
    );
    await waitFor(tester, find.text('5 restoran'));
    await tester.pumpAndSettle();
    final id = c.read(restaurantListProvider).requireValue.page.items.first.id;
    c.read(routerProvider).pushNamed('menu', pathParameters: {'id': '$id'});
    Finder key(String s) => find.byKey(ValueKey(s));
    Future<void> press(String s) async {
      await tester.ensureVisible(key(s));
      await tester.pumpAndSettle();
      await tester.tap(key(s));
      await tester.pumpAndSettle();
    }

    await waitFor(tester, key('menu-items'));
    await tester.pumpAndSettle();
    final names = <String>{};
    for (final code in ['en', 'ru', 'az']) {
      await c.read(localeProvider.notifier).select(code);
      await tester.pump();
      await waitFor(tester, key('menu-items'));
      await tester.pumpAndSettle();
      final categories = c.read(menuProvider(id)).requireValue;
      expect(categories.length, 4);
      expect(categories.expand((c) => c.items).length, 28);
      names.add(categories.first.items.first.name);
    }
    expect(names.length, 3);
    final main = c.read(menuProvider(id)).requireValue[1];
    final dish = main.items.first;
    expect(dish.priceMinor, 1251);
    await press('category-${main.id}');
    if (dish.discountPercent != null) {
      expect(dish.unitMinor, 1001);
      expect(
        tester
            .widget<Text>(find.text(formatMoney(1251, locale: 'az')).first)
            .style!
            .decoration,
        TextDecoration.lineThrough,
      );
      debugPrint('RESTO_T09_DISCOUNT_PASS');
    }
    await press('plus-${dish.id}');
    await press('plus-${dish.id}');
    expect(c.read(cartProvider).totalMinor, 2 * dish.unitMinor);
    await press('open-cart');
    final note = key('note-${dish.id}');
    await tester.ensureVisible(note);
    await tester.enterText(note, 'Soğansız');
    tester.binding.focusedEditable = null;
    await tester.pumpAndSettle();
    c.read(routerProvider).pop();
    await tester.pumpAndSettle();
    await press('open-cart');
    expect(find.text('Soğansız'), findsOneWidget);
    await press('minus-${dish.id}');
    await press('minus-${dish.id}');
    expect(c.read(cartProvider).lines, isEmpty);
    expect(tester.takeException(), isNull);
    debugPrint('RESTO_T09_MENU_PASS');
  });
}
