// Disposable LOCAL Android emulator only. Use the back camera image of the
// demo Nar Bağı table 5 QR; deny the first prompt, retry, then grant permission.
import 'package:customer/app.dart';
import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/core/storage/app_storage.dart';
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
  testWidgets('LOCAL Android image through camera and real table resolver', (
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
    final restaurant = c
        .read(restaurantListProvider)
        .requireValue
        .page
        .items
        .singleWhere((v) => v.name == 'Demo Nar Bağı');
    final scan = find.byKey(const ValueKey('scan-table'));
    await tester.ensureVisible(scan);
    await tester.tap(scan);
    Finder key(String name) => find.byKey(ValueKey(name));
    Future<void> wait(Finder f) async {
      for (var i = 0; i < 600; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (f.evaluate().isNotEmpty) return;
      }
      fail('Timed out waiting for the scanner UI');
    }

    const denied = bool.fromEnvironment('TEST_DENY_CAMERA', defaultValue: true);
    if (denied) {
      await wait(key('scan-error'));
      expect(
        tester.widget<Text>(key('scan-error')).data,
        startsWith('Kameraya icazə'),
      );
      expect(c.read(tableProvider), isNull);
      debugPrint('RESTO_T10_DENIED_PASS');
      await tester.tap(find.text('Yenidən cəhd et'));
    }
    await wait(key('menu-items'));
    await tester.pumpAndSettle();
    expect(
      c.read(routerProvider).state.uri.path,
      '/restaurants/${restaurant.id}/menu',
    );
    final table = c.read(tableProvider)!;
    expect(table.restaurantId, restaurant.id);
    expect(table.number, 5);
    expect(find.text('Masa 5'), findsOneWidget);
    final menu = c.read(menuProvider(restaurant.id)).requireValue;
    expect(menu.length, 4);
    final plus = key('plus-${menu.first.items.first.id}');
    await tester.ensureVisible(plus);
    await tester.tap(plus);
    await tester.pumpAndSettle();
    expect(c.read(cartProvider).table, table);
    expect(tester.takeException(), isNull);
    debugPrint('RESTO_T10_CAMERA_PASS');
  });
}
