// Disposable LOCAL Postgres + dedicated API port only. This test creates one
// order. Use the fixture's verified table ID, never a live QR or customer.
import 'package:customer/app.dart';
import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/core/utils/money.dart';
import 'package:customer/features/auth/presentation/session_controller.dart';
import 'package:customer/features/menu/data/menu_repository.dart';
import 'package:customer/features/menu/presentation/cart_controller.dart';
import 'package:customer/features/orders/domain/order.dart';
import 'package:customer/features/restaurants/presentation/restaurant_list_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/fakes.dart' show MemoryStorage;
import 'real_auth_device_test.dart' show enterRealAuthFixtureText;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('LOCAL checkout: OTP, order, polling and history', (t) async {
    const tableId = int.fromEnvironment('T12_DEMO_TABLE_ID');
    if (!kDebugMode || tableId <= 0) {
      fail('Debug-only; isolated table fixture required');
    }
    final c = ProviderContainer(
      overrides: [storageProvider.overrideWithValue(MemoryStorage())],
    );
    addTearDown(c.dispose);
    final config = c.read(configProvider);
    const local = 'http://10.0.2.2:18120/api/v1/';
    if (config.apiBaseUrl != local || config.discoveryBaseUrl != local) {
      fail('Use the disposable API only');
    }
    var posts = 0, polls = 0;
    var couponsRead = false;
    c
        .read(dioProvider)
        .interceptors
        .add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == 'orders' && options.method == 'POST') posts++;
              if (options.path == 'me/coupons') couponsRead = true;
              handler.next(options);
            },
            onResponse: (response, handler) {
              final options = response.requestOptions;
              if (options.path.startsWith('orders/') &&
                  options.method == 'GET' &&
                  response.statusCode == 200) {
                polls++;
              }
              handler.next(response);
            },
          ),
        );
    Finder key(String k) => find.byKey(ValueKey(k));
    Future<void> wait(bool Function() condition, String milestone) async {
      for (var n = 0; n < 450; n++) {
        await t.pump(const Duration(milliseconds: 100));
        if (condition()) return;
      }
      fail('Timed out: $milestone');
    }

    Future<void> visible(Finder f, String tag) async {
      await wait(() => f.evaluate().isNotEmpty, tag);
      await t.pumpAndSettle();
    }

    Future<void> press(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const RestoApp()),
    );
    await visible(find.text('5 restoran'), 'catalog');
    final venue = c
        .read(restaurantListProvider)
        .requireValue
        .page
        .items
        .singleWhere((r) => r.name == 'Demo Nar Bağı');
    // T10 covers native QR capture. This fixture supplies only its resolved context.
    expect(
      c.read(tableProvider.notifier).select((
        restaurantId: venue.id,
        id: tableId,
        number: 5,
      )),
      isTrue,
    );
    c
        .read(routerProvider)
        .pushNamed('menu', pathParameters: {'id': venue.id.toString()});
    await visible(key('menu-items'), 'menu');
    final category = c.read(menuProvider(venue.id)).requireValue[1];
    await press(key('category-${category.id}'));
    final id = category.items.first.id;
    await press(key('plus-$id'));
    await press(key('plus-$id'));
    await press(key('open-cart'));
    await t.enterText(key('note-$id'), 'Soğansız');
    t.binding.focusedEditable = null;
    await t.pumpAndSettle();
    await press(key('checkout'));
    expect(couponsRead, false);
    await press(find.text('Daxil ol'));
    await enterRealAuthFixtureText(t, const Key('phoneInput'), '501234567');
    await press(key('requestOtp'));
    await visible(key('otpInput'), 'challenge');
    await enterRealAuthFixtureText(t, const Key('otpInput'), '123456');
    await press(key('verifyOtp'));
    await visible(find.text('Aktiv kupon yoxdur.'), 'coupon list');
    expect(couponsRead, true);
    expect(c.read(sessionProvider).asData?.value != null, true);
    await press(key('place-order'));
    await visible(key('current-status'), 'created');
    expect(c.read(cartProvider).lines, isEmpty);
    await wait(() => polls > 0, 'order status polling');
    final response = await c.read(apiClientProvider).request('orders');
    final order = CustomerOrder.fromJson((response['data'] as List).single);
    expect(order.status, OrderStatus.created);
    expect(order.table, (restaurantId: venue.id, id: tableId, number: 5));
    expect(order.items.single.quantity, 2);
    expect(order.items.single.note, 'Soğansız');
    expect(order.subtotalMinor, 2502);
    expect(order.totalMinor, order.items.single.unitMinor * 2);
    expect(c.read(routerProvider).state.uri.path, '/orders/${order.id}');
    await t.dragUntilVisible(
      key('order-summary'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: key('order-summary'),
        matching: find.text(formatMoney(order.totalMinor, locale: 'az')),
      ),
      findsWidgets,
    );
    expect(posts, 1);
    expect(t.takeException(), isNull);
    debugPrint('RESTO_T12_CHECKOUT_PASS');
  });
}
