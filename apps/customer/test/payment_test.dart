import 'dart:async';

import 'package:customer/features/payments/data/payment_repository.dart';
import 'package:customer/features/payments/domain/payment_session.dart';
import 'package:customer/features/payments/domain/wallet_config.dart';
import 'package:customer/features/payments/presentation/payment_method_sheet.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'checkout_widget_test.dart' show mount, tap, key;
import 'support/fakes.dart';
import 'support/order_fakes.dart';

const session = '00000000-0000-4000-8000-000000000001';
const payload = {'provider': 'fake', 'session_id': session};
const opened = {
  'payment_id': 22,
  'method': 'google_pay',
  'amount_minor': 1100,
  'client_payload': payload,
};
const ack = {
  'data': {'accepted': true},
};
final order = CustomerOrder.fromJson(demoOrder);
PaymentRepository repo(FakeAdapter fake, MemoryStorage storage) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1/'))
    ..httpClientAdapter = fake;
  return PaymentRepository(ApiClient(dio), storage);
}

void main() {
  test(
    'wallet preview is opt-in and requires a platform-specific public ID',
    () {
      const off = WalletConfig(
        googleId: 'fixture',
        appleId: 'merchant.fixture',
      );
      const google = WalletConfig(enabled: true, googleId: 'fixture');
      const apple = WalletConfig(enabled: true, appleId: 'merchant.fixture');
      for (final wallet in Wallet.values) {
        expect(off.canPreview(wallet), isFalse);
        expect(const WalletConfig(enabled: true).canPreview(wallet), isFalse);
        expect(google.canPreview(wallet), wallet == Wallet.google);
        expect(apple.canPreview(wallet), wallet == Wallet.apple);
      }
      for (final invalid in ['', ' ', ' bad', 'bad/id', 'bad@id']) {
        final config = WalletConfig(
          enabled: true,
          googleId: invalid,
          appleId: 'merchant.$invalid',
        );
        expect(config.canPreview(Wallet.google), isFalse);
        expect(config.canPreview(Wallet.apple), isFalse);
      }
      expect(
        const WalletConfig(
          enabled: true,
          appleId: 'fixture',
        ).canPreview(Wallet.apple),
        isFalse,
      );
    },
  );

  for (final (name, field) in <(String, Map<String, dynamic>)>[
    ('wrong method', {'method': 'apple_pay'}),
    ('foreign amount', {'amount_minor': 1101}),
    ('float', {'amount_minor': 1100.0}),
    ('bad id', {'payment_id': 0}),
    (
      'not fake',
      {
        'client_payload': {...payload, 'provider': 'other'},
      },
    ),
    (
      'bad path',
      {
        'client_payload': {...payload, 'session_id': '../other'},
      },
    ),
    ('no session', {'client_payload': {}}),
    ('no payload', {'client_payload': null}),
  ]) {
    test('rejects $name before any completion', () async {
      final fake = FakeAdapter(
        (_) => (
          200,
          {
            'data': {...opened, ...field},
          },
        ),
      );
      await expectLater(
        repo(
          fake,
          MemoryStorage(),
        ).simulate(1, order, Wallet.google, CancelToken()),
        throwsA(isA<AppError>()),
      );
      expect(fake.requests, hasLength(1));
    });
  }
  test('binds method, verified server total and private route; stores only retry UUID', () async {
    final storage = MemoryStorage();
    final fake = FakeAdapter(
      (r) => r.path.endsWith('/pay')
          ? (
              200,
              {
                'data': {...opened, 'method': 'apple_pay'},
              },
            )
          : (202, ack),
    );
    await repo(fake, storage).simulate(9, order, Wallet.apple, CancelToken());
    final request = fake.requests.first;
    expect(request.method, 'POST');
    expect(request.path, 'orders/101/pay');
    expect(request.data, {'method': 'apple_pay'});
    expect(request.extra['authenticated'], true);
    expect(storage.values.values.single, request.headers['Idempotency-Key']);
    expect(isPaymentUuid(storage.values.values.single), true);
    expect(storage.values.values.single, isNot(session));
    final complete = fake.requests.last;
    expect(complete.path, 'dev/payments/$session/complete');
    expect(complete.method, 'POST');
    expect(complete.extra['authenticated'], true);
    expect(complete.data, isNull);
    expect(complete.headers.containsKey('Idempotency-Key'), false);
  });
  test(
    'retry UUID survives repository restart, scoped by account and order',
    () async {
      final storage = MemoryStorage();
      final fake = FakeAdapter((_) => (503, {}));
      final second = CustomerOrder.fromJson({...demoOrder, 'id': 102});
      for (final (user, o) in [
        (1, order),
        (1, order),
        (2, order),
        (1, second),
      ]) {
        await expectLater(
          repo(fake, storage).simulate(user, o, Wallet.google, CancelToken()),
          throwsA(isA<AppError>()),
        );
      }
      final keys = fake.requests
          .map((r) => r.headers['Idempotency-Key'])
          .toList();
      expect(keys[0], keys[1]);
      expect(keys.toSet(), hasLength(3));
    },
  );
  test('only a definitive session conflict rotates the key', () async {
    final storage = MemoryStorage();
    var status = 503;
    final fake = FakeAdapter(
      (r) => r.path.endsWith('/pay') ? (200, {'data': opened}) : (status, {}),
    );
    for (final code in [503, 409, 202]) {
      status = code;
      await expectLater(
        repo(fake, storage).simulate(1, order, Wallet.google, CancelToken()),
        throwsA(isA<AppError>()),
      );
    }
    final keys = fake.requests
        .where((r) => r.path.endsWith('/pay'))
        .map((r) => r.headers['Idempotency-Key'])
        .toList();
    expect(keys[0], keys[1]);
    expect(keys[1], isNot(keys[2]));
  });
  test('corrupt or inaccessible storage, cancellation and non-created orders fail closed', () async {
    final fake = FakeAdapter((_) => (200, {}));
    final storage = MemoryStorage();
    final service = repo(fake, storage);
    storage.failWrites = true;
    await expectLater(
      service.simulate(1, order, Wallet.google, CancelToken()),
      throwsStateError,
    );
    storage.failWrites = false;
    await expectLater(
      service.simulate(1, order, Wallet.google, CancelToken()..cancel()),
      throwsA(isA<AppError>()),
    );
    storage.values[storage.values.keys.single] = 'bad';
    await expectLater(
      service.simulate(1, order, Wallet.google, CancelToken()),
      throwsA(isA<AppError>()),
    );
    await expectLater(
      service.simulate(
        1,
        CustomerOrder.fromJson({...demoOrder, 'status': 'paid'}),
        Wallet.google,
        CancelToken(),
      ),
      throwsA(isA<AppError>()),
    );
    expect(fake.requests, isEmpty);
  });
  testWidgets(
    'double tap once, 202 still created, then confirmation from GET',
    (t) async {
      final gate = Completer<(int, Object?)>();
      var paid = false;
      final fake = FakeAdapter((r) {
        if (r.path.endsWith('/pay')) return gate.future;
        if (r.path.endsWith('/complete')) return (202, ack);
        return (
          200,
          {
            'data': {...demoOrder, 'status': paid ? 'paid' : 'created'},
          },
        );
      });
      final c = await mount(t, fake, route: '/orders/101');
      await tap(t, key('pay-order'));
      final sheet = t.widget<PaymentMethodSheet>(
        find.byType(PaymentMethodSheet),
      );
      const settings = WalletConfig.fromEnvironment();
      expect(sheet.walletPreview != null, settings.canPreview(Wallet.google));
      expect(
        find.text('Mobile wallet payments are not available yet.'),
        findsOneWidget,
      );
      await t.tap(key('simulate'));
      await t.tap(key('simulate'));
      await t.pump();
      expect(t.widget<FilledButton>(key('simulate')).onPressed, isNull);
      await t.pump(const Duration(seconds: 6));
      expect(fake.requests, hasLength(2));
      gate.complete((200, {'data': opened}));
      await t.pumpAndSettle();
      expect(key('payment-pending'), findsOneWidget);
      expect(key('pay-order'), findsNothing);
      expect(
        fake.requests.where((r) => r.path.endsWith('/complete')),
        hasLength(1),
      );
      expect(
        fake.requests
            .where((r) => r.method == 'POST')
            .every((r) => r.headers.containsKey('Authorization')),
        true,
      );
      paid = true;
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(t.widget<Text>(key('current-status')).data, 'Paid');
      expect(key('pay-order'), findsNothing);
      expect(key('payment-pending'), findsNothing);
      expect(
        (c.read(storageProvider) as MemoryStorage).values.keys.where(
          (k) => k.startsWith('resto.sandbox.'),
        ),
        isEmpty,
      );
    },
  );
  testWidgets('safe failure and explicit retry preserve the original key', (
    t,
  ) async {
    var calls = 0;
    final fake = FakeAdapter((r) {
      if (r.path.endsWith('/pay')) {
        return ++calls == 1
            ? (503, {'message': 'private-detail'})
            : (200, {'data': opened});
      }
      if (r.path.endsWith('/complete')) return (202, ack);
      return (200, {'data': demoOrder});
    });
    await mount(t, fake, route: '/orders/101');
    await tap(t, key('pay-order'));
    await tap(t, key('simulate'));
    expect(find.text('private-detail'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
    await tap(t, key('simulate'));
    expect(calls, 2);
    expect(
      fake.requests
          .where((r) => r.path.endsWith('/pay'))
          .map((r) => r.headers['Idempotency-Key'])
          .toSet(),
      hasLength(1),
    );
  });
  testWidgets('logout while opening prevents the completion request', (
    t,
  ) async {
    final gate = Completer<(int, Object?)>();
    final fake = FakeAdapter((r) {
      if (r.path.endsWith('/pay')) return gate.future;
      return (200, {'data': demoOrder});
    });
    final c = await mount(t, fake, route: '/orders/101');
    await tap(t, key('pay-order'));
    await tap(t, key('simulate'));
    await c.read(sessionProvider.notifier).logout();
    await t.pumpAndSettle();
    gate.complete((200, {'data': opened}));
    await t.pumpAndSettle();
    expect(key('simulate'), findsNothing);
    expect(fake.requests.where((r) => r.path.endsWith('/complete')), isEmpty);
  });
  for (final locale in ['az', 'en', 'ru']) {
    testWidgets('$locale payment at 320px and 200%', (t) async {
      final fake = FakeAdapter(
        (r) => r.method == 'GET' ? (200, {'data': demoOrder}) : (503, {}),
      );
      await mount(t, fake, route: '/orders/101', narrow: true, locale: locale);
      await tap(t, key('pay-order'));
      await t.dragUntilVisible(
        key('simulate'),
        find.byType(ListView).first,
        const Offset(0, -140),
      );
      await tap(t, key('simulate'));
      expect(key('payment-error'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
