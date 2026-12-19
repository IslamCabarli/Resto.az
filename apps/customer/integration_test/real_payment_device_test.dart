// Disposable LOCAL Postgres + dedicated API port only. This test creates one
// order and one sandbox payment. Use the fixture's verified table ID, never a live QR or customer.
import 'package:customer/app.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/features/menu/data/menu_repository.dart';
import 'package:customer/features/menu/presentation/cart_controller.dart';
import 'package:customer/features/restaurants/presentation/restaurant_list_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../test/support/fakes.dart' show MemoryStorage;
import 'real_auth_device_test.dart' show enterRealAuthFixtureText;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'LOCAL sandbox: recover lost session response and poll until paid',
    (t) async {
      const tableId = 5;
      if (!kDebugMode || !const bool.fromEnvironment('T16_ISOLATED')) {
        fail('Debug-only; isolated table fixture required');
      }
      final c = ProviderContainer(
        overrides: [storageProvider.overrideWithValue(MemoryStorage())],
      );
      addTearDown(c.dispose);
      final config = c.read(configProvider);
      const local = 'http://10.0.2.2:18160/api/v1/';
      if (config.apiBaseUrl != local || config.discoveryBaseUrl != local) {
        fail('Use the disposable API only');
      }
      var posts = 0, polls = 0, opens = 0, completions = 0;
      String? firstKey;
      var reused = false;
      var couponsRead = false;
      c
          .read(dioProvider)
          .interceptors
          .add(
            InterceptorsWrapper(
              onRequest: (options, handler) {
                if (options.path == 'orders' && options.method == 'POST') {
                  posts++;
                }
                if (options.path == 'me/coupons') couponsRead = true;
                if (options.path.endsWith('/pay')) {
                  opens++;
                  final key = options.headers['Idempotency-Key'];
                  if (opens == 1) {
                    firstKey = key as String?;
                  } else {
                    reused = key != null && key == firstKey;
                  }
                }
                if (options.path.endsWith('/complete')) completions++;
                handler.next(options);
              },
              onResponse: (response, handler) {
                final options = response.requestOptions;
                if (options.path.startsWith('orders/') &&
                    options.method == 'GET' &&
                    response.statusCode == 200) {
                  polls++;
                }
                // Lose the first successful response on this device, after the real POST.
                if (options.path.endsWith('/pay') &&
                    opens == 1 &&
                    response.statusCode == 200) {
                  handler.reject(
                    DioException(
                      requestOptions: options,
                      type: DioExceptionType.receiveTimeout,
                    ),
                  );
                  return;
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
      await press(key('pay-order'));
      await visible(key('simulate'), 'sandbox');
      await t.tap(key('simulate'));
      await t.tap(key('simulate'));
      await visible(key('payment-error'), 'retry after lost response');
      expect(opens, 1);
      expect(completions, 0);
      final before = polls;
      await t.tap(key('simulate'));
      await t.tap(key('simulate'));
      await wait(
        () =>
            key('current-status').evaluate().isNotEmpty &&
            t.widget<Text>(key('current-status')).data == 'Ödənildi' &&
            polls > before,
        'server confirmed',
      );
      expect(t.widget<Text>(key('current-status')).data, 'Ödənildi');
      expect(opens, 2);
      expect(reused, true);
      expect(completions, 1);
      expect(posts, 1);
      expect(t.takeException(), isNull);
      debugPrint('RESTO_T16_PAYMENT_PASS');
      if (const bool.fromEnvironment('T19_ISOLATED')) {
        // The kitchen on a separate tablet accepts the paid order. This app
        // must independently receive the change through its real detail poll.
        await wait(
          () => t.widget<Text>(key('current-status')).data == 'Qəbul edildi',
          'kitchen acceptance',
        );
        debugPrint('RESTO_T19_CUSTOMER_PASS');
      }
    },
  );
}
