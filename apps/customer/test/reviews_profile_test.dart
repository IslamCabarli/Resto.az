import 'dart:async';

import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/api/app_error.dart';
import 'package:customer/core/l10n/locale_controller.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/auth/presentation/session_controller.dart';
import 'package:customer/features/orders/data/order_repository.dart';
import 'package:customer/features/orders/domain/order.dart';
import 'package:customer/features/profile/data/profile_repository.dart';
import 'package:customer/features/profile/domain/loyalty.dart';
import 'package:customer/features/reviews/presentation/review_action.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_test.dart' show userJson;
import 'checkout_widget_test.dart' show key, mount, tap;
import 'support/fakes.dart';
import 'support/order_fakes.dart';

const loyalty = {
  'qualifying_payments_count': 7,
  'required_payments': 10,
  'min_payment_minor': 3000,
  'coupon_amount_minor': 500,
};
final served = {...demoOrder, 'status': 'served'};
const review = {
  'data': {
    'id': 87,
    'user_name': 'Test author',
    'rating': 5,
    'text': 'Əla',
    'created_at': '2026-12-19T11:10:00Z',
  },
};
Map<String, dynamic> history({int page = 1, int total = 1}) => {
  'data': [
    if (total != 0) {...served, 'id': 102 - page},
  ],
  'meta': {'page': page, 'per_page': 1, 'total': total},
};
ProviderContainer container(FakeAdapter adapter) {
  final storage = MemoryStorage()..values[StorageKeys.token] = 'private-test';
  final c = ProviderContainer(
    overrides: [storageProvider.overrideWithValue(storage)],
  );
  addTearDown(c.dispose);
  c.read(dioProvider).httpClientAdapter = adapter;
  return c;
}

