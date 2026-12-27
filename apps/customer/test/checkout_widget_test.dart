import 'dart:async';

import 'package:customer/app.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/features/menu/presentation/cart_controller.dart';
import 'package:customer/features/restaurants/data/restaurant_detail_repository.dart';
import 'package:customer/features/restaurants/data/restaurant_repository.dart';
import 'package:dio/dio.dart' show DioException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'auth_test.dart' show FakeAuth, userJson;
import 'support/fakes.dart';
import 'support/menu_fakes.dart';
import 'support/order_fakes.dart';
import 'support/restaurant_detail_fakes.dart';
import 'support/restaurant_fakes.dart';

Finder key(String id) => find.byKey(ValueKey(id));
Future<ProviderContainer> mount(
  WidgetTester t,
  FakeAdapter fake, {
  bool guest = false,
  bool bound = true,
  String route = '/checkout',
  String locale = 'en',
  bool narrow = false,
}) async {
  if (narrow) {
    t.view.physicalSize = const Size(320, 700);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
      t.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }
  final storage = MemoryStorage();
  if (!guest) storage.values[StorageKeys.token] = 'test-only';
  final c = ProviderContainer(
    overrides: [
      testApi,
      storageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(FakeAuth()),
      initialLocaleProvider.overrideWithValue(locale),
      restaurantRepositoryProvider.overrideWithValue(FakeRestaurants()),
      restaurantDetailRepositoryProvider.overrideWithValue(
        FakeRestaurantDetail(),
      ),
    ],
  );
  addTearDown(c.dispose);
  c.read(dioProvider).httpClientAdapter = fake;
  final table = bound ? testTable : null;
  if (table != null) c.read(tableProvider.notifier).select(table);
  final item = demoMenu(1).first.items.first;
  c.read(cartProvider.notifier)
    ..add(item, table)
    ..add(item, table)
    ..note(item.id, 'Soğansız');
  c.read(routerProvider).go(route);
  await t.pumpWidget(
    UncontrolledProviderScope(container: c, child: const RestoApp()),
  );
  await t.pumpAndSettle();
  return c;
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'guest from cart returns after OTP, no private requests before login',
    (t) async {
      final fake = FakeAdapter((_) => (200, {'data': []}));
      final c = await mount(t, fake, guest: true, route: '/cart');
      await tap(t, key('checkout'));
      expect(fake.requests, isEmpty);
      await tap(t, find.text('Sign in'));
      await t.enterText(key('phoneInput'), '501234567');
      await tap(t, key('requestOtp'));
      await t.enterText(key('otpInput'), '123456');
      await tap(t, key('verifyOtp'));
      expect(c.read(routerProvider).state.uri.path, '/checkout');
      expect(fake.requests.single.path, 'me/coupons');
      expect(find.text('No active coupons.'), findsOneWidget);
      expect(find.text('Soğansız'), findsOneWidget);
    },
  );
  testWidgets(
    'coupon selection, duplicate suppression, POST totals then poll until served',
    (t) async {
      final response = Completer<(int, Object?)>();
      final fake = FakeAdapter((r) {
        if (r.path == 'me/coupons') return (200, couponList);
        if (r.method == 'POST') return response.future;
        return (
          200,
          {
            'data': {...demoOrder, 'status': 'served'},
          },
        );
      });
      final c = await mount(t, fake);
      await tap(t, find.text('No coupon').first);
      await tap(t, find.textContaining('Coupon #7').last);
      expect(find.text('13.10 ₼'), findsOneWidget);
      await t.ensureVisible(key('place-order'));
      await t.pumpAndSettle();
      await t.tap(key('place-order'));
      await t.tap(key('place-order'));
      await t.pumpAndSettle();
      expect(fake.requests.where((r) => r.method == 'POST').length, 1);
      expect(fake.requests.last.data['coupon_id'], 7);
      response.complete((201, {'data': demoOrder}));
      await t.pumpAndSettle();
      expect(c.read(cartProvider).lines, isEmpty);
      expect(t.widget<Text>(key('current-status')).data, 'Order created');
      await t.scrollUntilVisible(
        key('order-summary'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('11.00 ₼'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      expect(fake.requests.length, 2);
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(fake.requests.last.path, 'orders/101');
      expect(t.widget<Text>(key('current-status')).data, 'Served');
      await t.pump(const Duration(seconds: 15));
      expect(fake.requests.length, 3);
    },
  );
  testWidgets('unbound and empty cart do not load coupons or submit', (
    t,
  ) async {
    final fake = FakeAdapter((_) => (200, couponList));
    final c = await mount(t, fake, bound: false);
    expect(key('place-order'), findsNothing);
    expect(find.byType(FilledButton), findsOneWidget);
    c.read(cartProvider.notifier).clear();
    await t.pumpAndSettle();
    expect(key('place-order'), findsNothing);
    expect(fake.requests, isEmpty);
  });
  testWidgets('oversized coupon preview is capped at the discounted amount', (
    t,
  ) async {
    final fake = FakeAdapter(
      (_) => (
        200,
        {
          'data': [
            {...activeCoupon, 'amount_minor': 5000},
          ],
        },
      ),
    );
    await mount(t, fake);
    await tap(t, find.text('No coupon').first);
    await tap(t, find.textContaining('Coupon #7').last);
    expect(find.text('0.00 ₼'), findsOneWidget);
  });
  testWidgets('logout during create cannot restore a private receipt', (
    t,
  ) async {
    final response = Completer<(int, Object?)>();
    final fake = FakeAdapter(
      (r) => r.method == 'POST' ? response.future : (200, {'data': []}),
    );
    final c = await mount(t, fake);
    await tap(t, key('place-order'));
    expect(fake.requests.last.method, 'POST');
    await c.read(sessionProvider.notifier).logout();
    await t.pumpAndSettle();
    response.complete((201, {'data': noCouponOrder}));
    await t.pumpAndSettle();
    expect(c.read(routerProvider).state.uri.path, '/checkout');
    expect(key('current-status'), findsNothing);
    expect(find.text('Sign in'), findsOneWidget);
  });
  testWidgets(
    'polls cannot overlap and switching accounts cancels old requests',
    (t) async {
      final slow = Completer<(int, Object?)>();
      var calls = 0;
      final fake = FakeAdapter((r) {
        calls++;
        if (calls == 1) return (200, {'data': demoOrder});
        if (calls == 2) return slow.future;
        return (404, {});
      });
      final c = await mount(t, fake, route: '/orders/101');
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(calls, 2);
      final cancel = fake.requests.last.cancelToken!;
      await t.pump(const Duration(seconds: 11));
      expect(calls, 2);
      await c.read(sessionProvider.notifier).accept((
        token: 'another-fixture',
        user: AuthUser.fromJson({...userJson, 'id': 99}),
      ));
      await t.pumpAndSettle();
      expect(cancel.isCancelled, true);
      expect(calls, 3);
      slow.complete((200, {'data': demoOrder}));
      await t.pumpAndSettle();
      expect(find.text('Dolma'), findsNothing);
      expect(find.text('Order not found.'), findsOneWidget);
    },
  );
  testWidgets('wrong owner or route cannot seed a receipt', (t) async {
    final fake = FakeAdapter((_) => (404, {}));
    final c = await mount(t, fake, route: '/cart');
    final order = CustomerOrder.fromJson({...demoOrder, 'status': 'served'});
    for (final (owner, id) in [(99, 101), (7, 102)]) {
      c
          .read(routerProvider)
          .go('/orders/$id', extra: (owner: owner, order: order));
      await t.pumpAndSettle();
      expect(fake.requests.last.path, 'orders/$id');
      expect(key('current-status'), findsNothing);
    }
  });
  testWidgets('401 hides snapshots and ends polling', (t) async {
    var n = 0;
    final fake = FakeAdapter(
      (_) => ++n == 1 ? (200, {'data': demoOrder}) : (401, {}),
    );
    await mount(t, fake, route: '/orders/101');
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(key('current-status'), findsNothing);
    expect(find.text('Sign in'), findsOneWidget);
    await t.pump(const Duration(seconds: 15));
    expect(n, 2);
  });
  testWidgets('sold-out checkout keeps the cart and shows a safe message', (
    t,
  ) async {
    final fake = FakeAdapter(
      (r) => r.method == 'POST'
          ? (
              422,
              {
                'code': 'validation_failed',
                'errors': {
                  'items': ['raw private response'],
                },
              },
            )
          : (200, {'data': []}),
    );
    final c = await mount(t, fake);
    await tap(t, key('place-order'));
    expect(c.read(cartProvider).count, 2);
    expect(find.textContaining('Your cart is saved.'), findsOneWidget);
    expect(find.textContaining('raw private response'), findsNothing);
  });
  for (final withCoupon in [true, false]) {
    testWidgets(
      'lost confirmation keeps the same checkout across routes, coupon: $withCoupon',
      (t) async {
        var posted = 0;
        final fake = FakeAdapter((r) {
          if (r.method != 'POST') {
            return (200, posted == 0 ? couponList : {'data': []});
          }
          posted++;
          if (posted == 1) {
            throw DioException.connectionError(
              requestOptions: r,
              reason: 'private response',
            );
          }
          if (posted == 2) return (429, {});
          return (201, {'data': withCoupon ? demoOrder : noCouponOrder});
        });
        final c = await mount(t, fake);
        if (withCoupon) {
          await tap(t, find.text('No coupon').first);
          await tap(t, find.textContaining('Coupon #7').last);
        }
        await tap(t, key('place-order'));
        final router = c.read(routerProvider);
        router.go('/cart');
        await t.pumpAndSettle();
        router.go('/checkout');
        await t.pumpAndSettle();
        expect(posted, 1);
        expect(find.textContaining('private response'), findsNothing);
        await tap(t, key('retry-checkout'));
        expect(posted, 2);
        await tap(t, key('retry-checkout'));
        final writes = fake.requests.where((r) => r.method == 'POST');
        expect(writes.length, 3);
        final uuid = writes.first.headers['Idempotency-Key'];
        expect(uuid, isA<String>().having((s) => s.length, 'length', 36));
        for (final write in writes) {
          expect(write.headers['Idempotency-Key'], uuid);
          expect(write.data, writes.first.data);
        }
        expect(router.state.uri.path, '/orders/101');
        expect(c.read(cartProvider).lines, isEmpty);
      },
    );
  }
  testWidgets(
    'editing a cart after an uncertain submission creates a new intent',
    (t) async {
      final fake = FakeAdapter(
        (r) => r.method == 'POST' ? (503, {}) : (200, {'data': []}),
      );
      final c = await mount(t, fake);
      await tap(t, key('place-order'));
      final first = fake.requests.last.headers['Idempotency-Key'];
      c.read(cartProvider.notifier).decrement(31);
      await t.pumpAndSettle();
      expect(key('retry-checkout'), findsNothing);
      await tap(t, key('place-order'));
      expect(fake.requests.last.headers['Idempotency-Key'], isNot(first));
    },
  );
  for (final code in [422, 429, 500]) {
    testWidgets(
      'create failure $code retains cart, never retries in background',
      (t) async {
        final fake = FakeAdapter(
          (r) => r.method == 'POST'
              ? (code, {'message': 'internal'})
              : (200, {'data': []}),
        );
        final c = await mount(t, fake);
        await tap(t, key('place-order'));
        await t.pump(const Duration(seconds: 15));
        expect(fake.requests.where((r) => r.method == 'POST').length, 1);
        expect(c.read(cartProvider).count, 2);
        expect(find.text('internal'), findsNothing);
        if (code == 500) {
          expect(key('place-order'), findsNothing);
          expect(key('retry-checkout'), findsOneWidget);
        } else {
          expect(
            t.widget<FilledButton>(key('place-order')).onPressed,
            isNotNull,
          );
        }
      },
    );
  }
  testWidgets(
    'transient error keeps receipt, background pauses, access loss hides it',
    (t) async {
      var n = 0;
      final fake = FakeAdapter(
        (r) => switch (++n) {
          1 => (200, {'data': demoOrder}),
          2 => (503, {}),
          _ => (404, {}),
        },
      );
      await mount(t, fake, route: '/orders/101');
      expect(find.text('Dolma'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(find.text('Dolma'), findsOneWidget);
      expect(find.textContaining('last update'), findsOneWidget);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump(const Duration(seconds: 20));
      expect(n, 2);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(find.text('Dolma'), findsNothing);
      expect(find.text('Order not found.'), findsOneWidget);
      await t.pump(const Duration(seconds: 10));
      expect(n, 3);
    },
  );
  for (final locale in ['az', 'en', 'ru']) {
    testWidgets('checkout and receipt $locale 320px 200%', (t) async {
      final fake = FakeAdapter(
        (r) => r.method == 'POST'
            ? (
                201,
                {
                  'data': {...noCouponOrder, 'status': 'served'},
                },
              )
            : (200, {'data': []}),
      );
      await mount(t, fake, narrow: true, locale: locale);
      await t.dragUntilVisible(
        key('place-order'),
        find.byType(ListView).first,
        const Offset(0, -260),
      );
      await tap(t, key('place-order'));
      await t.dragUntilVisible(
        key('order-summary'),
        find.byType(ListView).first,
        const Offset(0, -280),
      );
      await t.pumpAndSettle();
      expect(key('order-summary'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
