import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:restaurant/features/kitchen/data/staff_orders.dart';
import 'package:restaurant/features/kitchen/domain/ticket.dart';
import 'package:restaurant/features/kitchen/presentation/board_controller.dart';
import 'package:resto_core/resto_core.dart';

import 'widget_test.dart' show FakeHttp, Feed, launch, row;

CustomerOrder _ticket(int id, [String status = 'paid']) =>
    CustomerOrder.fromJson({...row, 'id': id, 'status': status});

// Explicit completion ordering: no network, timer delays or real staff data.
class _Orders extends StaffOrders {
  _Orders() : super(ApiClient(Dio()));
  final reads = <Completer<List<CustomerOrder>>>[];
  final writes = <Completer<CustomerOrder>>[];

  @override
  Future<List<CustomerOrder>> list(int venue, CancelToken token) {
    final read = Completer<List<CustomerOrder>>();
    reads.add(read);
    return read.future;
  }

  @override
  Future<CustomerOrder> advance(CustomerOrder current, CancelToken token) {
    final write = Completer<CustomerOrder>();
    writes.add(write);
    return write.future;
  }
}

void main() {
  testWidgets('lost status response never enables a duplicate tap before GET', (
    t,
  ) async {
    final http = FakeHttp();
    await launch(t, http, feed: Feed());
    final button = find.byKey(const ValueKey('advance-1'));
    // This fixture applies the change before returning a failing response.
    final gate = http.pause = Completer<void>();
    http.status = 503;
    await t.tap(button);
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 100));
    expect(http.requests.where((r) => r.method == 'PATCH'), hasLength(1));
    expect(http.requests.last.path, 'staff/orders');
    expect(t.widget<FilledButton>(button).onPressed, isNull);
    await t.tap(button);
    await t.pump(const Duration(milliseconds: 100));
    expect(http.requests.where((r) => r.method == 'PATCH'), hasLength(1));
    http.status = 200;
    gate.complete();
    await t.pumpAndSettle();
    expect(find.text('Start preparing'), findsOneWidget);
    expect(t.widget<FilledButton>(button).onPressed, isNotNull);
    expect(http.requests.where((r) => r.method == 'PATCH'), hasLength(1));
    await t.pumpWidget(const SizedBox());
  });

  group('independent ticket recovery', () {
    late _Orders api;
    late Feed feed;
    late BoardController board;
    late List<int> alerts;
    late CustomerOrder first;

    setUp(() async {
      api = _Orders();
      feed = Feed();
      alerts = [];
      first = _ticket(1);
      board = BoardController(7, api, feed, (order) => alerts.add(order.id));
      addTearDown(board.dispose);
      board.start();
      api.reads.single.complete([first, _ticket(2)]);
      await feed.connected.future;
      expect(alerts, isEmpty);
    });

    test(
      'busy socket cannot starve REST-only orders or duplicate alerts',
      () async {
        for (var id = 3; id < 7; id++) {
          final pending = board.refresh();
          feed.send!(_ticket(1, 'ready'));
          api.reads.last.complete([for (var n = 2; n <= id; n++) _ticket(n)]);
          await pending;
          expect(board.lane(Lane.fresh).map((o) => o.id), contains(id));
          expect(alerts, [for (var n = 3; n <= id; n++) n]);
        }
      },
    );

    test(
      'newer live rows survive a stale list without shielding absent peers',
      () async {
        final pending = board.refresh();
        feed.send!(_ticket(1, 'preparing'));
        feed.send!(_ticket(3));
        api.reads.last.complete([]);
        await pending;
        expect(board.lane(Lane.preparing).single.id, 1);
        expect(board.lane(Lane.fresh).map((o) => o.id), [3]);
        expect(alerts, [3]);
        final fresh = board.refresh();
        api.reads.last.complete([]);
        await fresh;
        expect(board.lane(Lane.fresh), isEmpty);
        expect(board.lane(Lane.preparing), isEmpty);
      },
    );

    test(
      'terminal state wins on either transport, even with a late replay',
      () async {
        final pending = board.refresh();
        feed.send!(_ticket(1, 'accepted'));
        feed.send!(_ticket(2, 'served'));
        api.reads.last.complete([_ticket(1, 'refunded'), _ticket(2)]);
        await pending;
        feed.send!(_ticket(1));
        feed.send!(_ticket(2));
        expect(board.lane(Lane.preparing), isEmpty);
        expect(board.lane(Lane.fresh), isEmpty);
        expect(alerts, isEmpty);
      },
    );

    test(
      'successful PATCH does not drop other orders from a concurrent poll',
      () async {
        final pending = board.refresh();
        final change = board.advance(first);
        api.writes.single.complete(_ticket(1, 'accepted'));
        await change;
        api.reads.last.complete([_ticket(2, 'ready'), _ticket(3)]);
        await pending;
        expect(board.lane(Lane.preparing).single.id, 1);
        expect(board.lane(Lane.ready).single.id, 2);
        expect(alerts, [3]);
        await board.advance(first);
        expect(api.writes, hasLength(1));
      },
    );

    test(
      'valid recovery unlocks actions even during duplicate frames',
      () async {
        final failed = board.refresh();
        api.reads.last.completeError(const AppError('network'));
        await failed;
        expect(board.refreshFailed, isTrue);
        await board.advance(first);
        expect(api.writes, isEmpty);
        final fresh = board.refresh();
        feed.send!(_ticket(1));
        api.reads.last.complete([first]);
        await fresh;
        expect(board.refreshFailed, isFalse);
        expect(alerts, isEmpty);
      },
    );

    test(
      'lost PATCH blocks only its ticket until a post-failure read',
      () async {
        final change = board.advance(first);
        api.writes.single.completeError(const AppError('network'));
        await change;
        expect(board.busy(1), isTrue);
        expect(board.busy(2), isFalse);
        expect(api.reads, hasLength(2));
        final duplicate = board.advance(first);
        expect(api.writes, hasLength(1));
        await duplicate;
        api.reads.last.complete([_ticket(1, 'accepted'), _ticket(2)]);
        await Future<void>.delayed(Duration.zero);
        expect(board.busy(1), isFalse);
        expect(board.lane(Lane.preparing).single.id, 1);
        expect(api.writes, hasLength(1));
      },
    );

    test(
      'overlapping failures coalesce one fresh GET after an older poll',
      () async {
        final pending = board.refresh();
        final changes = board.lane(Lane.fresh).map(board.advance).toList();
        for (final write in api.writes) {
          write.completeError(const AppError('conflict', status: 409));
        }
        await Future.wait(changes);
        expect(api.reads, hasLength(2));
        api.reads.last.complete([first, _ticket(2)]);
        await pending;
        expect(api.reads, hasLength(3));
        expect(board.busy(1), isTrue);
        expect(board.busy(2), isTrue);
        api.reads.last.completeError(const AppError('network'));
        await Future<void>.delayed(Duration.zero);
        expect(board.refreshFailed, isTrue);
        expect(api.reads, hasLength(3));
        await board.advance(first);
        expect(api.writes, hasLength(2));
        final retry = board.refresh();
        api.reads.last.complete([first]);
        await retry;
        expect(board.refreshFailed, isFalse);
        expect(board.busy(1), isFalse);
        expect(api.writes, hasLength(2));
      },
    );

    test(
      'access denial cancels queued recovery, polling and old feed',
      () async {
        final pending = board.refresh();
        final change = board.advance(first);
        api.writes.single.completeError(const AppError('network'));
        await change;
        api.reads.last.completeError(const AppError('denied', status: 403));
        await pending;
        feed.send!(_ticket(3));
        board.start();
        expect(board.accessError, 403);
        expect(board.active, isFalse);
        expect(board.lane(Lane.fresh), isEmpty);
        expect(board.busy(1), isFalse);
        expect(api.reads, hasLength(2));
        expect(api.writes, hasLength(1));
        expect(alerts, isEmpty);
      },
    );

    test(
      'stop clears pending recovery and a late reply cannot change a new board',
      () async {
        final pending = board.refresh();
        final old = api.reads.last;
        final change = board.advance(first);
        api.writes.single.completeError(const AppError('network'));
        await change;
        board.stop();
        expect(board.busy(1), isFalse);
        board.start();
        old.complete([_ticket(9)]);
        await pending;
        expect(board.loaded, isFalse);
        api.reads.last.complete([_ticket(3)]);
        await Future<void>.delayed(Duration.zero);
        expect(board.lane(Lane.fresh).single.id, 3);
        expect(api.reads, hasLength(3));
        expect(alerts, isEmpty);
      },
    );
  });
}
