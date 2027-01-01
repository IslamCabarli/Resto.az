import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:restaurant/app.dart';
import 'package:restaurant/features/kitchen/data/kitchen_feed.dart';
import 'package:restaurant/features/kitchen/data/staff_orders.dart';
import 'package:restaurant/features/kitchen/domain/ticket.dart';
import 'package:restaurant/features/kitchen/presentation/board_controller.dart';
import 'package:resto_core/resto_core.dart';

const row = <String, dynamic>{
  'id': 1,
  'restaurant_id': 7,
  'table': {'id': 3, 'number': 5},
  'status': 'paid',
  'items': [
    {
      'name': 'Dolma',
      'menu_item_id': 4,
      'quantity': 2,
      'unit_price_minor': 1500,
      'note': 'No onion',
    },
  ],
  'subtotal_minor': 3000,
  'discount_minor': 0,
  'coupon_minor': 0,
  'total_minor': 3000,
  'created_at': '2026-12-19T11:00:00Z',
};
CustomerOrder ticket(String status) =>
    CustomerOrder.fromJson({...row, 'status': status});

class Storage implements AppStorage {
  String? token = 'fixture';
  bool failDeletes = false;
  @override
  Future<String?> read(String key) async =>
      key == StorageKeys.token ? token : null;
  @override
  Future<void> delete(String key) async {
    if (failDeletes) throw StateError('Simulated storage failure');
    token = null;
  }

  @override
  Future<void> write(String key, String value) async {
    if (key == StorageKeys.token) token = value;
  }
}

