import 'dart:async';

import 'package:customer/core/l10n/generated/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'checkout_widget_test.dart' show mount, key, tap;
import 'payment_test.dart' show ack, opened;
import 'support/fakes.dart';
import 'support/order_fakes.dart';

const _route = '/orders/101';
const _get = 'GET orders/101';
const _post = 'POST orders/101/cancel';

(int, Object?) _receipt(String status) => (
  200,
  {
    'data': {...demoOrder, 'status': status},
  },
);

List<String> _calls(FakeAdapter fake) => [
  for (final r in fake.requests) '${r.method} ${r.path}',
];

AppLocalizations _labels(WidgetTester t) =>
    AppLocalizations.of(t.element(key('current-status')));

void _expectCancelled(WidgetTester t, AppLocalizations l) {
  expect(t.widget<Text>(key('current-status')).data, l.orderCancelled);
  expect(find.text(l.cancelNotRefund), findsOneWidget);
  expect(key('pay-order'), findsNothing);
  expect(key('cancel-order'), findsNothing);
  expect(key('confirm-cancel'), findsNothing);
}

void main() {
  testWidgets('inline confirmation is optional; double tap sends one POST', (
    t,
  ) async {
    final response = Completer<(int, Object?)>();
    final fake = FakeAdapter((r) {
      if (r.method == 'POST') return response.future;
      return _receipt('created');
    });
    await mount(t, fake, route: _route);
    final l = _labels(t);
    expect(find.text(l.cancelOrder), findsOneWidget);
    await tap(t, key('cancel-order'));
    expect(find.text(l.cancelOrderConfirm), findsOneWidget);
    expect(key('pay-order'), findsNothing);
    await tap(t, find.text(l.keepOrder));
    expect(key('pay-order'), findsOneWidget);
    expect(key('confirm-cancel'), findsNothing);
    await tap(t, key('cancel-order'));
    expect(_calls(fake), [_get]);

    await t.ensureVisible(key('confirm-cancel'));
    await t.pumpAndSettle();
    await t.tap(key('confirm-cancel'));
    await t.tap(key('confirm-cancel'));
    await t.pump();
    expect(key('pay-order'), findsNothing);
    await t.pump(const Duration(seconds: 11));
    expect(_calls(fake), [_get, _post]);
    expect(fake.requests.last.cancelToken, isNotNull);
    response.complete(_receipt('cancelled'));
    await t.pumpAndSettle();
    _expectCancelled(t, l);
    await t.pump(const Duration(seconds: 15));
    expect(_calls(fake), [_get, _post]);
  });

  testWidgets('payment conflict warns and reconciles to paid via GET', (
    t,
  ) async {
    final detail = Completer<(int, Object?)>();
    var initial = true;
    final fake = FakeAdapter((r) {
      if (r.method == 'POST') return (409, {'message': 'private conflict'});
      if (!initial) return detail.future;
      initial = false;
      return _receipt('created');
    });
    await mount(t, fake, route: _route);
    final l = _labels(t);
    await tap(t, key('cancel-order'));
    await tap(t, key('confirm-cancel'));
    expect(_calls(fake), [_get, _post, _get]);
    expect(find.text(l.cancelOrderBlocked), findsOneWidget);
    expect(find.textContaining('private conflict'), findsNothing);
    expect(key('cancel-order'), findsNothing);
    expect(t.widget<FilledButton>(key('pay-order')).onPressed, isNull);
    await t.pump(const Duration(seconds: 6));
    expect(_calls(fake), [_get, _post, _get]);
    detail.complete(_receipt('paid'));
    await t.pumpAndSettle();
    expect(t.widget<Text>(key('current-status')).data, l.orderPaid);
    expect(key('pay-order'), findsNothing);
    expect(key('cancel-order'), findsNothing);
    expect(find.text(l.cancelNotRefund), findsNothing);
  });

  testWidgets('ambiguous POST and failed refresh retry only the GET', (
    t,
  ) async {
    var reads = 0;
    final fake = FakeAdapter((r) {
      if (r.method == 'POST') return (503, {'message': 'private failure'});
      return switch (++reads) {
        1 => _receipt('created'),
        2 => (502, {}),
        _ => _receipt('cancelled'),
      };
    });
    await mount(t, fake, route: _route);
    final l = _labels(t);
    await tap(t, key('cancel-order'));
    await tap(t, key('confirm-cancel'));
    expect(_calls(fake), [_get, _post, _get]);
    expect(find.text(l.cancelOrderUnknown), findsOneWidget);
    expect(find.textContaining('private failure'), findsNothing);
    expect(key('cancel-order'), findsNothing);
    expect(key('pay-order'), findsNothing);
    await tap(t, find.text(l.retry));
    _expectCancelled(t, l);
    expect(find.text(l.cancelOrderUnknown), findsNothing);
    await t.pump(const Duration(seconds: 10));
    expect(_calls(fake), [_get, _post, _get, _get]);
  });

  testWidgets('staff cancellation during confirmation stops pay and polling', (
    t,
  ) async {
    final detail = Completer<(int, Object?)>();
    var initial = true;
    final fake = FakeAdapter((_) {
      if (!initial) return detail.future;
      initial = false;
      return _receipt('created');
    });
    await mount(t, fake, route: _route);
    final l = _labels(t);
    await tap(t, key('cancel-order'));
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(key('confirm-cancel')).onPressed, isNull);
    detail.complete(_receipt('cancelled'));
    await t.pumpAndSettle();
    _expectCancelled(t, l);
    await t.pump(const Duration(seconds: 15));
    expect(_calls(fake), [_get, _get]);
  });

  testWidgets('accepted payment awaiting confirmation cannot be cancelled', (
    t,
  ) async {
    final fake = FakeAdapter((r) {
      if (r.path.endsWith('/pay')) return (200, {'data': opened});
      if (r.path.endsWith('/complete')) return (202, ack);
      return _receipt('created');
    });
    await mount(t, fake, route: _route);
    await tap(t, key('pay-order'));
    await tap(t, key('simulate'));
    expect(key('payment-pending'), findsOneWidget);
    expect(key('pay-order'), findsNothing);
    expect(key('cancel-order'), findsNothing);
    expect(key('confirm-cancel'), findsNothing);
    expect(_calls(fake), isNot(contains(_post)));
  });

  testWidgets('logout removes inline confirmation without posting', (t) async {
    final fake = FakeAdapter((_) => _receipt('created'));
    final c = await mount(t, fake, route: _route);
    final l = _labels(t);
    await tap(t, key('cancel-order'));
    expect(find.text(l.cancelOrderConfirm), findsOneWidget);
    await c.read(sessionProvider.notifier).logout();
    await t.pumpAndSettle();
    expect(find.text(l.signIn), findsOneWidget);
    expect(find.text(l.cancelOrderConfirm), findsNothing);
    expect(key('confirm-cancel'), findsNothing);
    expect(key('current-status'), findsNothing);
    expect(_calls(fake), [_get]);
  });

  testWidgets('pause cancels POST; resume reads and ignores a late response', (
    t,
  ) async {
    final response = Completer<(int, Object?)>();
    var reads = 0;
    final fake = FakeAdapter((r) {
      if (r.method == 'POST') return response.future;
      return _receipt(++reads == 1 ? 'created' : 'paid');
    });
    await mount(t, fake, route: _route);
    final l = _labels(t);
    await tap(t, key('cancel-order'));
    await t.tap(key('confirm-cancel'));
    for (var i = 0; i < 10 && fake.requests.length == 1; i++) {
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(_calls(fake), [_get, _post]);
    final token = fake.requests.last.cancelToken!;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump(const Duration(seconds: 12));
    expect(token.isCancelled, isTrue);
    expect(_calls(fake), [_get, _post]);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(t.widget<Text>(key('current-status')).data, l.orderPaid);
    response.complete(_receipt('cancelled'));
    await t.pumpAndSettle();
    expect(t.widget<Text>(key('current-status')).data, l.orderPaid);
    expect(find.text(l.cancelNotRefund), findsNothing);
    expect(_calls(fake), [_get, _post, _get]);
  });
}
