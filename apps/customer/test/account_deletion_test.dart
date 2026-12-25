import 'dart:async';

import 'package:customer/features/menu/presentation/cart_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'auth_test.dart' show user, userJson;
import 'checkout_widget_test.dart' show key, mount, tap;
import 'reviews_profile_test.dart' show loyalty;
import 'support/fakes.dart';

Future<void> openConfirmation(WidgetTester t) async {
  await t.scrollUntilVisible(
    key('delete-account'),
    240,
    scrollable: find.byType(Scrollable).first,
  );
  await tap(t, key('delete-account'));
  expect(find.byType(AlertDialog), findsOneWidget);
}

FakeAdapter reply(int status) => FakeAdapter(
  (r) => r.path == 'me/loyalty' ? (200, {'data': loyalty}) : (status, null),
);

void main() {
  for (final lang in ['az', 'en', 'ru']) {
    testWidgets('cancel then confirm deletion in $lang at 320px/200%', (
      t,
    ) async {
      final api = reply(204);
      final c = await mount(
        t,
        api,
        route: '/profile',
        narrow: true,
        locale: lang,
      );
      await openConfirmation(t);
      await tap(t, key('keep-account'));
      expect(api.requests.where((r) => r.method == 'DELETE'), isEmpty);
      expect(c.read(sessionProvider).requireValue?.id, user.id);
      await openConfirmation(t);
      await tap(t, key('confirm-delete-account'));
      final deletion = api.requests.singleWhere((r) => r.method == 'DELETE');
      expect(deletion.uri.path, '/api/v1/me');
      expect(deletion.headers.containsKey('Authorization'), isTrue);
      expect(deletion.data, isNull);
      expect(deletion.followRedirects, isFalse);
      expect(c.read(sessionProvider).requireValue, isNull);
      expect(await c.read(storageProvider).read(StorageKeys.token), isNull);
      expect(c.read(cartProvider).lines, isEmpty);
      expect(c.read(tableProvider), isNull);
      expect(t.takeException(), isNull);
    });
  }
  for (final status in [200, 401, 403, 409, 503]) {
    testWidgets('status $status is not proof of erasure', (t) async {
      final api = reply(status);
      final c = await mount(t, api, route: '/profile');
      await openConfirmation(t);
      await tap(t, key('confirm-delete-account'));
      expect(find.text('Account deleted.'), findsNothing);
      expect(c.read(sessionProvider).requireValue == null, status == 401);
      expect(
        await c.read(storageProvider).read(StorageKeys.token) == null,
        status == 401,
      );
      if (status == 409) {
        expect(
          find.textContaining('Wait for pending payments'),
          findsOneWidget,
        );
      }
    });
  }
  testWidgets('no deletion choice for anonymous visitors', (t) async {
    final api = reply(204);
    await mount(t, api, route: '/profile', guest: true);
    expect(key('delete-account'), findsNothing);
    expect(api.requests, isEmpty);
  });
  testWidgets(
    'stale confirmation and repeated action cannot delete another login',
    (t) async {
      final gate = Completer<(int, Object?)>();
      final api = FakeAdapter(
        (r) => r.method == 'DELETE' ? gate.future : (200, {'data': loyalty}),
      );
      final c = await mount(t, api, route: '/profile');
      final controller = c.read(sessionProvider.notifier);
      final deleting = controller.deleteAccount(user.id);
      final newer = controller.accept((
        user: AuthUser.fromJson({...userJson, 'id': 88}),
        token: 'newer',
      ));
      final stale = expectLater(
        controller.deleteAccount(user.id),
        throwsA(isA<AppError>()),
      );
      await t.pump();
      gate.complete((204, null));
      await t.pumpAndSettle();
      await Future.wait([deleting, newer, stale]);
      expect(api.requests.where((r) => r.method == 'DELETE'), hasLength(1));
      expect(c.read(sessionProvider).requireValue?.id, 88);
      expect(await c.read(storageProvider).read(StorageKeys.token), 'newer');
    },
  );
  testWidgets('revoked profile stays hidden if local storage cleanup fails', (
    t,
  ) async {
    final c = await mount(t, reply(204), route: '/profile');
    (c.read(storageProvider) as MemoryStorage).failDeletes = true;
    await openConfirmation(t);
    await tap(t, key('confirm-delete-account'));
    expect(c.read(sessionProvider).requireValue, isNull);
    expect(find.text(user.phone), findsNothing);
  });
}
