import 'dart:async';

import 'package:customer/app.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/features/menu/data/menu_repository.dart';
import 'package:customer/features/menu/presentation/cart_controller.dart';
import 'package:customer/features/qr/presentation/scan_screen.dart';
import 'package:customer/features/qr/presentation/table_links.dart';
import 'package:customer/features/restaurants/data/restaurant_detail_repository.dart';
import 'package:customer/features/restaurants/data/restaurant_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'support/fakes.dart';
import 'support/menu_fakes.dart';
import 'support/restaurant_detail_fakes.dart';
import 'support/restaurant_fakes.dart';

const _url = 'https://resto.az/t/abc12345';
const _success = (
  200,
  {
    'data': {
      'restaurant': {'id': 1},
      'table': {'id': 44, 'number': 5},
    },
  },
);

class _Camera {
  late ValueChanged<String?> detect;
  bool? failure;
  Widget build(ValueChanged<String?> onDetect, Widget Function(bool) error) {
    detect = onDetect;
    return failure == null ? const SizedBox.shrink() : error(failure!);
  }
}

Future<ProviderContainer> _mount(
  WidgetTester t,
  _Camera camera,
  FakeAdapter adapter, {
  Stream<String>? links,
}) async {
  t.view.physicalSize = const Size(320, 660);
  t.view.devicePixelRatio = 1;
  addTearDown(() {
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
  });
  final c = ProviderContainer(
    overrides: [
      testApi,
      storageProvider.overrideWithValue(MemoryStorage()),
      initialLocaleProvider.overrideWithValue('en'),
      restaurantRepositoryProvider.overrideWithValue(FakeRestaurants()),
      restaurantDetailRepositoryProvider.overrideWithValue(
        FakeRestaurantDetail(),
      ),
      menuProvider(1).overrideWith((_) async => demoMenu(1)),
      qrHostProvider.overrideWithValue('resto.az'),
      if (links != null) tableLinkSourceProvider.overrideWithValue(links),
      scanCameraProvider.overrideWithValue(camera.build),
    ],
  );
  addTearDown(c.dispose);
  c.read(publicDioProvider).httpClientAdapter = adapter;
  await t.pumpWidget(
    UncontrolledProviderScope(container: c, child: const RestoApp()),
  );
  await t.pumpAndSettle();
  if (links != null) return c;
  await t.tap(find.byKey(const ValueKey('scan-table')));
  await t.pumpAndSettle();
  return c;
}

