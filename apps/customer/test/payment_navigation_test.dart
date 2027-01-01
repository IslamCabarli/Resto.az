import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'checkout_widget_test.dart' show key, mount, tap;
import 'payment_test.dart' show ack, opened;
import 'support/fakes.dart';
import 'support/order_fakes.dart';

void main() {
  for (final stage in ['pay', 'complete']) {
    for (final exit in ['status', 'system back', 'app bar']) {
      testWidgets('$exit does not abandon a pending $stage request', (t) async {
        final gate = Completer<(int, Object?)>();
        final api = FakeAdapter((r) {
          if (r.path.endsWith('/$stage')) return gate.future;
          if (r.path.endsWith('/pay')) return (200, {'data': opened});
          if (r.path.endsWith('/complete')) return (202, ack);
          return (200, {'data': demoOrder});
        });
        await mount(t, api, route: '/orders/101');
        await tap(t, key('pay-order'));
        await t.tap(key('simulate'));
        await t.pumpAndSettle();
        expect(api.requests.last.path.endsWith('/$stage'), isTrue);
        if (exit == 'status') {
          await t.tap(find.text('Order status').last);
        } else if (exit == 'app bar') {
          await t.pageBack();
        } else {
          await t.binding.handlePopRoute();
        }
        await t.pumpAndSettle();
        expect(key('simulate'), findsOneWidget);
        expect(api.requests.where((r) => r.method == 'GET'), hasLength(1));
        gate.complete(stage == 'pay' ? (200, {'data': opened}) : (202, ack));
        await t.pumpAndSettle();
        expect(key('payment-pending'), findsOneWidget);
        expect(key('simulate'), findsNothing);
        expect(api.requests.where((r) => r.method == 'POST'), hasLength(2));
        expect(api.requests.last.method, 'GET');
      });
    }
    testWidgets(
      'conflict at $stage returns to authoritative status without retry',
      (t) async {
        var changed = false;
        final api = FakeAdapter((r) {
          if (r.path.endsWith('/$stage')) {
            changed = true;
            return (409, {'message': 'private-conflict'});
          }
          if (r.path.endsWith('/pay')) return (200, {'data': opened});
          return (
            200,
            {
              'data': {...demoOrder, 'status': changed ? 'paid' : 'created'},
            },
          );
        });
        await mount(t, api, route: '/orders/101');
        await tap(t, key('pay-order'));
        await tap(t, key('simulate'));
        expect(key('simulate'), findsNothing);
        expect(find.text('private-conflict'), findsNothing);
        expect(t.widget<Text>(key('current-status')).data, 'Paid');
        expect(
          api.requests.where((r) => r.method == 'POST'),
          hasLength(stage == 'pay' ? 1 : 2),
        );
        expect(api.requests.last.method, 'GET');
      },
    );
  }

  for (final stage in ['pay', 'complete']) {
    testWidgets(
      'a stalled $stage is bounded and late responses cannot post again',
      (t) async {
        final gate = Completer<(int, Object?)>();
        final api = FakeAdapter((r) {
          if (r.path.endsWith('/$stage')) return gate.future;
          if (r.path.endsWith('/pay')) return (200, {'data': opened});
          if (r.path.endsWith('/complete')) return (202, ack);
          return (200, {'data': demoOrder});
        });
        await mount(t, api, route: '/orders/101');
        await tap(t, key('pay-order'));
        await tap(t, key('simulate'));
        final token = api.requests.last.cancelToken!;
        await t.pump(const Duration(seconds: 31));
        await t.pumpAndSettle();
        expect(token.isCancelled, isTrue);
        expect(key('simulate'), findsNothing);
        expect(api.requests.last.method, 'GET');
        gate.complete(stage == 'pay' ? (200, {'data': opened}) : (202, ack));
        await t.pumpAndSettle();
        expect(key('current-status'), findsOneWidget);
        expect(
          api.requests.where((r) => r.method == 'POST'),
          hasLength(stage == 'pay' ? 1 : 2),
        );
      },
    );
  }

  testWidgets('late acknowledgement does not pop a covering dialog', (t) async {
    final gate = Completer<(int, Object?)>();
    final api = FakeAdapter((r) {
      if (r.path.endsWith('/pay')) return (200, {'data': opened});
      if (r.path.endsWith('/complete')) return gate.future;
      return (200, {'data': demoOrder});
    });
    await mount(t, api, route: '/orders/101');
    await tap(t, key('pay-order'));
    await tap(t, key('simulate'));
    final dialog = showDialog<void>(
      context: t.element(key('simulate')),
      builder: (context) => AlertDialog(
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
    await t.pumpAndSettle();
    gate.complete((202, ack));
    await t.pumpAndSettle();
    expect(find.text('Dismiss'), findsOneWidget);
    await tap(t, find.text('Dismiss'));
    await dialog;
    expect(key('simulate'), findsNothing);
    await tap(t, find.text('Order status').last);
    expect(key('payment-pending'), findsOneWidget);
    expect(api.requests.map((r) => r.method), ['GET', 'POST', 'POST', 'GET']);
  });

  testWidgets(
    'uncertain completion unlocks status and checks the server once',
    (t) async {
      var paid = false;
      final api = FakeAdapter((r) {
        if (r.path.endsWith('/pay')) return (200, {'data': opened});
        if (r.path.endsWith('/complete')) {
          paid = true;
          return (503, {});
        }
        return (
          200,
          {
            'data': {...demoOrder, 'status': paid ? 'paid' : 'created'},
          },
        );
      });
      await mount(t, api, route: '/orders/101');
      await tap(t, key('pay-order'));
      await tap(t, key('simulate'));
      expect(key('payment-error'), findsOneWidget);
      await tap(t, find.text('Order status').last);
      expect(t.widget<Text>(key('current-status')).data, 'Paid');
      expect(api.requests.map((r) => r.method), ['GET', 'POST', 'POST', 'GET']);
    },
  );
}
