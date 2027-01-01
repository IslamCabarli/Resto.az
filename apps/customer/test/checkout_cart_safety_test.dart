import 'dart:async';

import 'package:customer/core/router/app_router.dart';
import 'package:customer/features/menu/presentation/cart_controller.dart';
import 'package:customer/features/qr/presentation/scan_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'auth_test.dart' show userJson;
import 'checkout_widget_test.dart' show key, mount, tap;
import 'support/fakes.dart';
import 'support/menu_fakes.dart';
import 'support/order_fakes.dart';

Future<void> _scan(
  WidgetTester t,
  ProviderContainer c,
  MenuTable target,
) async {
  final public = FakeAdapter((r) {
    if (r.path == 'tables/resolve') {
      return (
        200,
        {
          'data': {
            'restaurant': {'id': target.restaurantId},
            'table': {'id': target.id, 'number': target.number},
          },
        },
      );
    }
    return (200, {'data': []});
  });
  c.read(publicDioProvider).httpClientAdapter = public;
  unawaited(
    c
        .read(routerProvider)
        .pushNamed<void>('scan', extra: TableLink('abc12345')),
  );
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
  if (find.byType(AlertDialog).evaluate().isNotEmpty) {
    await t.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );
  }
  await t.pumpAndSettle();
  expect(c.read(tableProvider), target);
  expect(c.read(routerProvider).state.name, 'menu');
  expect(
    public.requests.where((r) => r.path == 'tables/resolve'),
    hasLength(1),
  );
}