void main() {
  testWidgets(
    'link stream accepts only canonical hosts and handles cold and warm links once',
    (t) async {
      final stream = StreamController<String>()..add(_url);
      addTearDown(stream.close);
      final api = FakeAdapter((_) => _success);
      final c = await _mount(t, _Camera(), api, links: stream.stream);
      final router = c.read(routerProvider);
      expect(api.requests, hasLength(1));
      expect(api.requests.single.path, 'tables/resolve');
      expect(api.requests.single.headers.containsKey('Authorization'), isFalse);
      expect(router.state.uri.toString(), '/restaurants/1/menu');
      expect(find.text('Table 5'), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      for (final invalid in [
        'https://elsewhere.example/t/abc12345',
        '$_url#x',
        '$_url?x',
        'https://resto.az/t/%61bc12345',
        'https://resto.az/t/foo/../abc12345',
      ]) {
        stream.add(invalid);
      }
      stream.addError(StateError('unavailable'));
      await t.pumpAndSettle();
      expect(api.requests, hasLength(1));
      expect(router.state.uri.path, '/');
      stream
        ..add(_url)
        ..add(_url);
      await t.pumpAndSettle();
      expect(api.requests, hasLength(2));
      expect(router.state.uri.toString(), '/restaurants/1/menu');
    },
  );

  testWidgets(
    'incoming link does not bypass cart confirmation or leak in a failure',
    (t) async {
      final stream = StreamController<String>();
      addTearDown(stream.close);
      var ok = true;
      final api = FakeAdapter((_) => ok ? _success : (404, {'message': _url}));
      final c = await _mount(t, _Camera(), api, links: stream.stream);
      const old = (restaurantId: 1, id: 55, number: 6);
      c.read(tableProvider.notifier).select(old);
      c.read(cartProvider.notifier).add(demoMenu(1).first.items.first, old);
      stream.add(_url);
      for (var i = 0; i < 7; i++) {
        await t.pump(const Duration(milliseconds: 150));
      }
      expect(find.byType(AlertDialog), findsOneWidget);
      await t.tap(find.text('Keep cart'));
      await t.pumpAndSettle();
      expect(c.read(tableProvider), old);
      expect(c.read(cartProvider).count, 1);
      ok = false;
      stream.add(_url);
      await t.pumpAndSettle();
      expect(c.read(routerProvider).state.uri.toString(), '/scan');
      expect(find.byKey(const ValueKey('scan-error')), findsOneWidget);
      expect(find.textContaining('abc12345'), findsNothing);
      expect(c.read(tableProvider), old);
    },
  );

  testWidgets(
    'invalid QR and late frames ignored, retry binds browsing cart exactly once',
    (t) async {
      final camera = _Camera();
      final adapter = FakeAdapter((_) => (_success));
      final c = await _mount(t, camera, adapter);
      c.read(cartProvider.notifier).add(demoMenu(1).first.items.first, null);
      final old = camera.detect;
      old('https://another.example/t/abc12345');
      await t.pumpAndSettle();
      expect(find.textContaining('Table not found'), findsOneWidget);
      expect(adapter.requests, isEmpty);
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      old(_url);
      await t.pump();
      expect(adapter.requests, isEmpty);
      camera.detect(_url);
      camera.detect(_url);
      await t.pumpAndSettle();
      expect(adapter.requests.length, 1);
      expect(find.text('Table 5'), findsOneWidget);
      expect(c.read(cartProvider).table?.id, 44);
      expect(c.read(cartProvider).count, 1);
      expect(c.read(routerProvider).state.uri.path, '/restaurants/1/menu');
      c.read(routerProvider).pop();
      await t.pumpAndSettle();
      expect(c.read(routerProvider).state.uri.path, '/');
    },
  );
  for (final status in [404, 422, 429, 500]) {
    testWidgets('safe response $status, no context or raw detail', (t) async {
      final camera = _Camera();
      final adapter = FakeAdapter(
        (_) => (status, {'message': 'sensitive detail', 'code': 'failure'}),
      );
      final c = await _mount(t, camera, adapter);
      camera.detect(_url);
      await t.pumpAndSettle();
      expect(c.read(tableProvider), isNull);
      expect(find.textContaining('sensitive'), findsNothing);
      expect(find.byKey(const ValueKey('scan-error')), findsOneWidget);
      if (status == 404 || status == 422) {
        expect(find.textContaining('Table not found'), findsOneWidget);
      }
    });
  }
  testWidgets(
    'permission denial and debug-only manual path without leaking token in route',
    (t) async {
      final camera = _Camera()..failure = true;
      final adapter = FakeAdapter((_) => _success);
      final c = await _mount(t, camera, adapter);
      expect(find.textContaining('Camera permission is off'), findsOneWidget);
      await t.tap(find.text('Enter test token'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'abc12345');
      await t.tap(find.text('Check table'));
      await t.pumpAndSettle();
      expect(
        c.read(routerProvider).state.uri.toString(),
        '/restaurants/1/menu',
      );
      expect(find.text('Table 5'), findsOneWidget);
    },
  );
  for (final accept in [true, false]) {
    testWidgets('different table prompts before discarding cart: $accept', (
      t,
    ) async {
      final camera = _Camera();
      final c = await _mount(t, camera, FakeAdapter((_) => _success));
      const old = (restaurantId: 1, id: 55, number: 6);
      c.read(tableProvider.notifier).select(old);
      c.read(cartProvider.notifier).add(demoMenu(1).first.items.first, old);
      camera.detect(_url);
      // The resolver progress indicator still animates behind the dialog.
      await t.pump();
      await t.pump(const Duration(milliseconds: 350));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(c.read(cartProvider).count, 1);
      await t.tap(find.text(accept ? 'Clear and continue' : 'Keep cart'));
      await t.pumpAndSettle();
      expect(c.read(tableProvider)?.number, accept ? 5 : 6);
      expect(c.read(cartProvider).count, accept ? 0 : 1);
    });
  }
  for (final accept in [true, false]) {
    testWidgets('another restaurant prompts before discarding cart: $accept', (
      t,
    ) async {
      final camera = _Camera();
      final c = await _mount(t, camera, FakeAdapter((_) => _success));
      const old = (restaurantId: 2, id: 55, number: 6);
      c.read(tableProvider.notifier).select(old);
      c.read(cartProvider.notifier).add(demoMenu(2).first.items.first, old);
      camera.detect(_url);
      // The resolver progress indicator still animates behind the dialog.
      await t.pump();
      await t.pump(const Duration(milliseconds: 350));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(c.read(cartProvider).count, 1);
      await t.tap(find.text(accept ? 'Clear and continue' : 'Keep cart'));
      await t.pumpAndSettle();
      expect(c.read(tableProvider)?.restaurantId, accept ? 1 : 2);
      expect(c.read(cartProvider).count, accept ? 0 : 1);
    });
  }
  testWidgets(
    'popping while resolving never changes cart or navigates afterwards',
    (t) async {
      final reply = Completer<(int, Object?)>();
      final camera = _Camera();
      final c = await _mount(t, camera, FakeAdapter((_) => reply.future));
      camera.detect(_url);
      await t.pump();
      final router = c.read(routerProvider);
      router.pop();
      await t.pumpAndSettle();
      reply.complete(_success);
      await t.pumpAndSettle();
      expect(c.read(tableProvider), isNull);
      expect(router.state.uri.path, '/');
      expect(t.takeException(), isNull);
    },
  );
}