class FakeHttp implements HttpClientAdapter {
  String role = 'staff';
  int status = 200;
  int logoutStatus = 204;
  List<Map<String, dynamic>> rows = [row];
  final requests = <RequestOptions>[];
  Completer<void>? pause;
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(o);
    if (o.path == 'auth/logout') {
      return ResponseBody.fromString('', logoutStatus);
    }
    if (o.path == 'staff/orders' && pause != null) await pause!.future;
    Object? body;
    if (o.path == 'me') {
      body = {
        'id': 2,
        'restaurant_id': 7,
        'role': role,
        'locale': 'az',
        'phone': '',
      };
    } else if (o.method == 'PATCH') {
      body = {...row, 'status': o.data['status']};
      rows = [body as Map<String, dynamic>];
    } else {
      body = rows;
    }
    return ResponseBody.fromString(
      jsonEncode({'data': body}),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class Feed extends KitchenFeed {
  Feed() : super(Dio());
  final connected = Completer<void>();
  Completer<void>? disconnect;
  int connections = 0;
  void Function(CustomerOrder)? send;
  @override
  Future<void> listen(
    int venue,
    CancelToken stop,
    void Function() ready,
    void Function(CustomerOrder) receive,
  ) async {
    connections++;
    send = receive;
    if (!connected.isCompleted) connected.complete();
    ready();
    disconnect = Completer<void>();
    await Future.any([stop.whenCancel, disconnect!.future]);
  }
}

Future<ProviderContainer> launch(
  WidgetTester t,
  FakeHttp fake, {
  String language = 'en',
  Feed? feed,
  double scale = 1,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(1280, 800);
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final c = ProviderContainer(
    overrides: [
      configProvider.overrideWithValue(AppConfig('https://api.test/api/v1')),
      storageProvider.overrideWithValue(Storage()),
      initialLocaleProvider.overrideWithValue(language),
      if (feed != null) feedProvider.overrideWithValue(feed),
    ],
  );
  addTearDown(c.dispose);
  c.read(dioProvider).httpClientAdapter = fake;
  await t.pumpWidget(
    UncontrolledProviderScope(container: c, child: const KitchenApp()),
  );
  await t.pumpAndSettle();
  return c;
}

void main() {
  test('socket URL accepts only a base and encodes the public key', () {
    expect(
      KitchenFeed.endpoint('wss://example.invalid', 'public')?.path,
      '/app/public',
    );
    for (final u in [
      '',
      'https://example.invalid',
      'wss://user@example.invalid',
      'wss://example.invalid/path',
      'wss://example.invalid?x=1',
      'wss://example.invalid#x',
    ]) {
      expect(KitchenFeed.endpoint(u, 'public'), isNull);
    }
    expect(KitchenFeed.endpoint('wss://example.invalid', 'a/b'), isNull);
  });
  test('ignore foreign channel and reject cross-venue or malformed events', () {
    final frame = {
      'event': 'OrderCreated',
      'channel': 'private-restaurant.7.orders',
      'data': jsonEncode(row),
    };
    expect(KitchenFeed.decodeEvent(frame, 7)?.status, OrderStatus.paid);
    expect(KitchenFeed.decodeEvent(frame, 8), isNull);
    expect(KitchenFeed.decodeEvent({...frame, 'event': 'other'}, 7), isNull);
    for (final change in [
      {'restaurant_id': 9},
      {'status': 'served'},
      {'total_minor': 1},
    ]) {
      expect(
        () => KitchenFeed.decodeEvent({
          ...frame,
          'data': {...row, ...change},
        }, 7),
        throwsA(isA<AppError>()),
      );
    }
  });
  test(
    'handshake posts only socket and channel to the API origin root',
    () async {
      final fake = FakeHttp();
      final dio = Dio(
        BaseOptions(baseUrl: 'https://api.example.invalid/api/v1/'),
      )..httpClientAdapter = fake;
      await expectLater(
        KitchenFeed(dio)
            .authorize('1.2', 'private-restaurant.7.orders', CancelToken()),
        throwsA(isA<AppError>()),
      );
      final req = fake.requests.single;
      expect(
        req.uri.toString(),
        'https://api.example.invalid/broadcasting/auth',
      );
      expect(req.followRedirects, false);
      expect(req.data, {
        'socket_id': '1.2',
        'channel_name': 'private-restaurant.7.orders',
      });
    },
  );
  test('never enable a financial or unsupported transition', () {
    for (final stage in ['created', 'served', 'cancelled', 'refunded']) {
      expect(ticket(stage).next, isNull);
      expect(ticket(stage).lane, isNull);
    }
  });
  test(
    'duplicate rows, foreign restaurant and invalid accounting fail closed',
    () async {
      final fake = FakeHttp();
      final dio = Dio()..httpClientAdapter = fake;
      final service = StaffOrders(ApiClient(dio));
      for (final rows in [
        [row, row],
        [
          {...row, 'restaurant_id': 8},
        ],
        [
          {...row, 'total_minor': 3000.0},
        ],
      ]) {
        fake.rows = rows;
        await expectLater(
          service.list(7, CancelToken()),
          throwsA(isA<AppError>()),
        );
      }
    },
  );
  test(
    'stream duplicate, terminal replay, stale live frame and stop',
    () async {
      final fake = FakeHttp()..rows = [];
      final feed = Feed();
      var sounds = 0;
      final board = BoardController(
        7,
        StaffOrders(ApiClient(Dio()..httpClientAdapter = fake)),
        feed,
        (_) => sounds++,
      )..start();
      addTearDown(board.dispose);
      await feed.connected.future.timeout(const Duration(seconds: 3));
      final send = feed.send!;
      send(ticket('paid'));
      send(ticket('paid'));
      expect(sounds, 1);
      send(ticket('ready'));
      send(ticket('accepted'));
      expect(board.lane(Lane.ready), hasLength(1));
      send(ticket('served'));
      send(ticket('paid'));
      expect(board.lane(Lane.fresh), isEmpty);
      board.stop();
      send(ticket('paid'));
      expect(sounds, 1);
    },
  );
  for (final role in ['guest', 'admin']) {
    testWidgets('no request for non-staff $role', (t) async {
      final fake = FakeHttp()..role = role;
      await launch(t, fake);
      expect(fake.requests.single.path, 'me');
      expect(find.text('No onion'), findsNothing);
    });
  }
  for (final lang in ['az', 'en', 'ru']) {
    for (final brightness in Brightness.values) {
      testWidgets(
        '$lang $brightness tablet at 200 percent with notes and three lanes',
        (t) async {
          final fake = FakeHttp();
          t.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
          await launch(t, fake, language: lang, scale: 2);
          expect(
            Theme.of(t.element(find.text('No onion'))).brightness,
            brightness,
          );
          for (final lane in Lane.values) {
            expect(find.byKey(ValueKey(lane)), findsOneWidget);
          }
          expect(find.text('No onion'), findsOneWidget);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
  }
  testWidgets('all four actions, no duplicate PATCH and remove on served', (
    t,
  ) async {
    final fake = FakeHttp();
    await launch(t, fake);
    for (final status in ['accepted', 'preparing', 'ready', 'served']) {
      const key = ValueKey('advance-1');
      await t.tap(find.byKey(key));
      await t.tap(find.byKey(key));
      await t.pumpAndSettle();
      expect(fake.requests.last.path, 'staff/orders/1/status');
      expect(fake.requests.last.data, {'status': status});
    }
    expect(fake.requests.where((r) => r.method == 'PATCH'), hasLength(4));
    expect(find.text('No onion'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
    'fallback polls and alerts, handles transient error then denies stale data',
    (t) async {
      final fake = FakeHttp()
        ..rows = [
          {...row, 'status': 'created'},
        ];
      await launch(t, fake);
      expect(find.text('No onion'), findsNothing);
      fake.rows = [row];
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(find.text('No onion'), findsOneWidget);
      expect(find.byKey(const ValueKey('alert')), findsOneWidget);
      fake.status = 503;
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(find.text('No onion'), findsOneWidget);
      fake.status = 403;
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(find.text('No onion'), findsNothing);
      final n = fake.requests.length;
      await t.pump(const Duration(seconds: 10));
      expect(fake.requests, hasLength(n));
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'disconnect is visible, polls, rejects old events and reconnects',
    (t) async {
      final feed = Feed();
      final fake = FakeHttp();
      await launch(t, fake, feed: feed);
      final old = feed.send!;
      expect(feed.connections, 1);
      feed.disconnect!.complete();
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.wifi_off), findsOneWidget);
      expect(find.text('Live disconnected · 5s refresh'), findsOneWidget);
      old(ticket('ready'));
      final before = fake.requests.length;
      await t.pump(const Duration(seconds: 5));
      expect(fake.requests.length, greaterThan(before));
      expect(feed.connections, 1);
      expect(find.text('Mark served'), findsNothing);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(feed.connections, 2);
      expect(find.text('Live'), findsOneWidget);
      expect(find.byKey(const ValueKey('alert')), findsNothing);
      feed.disconnect!.complete();
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
      expect(feed.connections, 2);
    },
  );

  testWidgets('access loss prevents reconnect during backoff', (t) async {
    final feed = Feed();
    final fake = FakeHttp();
    await launch(t, fake, feed: feed);
    feed.disconnect!.complete();
    await t.pumpAndSettle();
    fake.status = 403;
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 10));
    expect(feed.connections, 1);
    expect(find.text('No onion'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('polling announces a newly paid ticket just once', (t) async {
    final messenger = t.binding.defaultBinaryMessenger;
    var alerts = 0;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemSound.play' &&
          call.arguments == 'SystemSoundType.alert') {
        alerts++;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final fake = FakeHttp()..rows = [];
    await launch(t, fake);
    expect(alerts, 0);
    fake.rows = [row];
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('alert')), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(alerts, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('in-flight snapshot cannot undo a newer event', (t) async {
    final feed = Feed();
    final fake = FakeHttp();
    await launch(t, fake, feed: feed);
    expect(find.byKey(const ValueKey('alert')), findsNothing);
    final pause = fake.pause = Completer<void>();
    await t.pump(const Duration(seconds: 5));
    feed.send!(ticket('ready'));
    fake.rows = [];
    pause.complete();
    await t.pumpAndSettle();
    expect(find.text('Mark served'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
    'background drops private board; resume waits for current membership',
    (t) async {
      final feed = Feed();
      final fake = FakeHttp();
      await launch(t, fake, feed: feed);
      final old = feed.send!;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await t.pump();
      old(ticket('ready'));
      expect(find.text('No onion'), findsNothing);
      final pause = fake.pause = Completer<void>();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      expect(find.text('No onion'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      fake.status = 401;
      pause.complete();
      await t.pumpAndSettle();
      expect(find.text('Session expired. Sign in again.'), findsOneWidget);
      expect(find.text('No onion'), findsNothing);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'stopping during poll cancels the request and ignores its late data',
    (t) async {
      final fake = FakeHttp();
      await launch(t, fake);
      final pause = fake.pause = Completer<void>();
      await t.pump(const Duration(seconds: 5));
      final request = fake.requests.last;
      expect(request.cancelToken!.isCancelled, false);
      await t.pumpWidget(const SizedBox());
      expect(request.cancelToken!.isCancelled, true);
      pause.complete();
      await t.pump();
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('narrow landscape keeps ticket reachable', (t) async {
    final fake = FakeHttp();
    await launch(t, fake);
    t.view.physicalSize = const Size(640, 360);
    await t.pumpAndSettle();
    expect(find.text('No onion'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('failed revocation keeps the kitchen and sign-out retry', (
    t,
  ) async {
    final fake = FakeHttp()..logoutStatus = 503;
    final c = await launch(t, fake);
    final storage = c.read(storageProvider) as Storage;
    await t.tap(find.byTooltip('Sign out'));
    await t.pumpAndSettle();
    expect(find.text('Could not complete the request.'), findsOneWidget);
    expect(find.text('No onion'), findsOneWidget);
    expect(storage.token != null, isTrue);
    fake.logoutStatus = 204;
    await t.tap(find.byTooltip('Sign out'));
    await t.pumpAndSettle();
    expect(storage.token, isNull);
    expect(find.text('No onion'), findsNothing);
    expect(find.byKey(const ValueKey('phone')), findsOneWidget);
  });
  for (final status in [204, 401]) {
    testWidgets('logout $status hides kitchen on failed secure delete', (
      t,
    ) async {
      final feed = Feed();
      final fake = FakeHttp();
      final c = await launch(t, fake, feed: feed);
      final storage = c.read(storageProvider) as Storage;
      storage.failDeletes = true;
      fake.logoutStatus = status;
      expect(find.text('No onion'), findsOneWidget);
      await t.tap(find.byTooltip('Sign out'));
      await t.pumpAndSettle();
      expect(find.text('No onion'), findsNothing);
      expect(c.read(sessionProvider).value, isNull);
      expect(storage.token != null, isTrue);
      final requests = fake.requests.length;
      feed.send!(ticket('paid'));
      await t.pump(const Duration(seconds: 35));
      expect(fake.requests, hasLength(requests));
      expect(find.text('No onion'), findsNothing);
      storage.failDeletes = false;
      await t.tap(find.textContaining('Try again'));
      await t.pumpAndSettle();
      expect(storage.token, isNull);
      expect(find.byKey(const ValueKey('phone')), findsOneWidget);
      expect(fake.requests, hasLength(requests));
    });
  }
  testWidgets('logout hides orders and stops old connection', (t) async {
    final feed = Feed();
    final fake = FakeHttp();
    final c = await launch(t, fake, feed: feed);
    expect(find.text('Live'), findsOneWidget);
    final logout = c.read(sessionProvider.notifier).logout();
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    await logout;
    await t.pumpAndSettle();
    feed.send!(ticket('paid'));
    await t.pump();
    expect(find.text('No onion'), findsNothing);
    expect(find.byKey(const ValueKey('phone')), findsOneWidget);
  });
}
