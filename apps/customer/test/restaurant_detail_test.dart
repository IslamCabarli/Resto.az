import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/api/app_error.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/restaurants/data/restaurant_detail_repository.dart';
import 'package:customer/features/restaurants/data/restaurant_links.dart';
import 'package:customer/features/restaurants/domain/restaurant.dart';
import 'package:customer/features/restaurants/domain/review.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';

import 'support/fakes.dart';
import 'support/restaurant_detail_fakes.dart';

void main() {
  test(
    'Detail and reviews use exact public contract paths and data envelopes',
    () async {
      final adapter = FakeAdapter(
        (r) => r.path.endsWith('/reviews')
            ? (
                200,
                {
                  'data': [
                    {
                      'id': 9,
                      'user_name': 'Murad',
                      'rating': 5,
                      'text': null,
                      'created_at': '2027-01-20T20:10:00+04:00',
                    },
                  ],
                  'meta': {'page': 1, 'per_page': 20, 'total': 1},
                },
              )
            : (
                200,
                {
                  'data': {'id': 1, 'name': 'Dolma House'},
                },
              ),
      );
      final storage = MemoryStorage()
        ..values[StorageKeys.token] = 'private-token';
      final c = ProviderContainer(
        overrides: [storageProvider.overrideWithValue(storage)],
      );
      addTearDown(c.dispose);
      c.read(publicDioProvider).httpClientAdapter = adapter;
      final repo = c.read(restaurantDetailRepositoryProvider);
      expect((await repo.detail(1)).name, 'Dolma House');
      expect((await repo.recentReviews(1)).single.rating, 5);
      expect(adapter.requests.map((r) => r.uri.path), [
        '/api/v1/restaurants/1',
        '/api/v1/restaurants/1/reviews',
      ]);
      expect(adapter.requests.last.queryParameters, {'page': 1});
      expect(
        adapter.requests.every((r) => !r.headers.containsKey('Authorization')),
        isTrue,
      );
      await expectLater(repo.detail(0), throwsA(isA<AppError>()));
      expect(adapter.requests.length, 2);
    },
  );
  test('Latest five from the returned review page are sorted; invalid ratings rejected', () async {
    final c = ProviderContainer(
      overrides: [storageProvider.overrideWithValue(MemoryStorage())],
    );
    addTearDown(c.dispose);
    c.read(publicDioProvider).httpClientAdapter = FakeAdapter(
      (_) => (
        200,
        {
          'data': [
            for (var i = 1; i <= 6; i++)
              {'id': i, 'rating': 5, 'created_at': '2027-01-0${i}T10:00:00Z'},
          ],
        },
      ),
    );
    final items = await c
        .read(restaurantDetailRepositoryProvider)
        .recentReviews(1);
    expect(items.map((r) => r.id), [6, 5, 4, 3, 2]);
    for (final bad in [0, 6, 4.5]) {
      expect(
        () => Review.fromJson({'id': 1, 'rating': bad}),
        throwsA(isA<AppError>()),
      );
    }
    expect(
      () => Review.fromJson({'id': 1, 'rating': 5, 'created_at': 'invalid'}),
      throwsA(isA<AppError>()),
    );
  });
  test('Directions links contain only fixed HTTPS hosts and restaurant coordinates', () {
    final c = Coordinates(40.3777, 49.892);
    final maps = directionsUri(DirectionsApp.googleMaps, c),
        waze = directionsUri(DirectionsApp.waze, c);
    expect(maps.scheme, 'https');
    expect(maps.host, 'www.google.com');
    expect(maps.path, '/maps/dir/');
    expect(maps.queryParameters, {'api': '1', 'destination': '40.3777,49.892'});
    expect(waze.host, 'waze.com');
    expect(waze.queryParameters, {'ll': '40.3777,49.892', 'navigate': 'yes'});
  });
  test(
    'Installed-app launch succeeds without browser fallback for both providers',
    () async {
      for (final app in DirectionsApp.values) {
        final launcher = FakeLinkLauncher();
        expect(
          await RestaurantLinks(launcher)
              .directions(app, Coordinates(40.3777, 49.892)),
          isTrue,
        );
        expect(
          launcher.calls.single.mode,
          LaunchMode.externalNonBrowserApplication,
        );
      }
    },
  );
  test(
    'App absent or platform exception falls back; total failure is explicit',
    () async {
      for (final app in DirectionsApp.values) {
        final launcher = FakeLinkLauncher((_, mode) {
          if (mode == LaunchMode.externalNonBrowserApplication) {
            throw StateError('no handler');
          }
          return true;
        });
        expect(
          await RestaurantLinks(launcher).directions(app, Coordinates(0, 0)),
          isTrue,
        );
        expect(launcher.calls.map((c) => c.mode), [
          LaunchMode.externalNonBrowserApplication,
          LaunchMode.externalApplication,
        ]);
        expect(launcher.calls.first.uri, launcher.calls.last.uri);
      }
      expect(
        await RestaurantLinks(FakeLinkLauncher((_, _) => false))
            .directions(DirectionsApp.waze, Coordinates(0, 0)),
        isFalse,
      );
    },
  );
  test(
    'Phone opens dialer only; malformed and USSD links are rejected',
    () async {
      final launcher = FakeLinkLauncher();
      final links = RestaurantLinks(launcher);
      expect(await links.phone('+994 (12) 555-11-22'), isTrue);
      expect(launcher.calls.single.uri.toString(), 'tel:+994125551122');
      for (final invalid in [
        null,
        '*123#',
        'https://bad.example',
        '+994123?x=1',
        '12',
        '+1234567890123456',
      ]) {
        expect(await links.phone(invalid), isFalse);
      }
      expect(launcher.calls.length, 1);
    },
  );
}
