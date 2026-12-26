// Two Android emulators and a fresh, isolated LOCAL fixture only.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:resto_core/resto_core.dart';
import 'package:restaurant/app.dart';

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
  testWidgets('P17 staff toggles availability and edits a price', (t) async {
    final c = ProviderContainer(
      overrides: [storageProvider.overrideWithValue(_Memory())],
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
      UncontrolledProviderScope(container: c, child: const KitchenApp()),
    );
    await tap('toggle-menu');
    await wait(key('menu-toggle-1'), 'menu');
    await phase('ordered');
    await tap('menu-toggle-1');
    await wait(find.text('Dəyişiklik yadda saxlanıldı.'), 'hidden save');
    expect(
      find.descendant(
        of: key('menu-toggle-1'),
        matching: find.text('Qurtarıb'),
      ),
      findsOneWidget,
    );
    await phase('hidden', send: true);
    await phase('rejected');
    await tap('menu-edit-1');
    await t.enterText(key('menu-price'), '17,03');
    t.binding.focusedEditable = null;
    await t.pumpAndSettle();
    await t.enterText(key('menu-sale'), '');
    t.binding.focusedEditable = null;
    await tap('menu-save');
    await wait(find.text('Dəyişiklik yadda saxlanıldı.'), 'price save');
    await tap('menu-toggle-1');
    await wait(find.text('Dəyişiklik yadda saxlanıldı.'), 'stock save');
    expect(
      find.descendant(of: key('menu-toggle-1'), matching: find.text('Var')),
      findsOneWidget,
    );
    await phase('updated', send: true);
    await phase('verified');
    debugPrint('RESTO_P17_RESTAURANT_PASS');
  });
}