void main() {
  test(
    'only served orders can submit, only allowlisted fields are posted',
    () async {
      final fake = FakeAdapter((_) => (201, review));
      final api = container(fake).read(orderRepositoryProvider);
      for (final status in OrderStatus.values.where(
        (s) => s != OrderStatus.served,
      )) {
        await expectLater(
          api.review(
            CustomerOrder.fromJson({...demoOrder, 'status': status.name}),
            5,
            'Hi',
          ),
          throwsA(isA<AppError>()),
        );
      }
      final order = CustomerOrder.fromJson(served);
      for (final rating in [0, 6]) {
        await expectLater(
          api.review(order, rating, 'Hi'),
          throwsA(isA<AppError>()),
        );
      }
      expect(fake.requests, isEmpty);
      await api.review(order, 5, '  ');
      await api.review(order, 5, '  Əla ');
      expect(fake.requests.first.data, {'order_id': 101, 'rating': 5});
      expect(fake.requests.last.data, {
        'order_id': 101,
        'rating': 5,
        'text': 'Əla',
      });
      expect(fake.requests.last.path, 'restaurants/1/reviews');
      expect(fake.requests.last.method, 'POST');
      expect(
        fake.requests.last.headers['Authorization'],
        'Bearer private-test',
      );
    },
  );
  test(
    'wrong account response, blank name and invalid locale rejected',
    () async {
      final fake = FakeAdapter((_) => (200, {'data': userJson}));
      final api = container(fake).read(profileRepositoryProvider);
      await expectLater(api.update(7, name: '  '), throwsA(isA<AppError>()));
      await expectLater(
        api.update(7, name: 'a' * 256),
        throwsA(isA<AppError>()),
      );
      await expectLater(api.update(7, locale: 'de'), throwsA(isA<AppError>()));
      expect(fake.requests, isEmpty);
      await expectLater(api.update(33, name: 'Test'), throwsA(isA<AppError>()));
      expect(fake.requests.single.data, {'name': 'Test'});
    },
  );
  test('loyalty count and money require valid server integers', () {
    for (final delta in [
      {'qualifying_payments_count': 10},
      {'qualifying_payments_count': -1},
      {'required_payments': 0},
      {'coupon_amount_minor': 5.0},
      {'min_payment_minor': '3000'},
    ]) {
      expect(
        () => Loyalty.fromJson({...loyalty, ...delta}),
        throwsA(isA<AppError>()),
      );
    }
  });
  test('reject off-page and duplicate private history', () async {
    final fake = FakeAdapter(
      (r) => (
        200,
        r.queryParameters['page'] == 2
            ? history()
            : {
                'meta': {'page': 1, 'per_page': 2, 'total': 2},
                'data': [served, served],
              },
      ),
    );
    final api = container(fake).read(orderRepositoryProvider);
    for (final n in [0, 1, 2]) {
      await expectLater(
        api.history(n, CancelToken()),
        throwsA(isA<AppError>()),
      );
    }
    expect(fake.requests.length, 2);
  });
  testWidgets('guest profile and history do not access the private API', (
    t,
  ) async {
    final fake = FakeAdapter((_) => (500, {}));
    final c = await mount(t, fake, guest: true, route: '/profile');
    expect(key('history'), findsNothing);
    expect(key('edit-name'), findsNothing);
    c.read(routerProvider).go('/orders');
    await t.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(fake.requests, isEmpty);
  });
  testWidgets(
    'name from server, loyalty progress and profile language update',
    (t) async {
      final fake = FakeAdapter(
        (r) => r.path == 'me/loyalty'
            ? (200, {'data': loyalty})
            : (
                200,
                {
                  'data': {...userJson, 'name': 'Resto Tester', 'locale': 'ru'},
                },
              ),
      );
      final c = await mount(t, fake, route: '/profile');
      expect(find.text('7/10'), findsOneWidget);
      expect(find.textContaining('30.00 ₼'), findsOneWidget);
      expect(find.textContaining('5.00 ₼'), findsOneWidget);
      await tap(t, key('edit-name'));
      await t.enterText(key('profile-name'), '  Resto Tester ');
      await tap(t, key('save-profile'));
      expect(fake.requests.last.method, 'PATCH');
      expect(fake.requests.last.data, {'name': 'Resto Tester'});
      expect(c.read(sessionProvider).requireValue!.name, 'Resto Tester');
      expect(find.text('Resto Tester'), findsOneWidget);
      await tap(t, find.text('English').first);
      await tap(t, find.text('Русский').last);
      expect(fake.requests.last.data, {'locale': 'ru'});
      expect(c.read(localeProvider).languageCode, 'ru');
      expect(await c.read(storageProvider).read(StorageKeys.locale), 'ru');
    },
  );
  testWidgets(
    'failed loyalty read does not block profile or display fake progress',
    (t) async {
      var n = 0;
      final fake = FakeAdapter(
        (_) => (++n == 1 ? (404, {}) : (200, {'data': loyalty})),
      );
      await mount(t, fake, route: '/profile');
      expect(key('loyalty-count'), findsNothing);
      expect(key('history'), findsOneWidget);
      await tap(t, find.text('Try again'));
      expect(find.text('7/10'), findsOneWidget);
    },
  );
  testWidgets(
    'private history pages, return to refreshed page and served action',
    (t) async {
      final fake = FakeAdapter(
        (r) => (200, history(page: r.queryParameters['page'] as int, total: 2)),
      );
      await mount(t, fake, route: '/orders');
      expect(key('history-101'), findsOneWidget);
      expect(find.text('11.00 ₼'), findsOneWidget);
      await tap(t, find.byTooltip('Next page'));
      expect(key('history-100'), findsOneWidget);
      await tap(t, key('history-100'));
      expect(key('write-review'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(t, find.byTooltip('Previous page'));
      expect(fake.requests.map((r) => r.queryParameters['page']), [1, 2, 2, 1]);
    },
  );
  testWidgets('history retry and empty state', (t) async {
    var n = 0;
    final fake = FakeAdapter(
      (_) => (++n == 1 ? (503, {}) : (200, history(total: 0))),
    );
    await mount(t, fake, route: '/orders');
    await tap(t, find.text('Try again'));
    expect(find.text('You haven’t placed an order yet.'), findsOneWidget);
  });
  testWidgets('duplicate review is safe, comment retained, no raw errors', (
    t,
  ) async {
    final fake = FakeAdapter(
      (r) => r.method == 'POST'
          ? (422, {'message': 'private-debug'})
          : (200, {'data': served}),
    );
    await mount(t, fake, route: '/orders/101');
    await tap(t, key('write-review'));
    expect(t.widget<FilledButton>(key('publish-review')).onPressed, isNull);
    await tap(t, key('rating-5'));
    await t.enterText(key('review-text'), 'Əla');
    await tap(t, key('publish-review'));
    expect(find.textContaining('already been reviewed'), findsOneWidget);
    expect(find.text('Əla'), findsOneWidget);
    expect(find.text('private-debug'), findsNothing);
  });
  testWidgets('duplicate tap sends once and logout forgets reviewed IDs', (
    t,
  ) async {
    final gate = Completer<(int, Object?)>();
    final fake = FakeAdapter(
      (r) => r.method == 'POST' ? gate.future : (200, {'data': served}),
    );
    final c = await mount(t, fake, route: '/orders/101');
    await tap(t, key('write-review'));
    await tap(t, key('rating-5'));
    await t.tap(key('publish-review'));
    await t.tap(key('publish-review'));
    await t.pumpAndSettle();
    expect(fake.requests.where((r) => r.method == 'POST').length, 1);
    gate.complete((201, review));
    await t.pumpAndSettle();
    expect(key('write-review'), findsNothing);
    expect(key('view-reviewed-restaurant'), findsOneWidget);
    await c.read(sessionProvider.notifier).logout();
    await t.pumpAndSettle();
    expect(c.read(publishedReviewsProvider), isEmpty);
  });
  for (final locale in ['az', 'en', 'ru']) {
    testWidgets('history and review 320px 200% $locale', (t) async {
      final fake = FakeAdapter(
        (r) => r.method == 'POST' ? (201, review) : (200, history()),
      );
      await mount(t, fake, route: '/orders', narrow: true, locale: locale);
      await tap(t, key('history-101'));
      await tap(t, key('write-review'));
      await tap(t, key('rating-5'));
      await tap(t, key('publish-review'));
      expect(key('view-reviewed-restaurant'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
