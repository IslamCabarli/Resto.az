import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/api/app_error.dart';
import 'package:customer/core/l10n/locale_controller.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/menu/data/menu_repository.dart';
import 'package:customer/features/menu/domain/cart.dart';
import 'package:customer/features/menu/domain/menu.dart';
import 'package:customer/features/menu/presentation/cart_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';
import 'support/menu_fakes.dart';

void main() {
  test('public localized menu never requests stored credentials, reloads on locale change', () async {
    final storage = MemoryStorage();
    final c = ProviderContainer(
      overrides: [storageProvider.overrideWithValue(storage)],
    );
    addTearDown(c.dispose);
    final adapter = FakeAdapter((_) => (200, {'data': []}));
    c.read(publicDioProvider).httpClientAdapter = adapter;
    final provider = menuProvider(7);
    final sub = c.listen(provider, (_, _) {});
    addTearDown(sub.close);
    expect(await c.read(provider.future), isEmpty);
    await c.read(localeProvider.notifier).select('ru');
    expect(await c.read(provider.future), isEmpty);
    expect(adapter.requests.map((r) => r.headers['Accept-Language']), [
      'az',
      'ru',
    ]);
    for (final r in adapter.requests) {
      expect(r.path, 'restaurants/7/menu');
      expect(r.method, 'GET');
      expect(r.extra['authenticated'], false);
      expect(
        r.headers.keys.map((s) => s.toLowerCase()),
        isNot(contains('authorization')),
      );
    }
    expect(storage.reads, isNot(contains(StorageKeys.token)));
    await expectLater(c.read(menuProvider(0).future), throwsA(isA<AppError>()));
    expect(adapter.requests.length, 2);
  });
  final item = MenuDish.fromJson(1, discountedJson);
  final tea = MenuDish.fromJson(1, fullJson);
  const one = (restaurantId: 1, id: 4, number: 5);
  const two = (restaurantId: 1, id: 6, number: 7);
  const other = (restaurantId: 2, id: 9, number: 5);
  test('round per unit, then multiply, keep notes and immutable snapshots', () {
    const empty = Cart.empty();
    final a = empty.add(item, null).withNote(31, 'Soğansız');
    final b = a.add(item, null).add(tea, null);
    expect(a.count, 1);
    expect(b.count, 3);
    expect(b.subtotalMinor, 2285);
    expect(b.discountMinor, 200);
    expect(b.totalMinor, 2085);
    expect(b.lines[31]!.note, 'Soğansız');
    expect(b.lines[32]!.note, '');
    expect(() => b.lines.clear(), throwsUnsupportedError);
    final c = b.decrement(31).decrement(31);
    expect(c.totalMinor, 275);
    expect(c.lines.containsKey(31), false);
    expect(c.decrement(32).restaurantId, isNull);
  });
  test(
    're-adding with updated menu price reprices the entire preview line',
    () {
      final revised = MenuDish.fromJson(1, {...fullJson, 'id': 31});
      final a = const Cart.empty()
          .add(item, one)
          .withNote(31, 'x')
          .add(revised, one);
      expect(a.totalMinor, 550);
      expect(a.lines[31]!.note, 'x');
    },
  );
  test(
    'reject cross-scope dishes and table changes; reset binding at zero',
    () {
      final c = const Cart.empty().add(item, one);
      expect(c.add(tea, two), same(c));
      expect(c.add(tea, null), same(c));
      expect(c.add(MenuDish.fromJson(2, fullJson), other), same(c));
      expect(c.bind(two), same(c));
      expect(c.add(demoMenu(1).first.items.last, one), same(c));
      expect(c.decrement(31).table, isNull);
      expect(const Cart.empty().add(tea, other).count, 0);
    },
  );
  test(
    'a resolved table can bind a browsing cart but cannot silently replace it',
    () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(cartProvider.notifier).add(item, null);
      final scan = c.read(tableProvider.notifier);
      expect(scan.select(other), false);
      expect(scan.select(one), true);
      expect(scan.select(two), false);
      expect(c.read(tableProvider), one);
      expect(c.read(cartProvider).table, one);
      expect(c.read(cartProvider).count, 1);
      c.read(cartProvider.notifier).clear();
      expect(scan.select(other), true);
    },
  );
  test('zero price after discount remains zero', () {
    final zero = MenuDish.fromJson(1, {
      ...discountedJson,
      'price_minor': 1,
      'discount_percent': 90,
      'discounted_price_minor': 0,
    });
    expect(zero.unitMinor, 0);
  });
  for (final entry in <Map<String, dynamic>>[
    {'price_minor': 1005.0},
    {'price_minor': -1},
    {'price_minor': 2147483648},
    {'id': 0},
    {'name': ' '},
    {'discount_percent': null},
    {'discounted_price_minor': null},
    {'discounted_price_minor': 904},
    {'discount_percent': 91},
    {'discount_percent': 0},
    {'is_available': 'true'},
  ]) {
    test('reject malformed line $entry', () {
      expect(
        () => MenuDish.fromJson(1, {...discountedJson, ...entry}),
        throwsA(isA<AppError>()),
      );
    });
  }
  test(
    'bad envelope and duplicate menu IDs are not an empty or partial success',
    () {
      final cat = {
        'id': 1,
        'name': 'Test',
        'items': [discountedJson],
      };
      for (final data in [
        null,
        {},
        [cat, cat],
        [
          cat,
          {...cat, 'id': 2},
        ],
        [
          {...cat, 'items': null},
        ],
      ]) {
        expect(
          () => MenuCategory.parse(1, {'data': data}),
          throwsA(isA<AppError>()),
        );
      }
    },
  );
}
