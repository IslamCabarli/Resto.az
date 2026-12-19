// Requires an isolated, freshly seeded LOCAL server and the customer device test.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:restaurant/app.dart';
import 'package:restaurant/features/kitchen/data/kitchen_feed.dart';
import 'package:resto_core/resto_core.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

// Observe the real transport; no fake frames, fixture responses or network overrides.
class _ObservedFeed extends KitchenFeed {
  _ObservedFeed(super.dio);
  bool sawPaid = false;

  @override
  Future<void> listen(
    int venue,
    CancelToken stop,
    void Function() ready,
    void Function(CustomerOrder) receive,
  ) => super.listen(venue, stop, ready, (order) {
    if (order.id == 1 && order.status == OrderStatus.paid) sawPaid = true;
    receive(order);
  });
}

class _Memory implements AppStorage {
  final values = <String, String>{};
  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('staff sees live paid order and accepts it for the customer', (
    t,
  ) async {
    final c = ProviderContainer(
      overrides: [
        storageProvider.overrideWithValue(_Memory()),
        feedProvider.overrideWith(
          (ref) => _ObservedFeed(ref.watch(dioProvider)),
        ),
      ],
    );
    addTearDown(c.dispose);
    if (!kDebugMode ||
        !const bool.fromEnvironment('T19_ISOLATED') ||
        c.read(configProvider).apiBaseUrl != 'http://10.0.2.2:18160/api/v1/' ||
        const String.fromEnvironment('REVERB_URL') != 'ws://10.0.2.2:18191') {
      fail('Use isolated kitchen fixtures only');
    }
    Finder key(String value) => find.byKey(ValueKey(value));
    Future<void> until(bool Function() ok, String label) async {
      for (var i = 0; i < 1700; i++) {
        await t.pump(const Duration(milliseconds: 75));
        if (ok()) return;
      }
      fail('Timed out at $label');
    }

    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    // This local timing endpoint receives milestones only, never order data.
    Future<void> signal(String name) async {
      final request = await client.postUrl(
        Uri.parse('http://10.0.2.2:18192/$name'),
      );
      final response = await request.close();
      await response.drain<void>();
      expect(response.statusCode, 204);
    }

    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const KitchenApp()),
    );
    await until(() => key('phone').evaluate().isNotEmpty, 'staff login');
    await t.enterText(key('phone'), '500000009');
    t.binding.focusedEditable = null;
    await t.tap(key('submit'));
    await until(() => key('code').evaluate().isNotEmpty, 'challenge');
    await t.enterText(key('code'), '123456');
    t.binding.focusedEditable = null;
    await t.tap(key('submit'));
    await until(() => find.text('Canlı').evaluate().isNotEmpty, 'connected');
    expect(t.view.physicalSize.width > t.view.physicalSize.height, true);
    expect(await WakelockPlus.enabled, true);
    expect(find.text('Sifariş yoxdur'), findsNWidgets(3));
    await signal('ready');
    await until(
      () =>
          key('alert').evaluate().isNotEmpty &&
          key('order-1').evaluate().isNotEmpty,
      'new card',
    );
    await signal('displayed');
    expect(find.text('Soğansız'), findsOneWidget);
    expect(find.text('Masa 5'), findsOneWidget);
    expect(find.text('Canlı'), findsOneWidget);
    await until(
      () => (c.read(feedProvider) as _ObservedFeed).sawPaid,
      'paid WebSocket frame',
    );
    await signal('wait-customer');
    await t.tap(key('advance-1'));
    await until(
      () => find.text('Hazırlamağa başla').evaluate().isNotEmpty,
      'accepted',
    );
    expect(t.takeException(), isNull);
    debugPrint('RESTO_T19_KITCHEN_PASS');
  });
}
