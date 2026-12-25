import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resto_core/resto_core.dart';

const receipt = <String, dynamic>{
  'id': 7,
  'restaurant_id': 9,
  'status': 'paid',
  'table': {'id': 4, 'number': 3},
  'items': [
    {
      'menu_item_id': 1,
      'name': 'Dolma',
      'quantity': 2,
      'unit_price_minor': 1500,
      'note': 'Separate plate',
    },
  ],
  'subtotal_minor': 3300,
  'discount_minor': 300,
  'coupon_minor': 500,
  'total_minor': 2500,
  'created_at': '2026-12-19T00:00:00Z',
};

void main() {
  test(
    'public entry point preserves order status, notes and integer money',
    () {
      final order = CustomerOrder.fromJson(receipt);
      final MenuTable table = order.table;
      expect(table, (restaurantId: 9, id: 4, number: 3));
      expect(order.status, OrderStatus.paid);
      expect(order.items.single.note, 'Separate plate');
      expect(formatMoney(order.totalMinor), '25.00 ₼');
      expect(formatMoney(1), '0.01 ₼');
    },
  );

  test('malformed receipts are rejected by both consumers', () {
    for (final value in [2500.0, 2501, -1, '2500']) {
      expect(
        () => CustomerOrder.fromJson({...receipt, 'total_minor': value}),
        throwsA(isA<AppError>()),
      );
    }
  });

  test('restaurant and staff identities are independent models', () {
    final r = Restaurant.fromJson({
      'id': 9,
      'name': 'Demo',
      'avg_price_per_person_minor': 3000,
    });
    final user = AuthUser.fromJson({
      'id': 2,
      'restaurant_id': 9,
      'role': 'staff',
      'locale': 'az',
      'phone': '',
    });
    expect(user.restaurantId, r.id);
    expect(r.averageMinor, 3000);
    expect(user.role, 'staff');
    expect(AppTheme.light.colorScheme.primary, AppTheme.forest);
  });

  test(
    'independent containers isolate locale and public vs private clients',
    () {
      final api = configProvider.overrideWithValue(
        AppConfig('https://api.test/api/v1'),
      );
      final a = ProviderContainer(
        overrides: [api, initialLocaleProvider.overrideWithValue('ru')],
      );
      final b = ProviderContainer(overrides: [api]);
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      expect(a.read(localeProvider).languageCode, 'ru');
      expect(b.read(localeProvider).languageCode, 'az');
      expect(
        identical(a.read(dioProvider), a.read(publicDioProvider)),
        isFalse,
      );
      expect(identical(a.read(dioProvider), b.read(dioProvider)), isFalse);
    },
  );
}
