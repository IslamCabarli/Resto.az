import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'checkout_widget_test.dart' show key, mount, tap;
import 'support/fakes.dart';
import 'support/order_fakes.dart';

class _SlowRefresh {
  final pending = Completer<(int, Object?)>();
  int reads = 0;
  late final fake = FakeAdapter((request) {
    if (request.method != 'GET' || request.path != 'orders/101') {
      throw StateError('Unexpected mutation or different order');
    }
    if (++reads == 2) return pending.future;
    return (200, {'data': demoOrder});
  });

  Future<ProviderContainer> start(WidgetTester t) async {
    final container = await mount(t, fake, route: '/orders/101');
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(reads, 2);
    return container;
  }

  Future<void> choosePayment(WidgetTester t) async {
    final button = key('pay-order');
    expect(t.widget<FilledButton>(button).onPressed, isNotNull);
    await t.ensureVisible(button);
    await t.pumpAndSettle();
    await t.tap(button);
    await t.tap(button);
    await t.pump();
    expect(key('simulate'), findsNothing);
    expect(key('waiting-for-order'), findsOneWidget);
    expect(fake.requests, hasLength(2));
  }
}

void main() {
  testWidgets('a payment choice waits for one poll and opens just one sheet', (
    t,
  ) async {
    final poll = _SlowRefresh();
    await poll.start(t);
    await poll.choosePayment(t);
    await t.pump(const Duration(seconds: 6));
    expect(poll.reads, 2);
    poll.pending.complete((200, {'data': demoOrder}));
    await t.pumpAndSettle();
    expect(key('simulate'), findsOneWidget);
    expect(poll.fake.requests, hasLength(2));
    await t.pageBack();
    await t.pumpAndSettle();
    expect(key('pay-order'), findsOneWidget);
    expect(key('simulate'), findsNothing);
    expect(poll.reads, 3);
  });

  testWidgets(
    'cancel prompt stays accessible but cannot submit a stale order',
    (t) async {
      final poll = _SlowRefresh();
      await poll.start(t);
      expect(t.widget<TextButton>(key('cancel-order')).onPressed, isNotNull);
      await tap(t, key('cancel-order'));
      expect(t.widget<FilledButton>(key('confirm-cancel')).onPressed, isNull);
      poll.pending.complete((
        200,
        {
          'data': {...demoOrder, 'status': 'paid'},
        },
      ));
      await t.pumpAndSettle();
      expect(key('confirm-cancel'), findsNothing);
      expect(key('pay-order'), findsNothing);
      expect(poll.fake.requests, hasLength(2));
    },
  );

  for (final (reason, response) in <(String, (int, Object?))>[
    (
      'cancelled',
      (
        200,
        {
          'data': {...demoOrder, 'status': 'cancelled'},
        },
      ),
    ),
    (
      'already paid',
      (
        200,
        {
          'data': {...demoOrder, 'status': 'paid'},
        },
      ),
    ),
    ('different total', (200, {'data': noCouponOrder})),
    (
      'different table',
      (
        200,
        {
          'data': {
            ...demoOrder,
            'table': {'id': 45, 'number': 6},
          },
        },
      ),
    ),
    (
      'different order',
      (
        200,
        {
          'data': {...demoOrder, 'id': 102},
        },
      ),
    ),
    ('access denied', (403, {})),
    ('network failure', (503, {})),
  ]) {
    testWidgets('payment intent is discarded on $reason', (t) async {
      final poll = _SlowRefresh();
      await poll.start(t);
      await poll.choosePayment(t);
      poll.pending.complete(response);
      await t.pumpAndSettle();
      expect(key('waiting-for-order'), findsNothing);
      expect(key('simulate'), findsNothing);
      expect(poll.fake.requests, hasLength(2));
      if (reason == 'network failure') {
        await t.pump(const Duration(seconds: 5));
        await t.pumpAndSettle();
        expect(poll.reads, 3);
        expect(key('pay-order'), findsOneWidget);
        expect(key('simulate'), findsNothing);
      }
    });
  }

  testWidgets('logout discards the queued sheet and late detail', (t) async {
    final poll = _SlowRefresh();
    final container = await poll.start(t);
    await poll.choosePayment(t);
    await container.read(sessionProvider.notifier).logout();
    await t.pumpAndSettle();
    poll.pending.complete((200, {'data': demoOrder}));
    await t.pumpAndSettle();
    expect(key('current-status'), findsNothing);
    expect(key('simulate'), findsNothing);
    expect(poll.fake.requests, hasLength(2));
  });

  testWidgets('resume refresh still blocks both choices until it succeeds', (
    t,
  ) async {
    final poll = _SlowRefresh();
    await mount(t, poll.fake, route: '/orders/101');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(key('pay-order')).onPressed, isNull);
    expect(t.widget<TextButton>(key('cancel-order')).onPressed, isNull);
    poll.pending.complete((200, {'data': demoOrder}));
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(key('pay-order')).onPressed, isNotNull);
    expect(t.widget<TextButton>(key('cancel-order')).onPressed, isNotNull);
    expect(poll.fake.requests, hasLength(2));
  });

  testWidgets(
    'resuming never replays payment navigation from a cancelled GET',
    (t) async {
      final poll = _SlowRefresh();
      await poll.start(t);
      await poll.choosePayment(t);
      final request = poll.fake.requests.last.cancelToken!;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump();
      expect(request.isCancelled, isTrue);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      poll.pending.complete((200, {'data': demoOrder}));
      await t.pumpAndSettle();
      expect(poll.reads, 3);
      expect(key('simulate'), findsNothing);
      expect(key('pay-order'), findsOneWidget);
    },
  );
}