void main() {
  for (final action in ['same QR', 'renumbered table', 'whitespace note']) {
    testWidgets(
      'lost response + $action preserves the exact coupon and retry key',
      (t) async {
        var posts = 0;
        final fake = FakeAdapter((r) {
          if (r.method != 'POST') {
            return (200, posts == 0 ? couponList : {'data': []});
          }
          return ++posts == 1 ? (503, {}) : (201, {'data': demoOrder});
        });
        final c = await mount(t, fake);
        await tap(t, find.text('No coupon').first);
        await tap(t, find.textContaining('Coupon #7').last);
        await tap(t, key('place-order'));
        expect(key('retry-checkout'), findsOneWidget);
        final router = c.read(routerProvider);
        router.go('/cart');
        await t.pumpAndSettle();
        if (action == 'whitespace note') {
          await t.enterText(key('note-31'), '  Soğansız  ');
          await t.pumpAndSettle();
        } else {
          await _scan(
            t,
            c,
            action == 'same QR'
                ? testTable
                : (restaurantId: 1, id: 44, number: 9),
          );
        }
        router.go('/checkout');
        await t.pumpAndSettle();
        expect(posts, 1);
        expect(key('place-order'), findsNothing);
        expect(key('retry-checkout'), findsOneWidget);
        await tap(t, key('retry-checkout'));
        final writes = fake.requests.where((r) => r.method == 'POST');
        expect(writes, hasLength(2));
        expect(writes.last.data, writes.first.data);
        expect(writes.last.data['coupon_id'], 7);
        expect(writes.first.headers['Idempotency-Key'], isNotNull);
        expect(
          writes.last.headers['Idempotency-Key'],
          writes.first.headers['Idempotency-Key'],
        );
        expect(c.read(cartProvider).lines, isEmpty);
      },
    );
  }

  for (final status in [201, 422]) {
    testWidgets(
      'late $status after restaurant switch never takes over the new cart',
      (t) async {
        final response = Completer<(int, Object?)>();
        final fake = FakeAdapter(
          (r) => r.method == 'POST' ? response.future : (200, {'data': []}),
        );
        final c = await mount(t, fake);
        await tap(t, key('place-order'));
        const next = (restaurantId: 2, id: 58, number: 4);
        await _scan(t, c, next);
        c.read(cartProvider.notifier).add(demoMenu(2).first.items.first, next);
        await t.pumpAndSettle();
        final before = c.read(cartProvider);
        response.complete((
          status,
          status == 201
              ? {'data': noCouponOrder}
              : {
                  'errors': {
                    'items': ['sold out'],
                  },
                },
        ));
        await t.pumpAndSettle();
        final router = c.read(routerProvider);
        expect(router.state.uri.path, '/restaurants/2/menu');
        expect(c.read(cartProvider), same(before));
        expect(c.read(cartProvider).count, 1);
        expect(fake.requests.where((r) => r.method == 'POST'), hasLength(1));
        router.pop();
        await t.pumpAndSettle();
        expect(find.textContaining('Your cart is saved.'), findsNothing);
        expect(key('place-order'), findsOneWidget);
        expect(key('retry-checkout'), findsNothing);
      },
    );
  }

  testWidgets(
    'late success clears only the unchanged cart without closing the menu',
    (t) async {
      final response = Completer<(int, Object?)>();
      final fake = FakeAdapter(
        (r) => r.method == 'POST' ? response.future : (200, {'data': []}),
      );
      final c = await mount(t, fake);
      await tap(t, key('place-order'));
      await _scan(t, c, (restaurantId: 1, id: 44, number: 9));
      expect(c.read(cartProvider).table?.number, 9);
      response.complete((201, {'data': noCouponOrder}));
      await t.pumpAndSettle();
      expect(c.read(cartProvider).lines, isEmpty);
      expect(c.read(routerProvider).state.name, 'menu');
      expect(fake.requests.where((r) => r.method == 'POST'), hasLength(1));
    },
  );

  testWidgets(
    'account switch and identical rebuilt cart never inherit pending checkout',
    (t) async {
      final response = Completer<(int, Object?)>();
      final fake = FakeAdapter(
        (r) => r.method == 'POST' ? response.future : (200, {'data': []}),
      );
      final c = await mount(t, fake);
      await tap(t, key('place-order'));
      await c.read(sessionProvider.notifier).accept((
        token: 'new-owner-fixture',
        user: AuthUser.fromJson({...userJson, 'id': 42}),
      ));
      await t.pumpAndSettle();
      expect(c.read(cartProvider).lines, isEmpty);
      c.read(tableProvider.notifier).select(testTable);
      final dish = demoMenu(1).first.items.first;
      c.read(cartProvider.notifier)
        ..add(dish, testTable)
        ..add(dish, testTable)
        ..note(31, 'Soğansız');
      await t.pumpAndSettle();
      response.complete((201, {'data': noCouponOrder}));
      await t.pumpAndSettle();
      expect(c.read(routerProvider).state.name, 'checkout');
      expect(c.read(cartProvider).count, 2);
      expect(key('retry-checkout'), findsNothing);
      expect(key('place-order'), findsOneWidget);
      expect(fake.requests.where((r) => r.method == 'POST'), hasLength(1));
    },
  );

  testWidgets(
    'uncertain no-coupon attempt survives multiple rescans until a real edit',
    (t) async {
      final fake = FakeAdapter(
        (r) => r.method == 'POST' ? (503, {}) : (200, {'data': []}),
      );
      final c = await mount(t, fake);
      await tap(t, key('place-order'));
      for (var i = 0; i < 20; i++) {
        c.read(tableProvider.notifier).select(testTable);
        c
            .read(cartProvider.notifier)
            .note(31, i.isEven ? 'Soğansız ' : 'Soğansız');
        await t.pump();
      }
      await t.pumpAndSettle();
      await tap(t, key('retry-checkout'));
      final writes = fake.requests.where((r) => r.method == 'POST');
      expect(writes, hasLength(2));
      expect(writes.last.data, writes.first.data);
      expect(
        writes.last.headers['Idempotency-Key'],
        writes.first.headers['Idempotency-Key'],
      );
      final cart = c.read(cartProvider.notifier);
      cart.decrement(31);
      cart.add(demoMenu(1).first.items.first, testTable);
      await t.pumpAndSettle();
      expect(key('retry-checkout'), findsNothing);
      expect(key('place-order'), findsOneWidget);
    },
  );

  testWidgets('real note edits still create a fresh checkout', (t) async {
    final fake = FakeAdapter(
      (r) => r.method == 'POST' ? (503, {}) : (200, {'data': []}),
    );
    final c = await mount(t, fake);
    await tap(t, key('place-order'));
    c.read(cartProvider.notifier).note(31, 'Extra sauce');
    await t.pumpAndSettle();
    expect(key('retry-checkout'), findsNothing);
    await tap(t, key('place-order'));
    final writes = fake.requests.where((r) => r.method == 'POST');
    expect(writes, hasLength(2));
    expect(writes.last.data, isNot(writes.first.data));
    expect(
      writes.last.headers['Idempotency-Key'],
      isNot(writes.first.headers['Idempotency-Key']),
    );
  });
}
