// Two Android emulators and a fresh, isolated LOCAL fixture only.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:customer/app.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/features/menu/data/menu_repository.dart';
import 'package:customer/features/menu/presentation/cart_controller.dart';
import 'package:customer/features/orders/data/order_repository.dart';

import '../test/support/fakes.dart' show MemoryStorage;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('P17 refreshed menu, unavailable checkout and frozen order', (
    t,
  ) async {
    final c = ProviderContainer(
      overrides: [storageProvider.overrideWithValue(MemoryStorage())],
    );
    addTearDown(c.dispose);

    final config = c.read(configProvider);
    if (!kDebugMode ||
        !const bool.fromEnvironment('P17_ISOLATED') ||
        config.apiBaseUrl != 'http://10.0.2.2:18172/api/v1/' ||
        config.discoveryBaseUrl != config.apiBaseUrl) {
      fail('Use the local disposable P17 fixture only');
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    addTearDown(() => client.close(force: true));
    // An isolated host barrier exchanges only fixed phase names, never credentials.
    Future<void> phase(String name, {bool send = false}) async {
      for (var i = 0; i < 300; i++) {
        final req = await client.openUrl(
          send ? 'POST' : 'GET',
          Uri.parse('http://10.0.2.2:18173/$name'),
        );
        final res = await req.close();
        await res.drain<void>();
        if (res.statusCode == 204) return;
        if (send || res.statusCode != 202) fail('P17 invalid phase');
        await t.pump(const Duration(milliseconds: 200));
      }
      fail('P17 timeout $name');
    }

    Finder key(String id) => find.byKey(ValueKey(id));
    Future<void> wait(Finder finder, String name) async {
      for (var i = 0; i < 180; i++) {
        await t.pump(const Duration(milliseconds: 100));
        if (finder.evaluate().isNotEmpty) {
          await t.pumpAndSettle();
          return;
        }
      }
      fail('P17 timeout $name');
    }

    Future<void> tap(String id) async {
      await wait(key(id), 'control');
      await t.ensureVisible(key(id));
      await t.pumpAndSettle();
      await t.tap(key(id));
      await t.pumpAndSettle();
    }

    const phone = String.fromEnvironment('P17_TEST_PHONE');
    if (phone.length != 13 || !phone.startsWith('+994')) {
      fail('P17 requires a synthetic phone');
    }
    await c.read(sessionProvider.future);
    final auth = c.read(authRepositoryProvider);
    await auth.requestOtp(phone);
    await c
        .read(sessionProvider.notifier)
        .accept(await auth.verifyOtp(phone, '123456'));

    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const RestoApp()),
    );
    await wait(find.text('5 restoran'), 'catalog');
    expect(
      c.read(tableProvider.notifier).select((
        restaurantId: 1,
        id: 1,
        number: 1,
      )),
      isTrue,
    );
    final router = c.read(routerProvider);
    router.pushNamed('menu', pathParameters: {'id': '1'});
    await tap('plus-1');
    final api = c.read(orderRepositoryProvider);
    final before = c.read(cartProvider);
    final unit = before.lines[1]!.item.unitMinor;
    final first = await api.create(before, null);
    expect(first.items.single.unitMinor, unit);
    await phase('ordered', send: true);
    await phase('hidden');
    t.state<RefreshIndicatorState>(find.byType(RefreshIndicator).last).show();
    await t.pump(const Duration(milliseconds: 500));
    await wait(
      find.descendant(of: key('dish-1'), matching: find.text('Hazırda yoxdur')),
      'sold out',
    );
    expect(key('plus-1'), findsNothing);
    router.pushNamed('checkout');
    await wait(key('place-order'), 'checkout');
    for (
      var i = 0;
      i < 100 && t.widget<FilledButton>(key('place-order')).onPressed == null;
      i++
    ) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await tap('place-order');
    await wait(
      find.textContaining('Səbətiniz saxlanıldı.'),
      'sold out checkout',
    );
    expect(c.read(cartProvider).count, 1);
    await phase('rejected', send: true);
    await phase('updated');
    router.pop();
    await t.pumpAndSettle();
    c.read(cartProvider.notifier).clear();
    c.invalidate(menuProvider(1));
    await tap('plus-1');
    final fresh = await api.create(c.read(cartProvider), null);
    expect(fresh.items.single.unitMinor, 1703);
    expect(fresh.id, isNot(first.id));
    final frozen = await api.detail(first.id, CancelToken());
    expect(frozen.items.single.unitMinor, unit);
    expect(unit, isNot(1703));
    await phase('verified', send: true);
    debugPrint('RESTO_P17_CUSTOMER_PASS');
  });
}
