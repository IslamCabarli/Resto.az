import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/api/app_error.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/menu/domain/cart.dart';
import 'package:customer/features/orders/data/order_repository.dart';
import 'package:customer/features/orders/domain/order.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';
import 'support/menu_fakes.dart';
import 'support/order_fakes.dart';

void main() {
  final item = demoMenu(1).first.items.first;
  final cart = const Cart.empty()
      .add(item, testTable)
      .add(item, testTable)
      .withNote(31, ' Soğansız ');
  OrderRepository make(FakeAdapter adapter) {
    final storage = MemoryStorage()..values[StorageKeys.token] = 'test-only';
    final c = ProviderContainer(
      overrides: [storageProvider.overrideWithValue(storage)],
    );
    addTearDown(c.dispose);
    c.read(dioProvider).httpClientAdapter = adapter;
    return c.read(orderRepositoryProvider);
  }

  test('authenticated coupon read and allowlisted create with authoritative totals', () async {
    final adapter = FakeAdapter(
      (r) => r.path == 'me/coupons'
          ? (200, couponList)
          : (201, {'data': demoOrder}),
    );
    final api = make(adapter);
    final coupons = await api.coupons(CancelToken());
    expect(coupons.where((c) => c.available(DateTime.utc(2026))).single.id, 7);
    final order = await api.create(cart, 7);
    expect(order.totalMinor, 1100);
    expect(order.items.single.unitMinor, 800);
    expect(cart.totalMinor, 1810);
    for (final r in adapter.requests) {
      expect(r.headers['Authorization'], 'Bearer test-only');
    }
    expect(adapter.requests.last.method, 'POST');
    expect(adapter.requests.last.path, 'orders');
    expect(adapter.requests.last.data, {
      'table_id': 44,
      'coupon_id': 7,
      'items': [
        {'menu_item_id': 31, 'quantity': 2, 'note': 'Soğansız'},
      ],
    });
  });
  test('no empty notes, null coupon, unbound or empty orders', () async {
    final fake = FakeAdapter((_) => (201, {'data': noCouponOrder}));
    final api = make(fake);
    await expectLater(
      api.create(const Cart.empty(), null),
      throwsA(isA<AppError>()),
    );
    await expectLater(
      api.create(const Cart.empty().add(item, null), null),
      throwsA(isA<AppError>()),
    );
    await api.create(cart.withNote(31, '  '), null);
    expect(fake.requests.single.data, {
      'table_id': 44,
      'items': [
        {'menu_item_id': 31, 'quantity': 2},
      ],
    });
  });
  test('invalid and mismatched order ids cannot be shown; mismatched venue cannot clear cart', () async {
    final fake = FakeAdapter(
      (_) => (
        200,
        {
          'data': {...demoOrder, 'restaurant_id': 3},
        },
      ),
    );
    final api = make(fake);
    await expectLater(api.detail(0, CancelToken()), throwsA(isA<AppError>()));
    expect(fake.requests, isEmpty);
    await expectLater(api.detail(102, CancelToken()), throwsA(isA<AppError>()));
    await expectLater(api.create(cart, null), throwsA(isA<AppError>()));
    expect(fake.requests.length, 2);
  });
  test(
    'a different dish cannot confirm this cart even with valid totals',
    () async {
      final fake = FakeAdapter(
        (_) => (
          201,
          {
            'data': {
              ...demoOrder,
              'items': [
                {
                  'menu_item_id': 91,
                  'quantity': 2,
                  'unit_price_minor': 800,
                  'name': 'Other',
                },
              ],
            },
          },
        ),
      );
      await expectLater(make(fake).create(cart, 7), throwsA(isA<AppError>()));
    },
  );
  test('expiry equality is inactive and date-time must include offset', () {
    final c = Coupon.fromJson({
      ...activeCoupon,
      'expires_at': '2026-12-19T12:00:00+04:00',
    });
    expect(c.available(DateTime.utc(2026, 12, 19, 7, 59)), isTrue);
    expect(c.available(DateTime.utc(2026, 12, 19, 8)), isFalse);
    expect(
      () => Coupon.fromJson({...activeCoupon, 'expires_at': '2026-12-19'}),
      throwsA(isA<AppError>()),
    );
  });
  for (final (i, delta) in <Map<String, dynamic>>[
    {'status': 'bad'},
    {'total_minor': 1100.0},
    {'subtotal_minor': -1},
    {'total_minor': 1101},
    {'coupon_minor': 2001},
    {'items': []},
    {'id': 0},
    {
      'table': {'id': 4, 'number': '5'},
    },
    {'discount_minor': 401, 'total_minor': 1099},
  ].indexed) {
    test('reject malformed receipt $i', () {
      expect(
        () => CustomerOrder.fromJson({...demoOrder, ...delta}),
        throwsA(isA<AppError>()),
      );
    });
  }
}
