import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/api/app_error.dart';
import 'package:customer/core/config/app_config.dart';
import 'package:customer/core/l10n/locale_controller.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/restaurants/data/restaurant_detail_repository.dart';
import 'package:customer/features/restaurants/data/restaurant_repository.dart';
import 'package:customer/features/restaurants/domain/restaurant_filters.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

bool hasCredentials(RequestOptions request) => request.headers.keys.any(
  (key) => const {
    'authorization',
    'proxy-authorization',
    'cookie',
    'cookie2',
  }.contains(key.toLowerCase()),
);

void main() {
  test('Default is real main API; absent discovery override uses main', () {
    final config = AppConfig.fromEnvironment();
    expect(config.apiBaseUrl, 'http://10.0.2.2:8000/api/v1/');
    expect(config.discoveryBaseUrl, config.apiBaseUrl);
    final custom = AppConfig('https://api.example/api/v1///');
    expect(custom.apiBaseUrl, 'https://api.example/api/v1/');
    expect(custom.discoveryBaseUrl, custom.apiBaseUrl);
  });

  test('Explicit debug discovery override preserves both URL prefixes', () {
    final config = AppConfig(
      'http://10.0.2.2:8000/api/v1/',
      discoveryBaseUrl: 'http://10.0.2.2:4010/api/v1///',
    );
    expect(config.apiBaseUrl, 'http://10.0.2.2:8000/api/v1/');
    expect(config.discoveryBaseUrl, 'http://10.0.2.2:4010/api/v1/');
  });

  test(
    'Both URL settings reject malformed URLs and credential/query leaks',
    () {
      for (final (index, value) in [
        '',
        'bad',
        '//host/api/v1',
        'ftp://host/api/v1',
        'http:///api/v1',
        'http://:4010/api/v1',
        'https://user:pass@host/api/v1',
        'https://@host/api/v1',
        'https://host/api/v1?secret=value',
        'https://host/api/v1?',
        'https://host/api/v1#fragment',
        'https://host/api/v1#',
        'https://bad host/api/v1',
        'https://host:0/api/v1',
        'https://host:65536/api/v1',
        'https://host:bad/api/v1',
        r'https://host\api/v1',
        'https://host/api/\nv1',
      ].indexed) {
        expect(
          () => AppConfig(value),
          throwsArgumentError,
          reason: 'Invalid URL case $index',
        );
        expect(
          () =>
              AppConfig('https://api.example/api/v1', discoveryBaseUrl: value),
          throwsArgumentError,
          reason: 'Invalid discovery URL case $index',
        );
      }
    },
  );

  test('Both URL settings reject raw surrounding whitespace and controls', () {
    for (final (index, value) in [
      ' https://api.example/api/v1',
      'https://api.example/api/v1 ',
      '\thttps://api.example/api/v1',
      'https://api.example/api/v1\t',
      '\nhttps://api.example/api/v1',
      'https://api.example/api/v1\r\n',
      '\u0000https://api.example/api/v1',
      'https://api.example/api/v1\u007f',
      '\u0085https://api.example/api/v1',
      'https://api.example/api/v1\u0085',
      '\u00a0https://api.example/api/v1',
      'https://api.example/api/v1\u00a0',
      '   ',
    ].indexed) {
      expect(
        () => AppConfig(value),
        throwsArgumentError,
        reason: 'Raw main URL case $index',
      );
      expect(
        () => AppConfig('https://api.example/api/v1', discoveryBaseUrl: value),
        throwsArgumentError,
        reason: 'Raw discovery URL case $index',
      );
    }
  });

  test(
    'All nondebug modes reject overrides; release main HTTPS guard remains',
    () {
      for (final release in [false, true]) {
        expect(
          () => AppConfig.validateBuildMode(
            apiBaseUrl: 'https://api.example/api/v1/',
            hasDiscoveryOverride: true,
            isDebug: false,
            isRelease: release,
          ),
          throwsArgumentError,
        );
        expect(
          () => AppConfig.validateBuildMode(
            apiBaseUrl: 'https://api.example/api/v1/',
            hasDiscoveryOverride: false,
            isDebug: false,
            isRelease: release,
          ),
          returnsNormally,
        );
      }
      for (final hasOverride in [false, true]) {
        expect(
          () => AppConfig.validateBuildMode(
            apiBaseUrl: 'http://api.example/api/v1/',
            hasDiscoveryOverride: hasOverride,
            isDebug: false,
            isRelease: true,
          ),
          throwsArgumentError,
        );
      }
    },
  );

  test('Public Dio cannot read secure storage or send credentials, even with authenticated true', () async {
    final storage = MemoryStorage()..failReads = true;
    final c = ProviderContainer(
      overrides: [
        storageProvider.overrideWithValue(storage),
        configProvider.overrideWithValue(
          AppConfig(
            'http://main.example:8000/api/v1',
            discoveryBaseUrl: 'http://mock.example:4010/api/v1',
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    final main = c.read(dioProvider);
    final public = c.read(publicDioProvider);
    expect(identical(main, public), isFalse);
    main.options.headers['Authorization'] = 'private-main-header';
    final adapter = FakeAdapter((_) => (200, {'data': []}));
    public.httpClientAdapter = adapter;
    public.options.headers.addAll({
      'aUtHoRiZaTiOn': 'accidentally-supplied-credential',
      'Cookie': 'session=private',
      'cookie2': 'session=private',
      'Proxy-Authorization': 'private',
    });
    final api = c.read(publicApiClientProvider);
    for (final locale in ['az', 'en', 'ru']) {
      if (locale != 'az') {
        await c.read(localeProvider.notifier).select(locale);
      }
      await api.request('restaurants', authenticated: true);
      final request = adapter.requests.last;
      expect(
        request.uri.toString(),
        'http://mock.example:4010/api/v1/restaurants',
      );
      expect(hasCredentials(request), isFalse);
      expect(request.extra['authenticated'], isFalse);
      expect(request.headers['Accept-Language'], locale);
      expect(request.headers['Accept'], 'application/json');
    }
    expect(storage.reads, isEmpty);
  });

  for (final useOverride in [false, true]) {
    test(
      'Repositories use only public Dio; explicit override=$useOverride',
      () async {
        final storage = MemoryStorage()
          ..values[StorageKeys.token] = 'private-test-token';
        final c = ProviderContainer(
          overrides: [
            storageProvider.overrideWithValue(storage),
            configProvider.overrideWithValue(
              AppConfig(
                'http://main.example:8000/api/v1',
                discoveryBaseUrl: useOverride
                    ? 'http://mock.example:4010/api/v1'
                    : null,
              ),
            ),
          ],
        );
        addTearDown(c.dispose);
        final main = FakeAdapter((_) => (200, {'data': {}}));
        final public = FakeAdapter(
          (request) => (
            200,
            request.path == 'restaurants'
                ? {
                    'data': [
                      {'id': 1},
                    ],
                    'meta': {'page': 1, 'per_page': 20, 'total': 1},
                  }
                : request.path.endsWith('/reviews')
                ? {'data': []}
                : {
                    'data': {'id': 1},
                  },
          ),
        );
        c.read(dioProvider).httpClientAdapter = main;
        c.read(publicDioProvider).httpClientAdapter = public;
        await c
            .read(restaurantRepositoryProvider)
            .list(const RestaurantFilters(), 1);
        final detail = c.read(restaurantDetailRepositoryProvider);
        await detail.detail(1);
        await detail.recentReviews(1);
        expect(main.requests, isEmpty);
        expect(storage.reads, isEmpty);
        expect(public.requests.map((r) => r.uri.path), [
          '/api/v1/restaurants',
          '/api/v1/restaurants/1',
          '/api/v1/restaurants/1/reviews',
        ]);
        expect(public.requests.every((r) => !hasCredentials(r)), isTrue);
        expect(
          public.requests.every((r) => r.extra['authenticated'] == false),
          isTrue,
        );
        expect(
          public.requests.every(
            (r) => r.uri.port == (useOverride ? 4010 : 8000),
          ),
          isTrue,
        );
        await c.read(apiClientProvider).request('me');
        // Compare only a boolean so an assertion failure never prints a token.
        expect(
          main.requests.single.headers['Authorization'] ==
              'Bearer private-test-token',
          isTrue,
        );
        expect(main.requests.single.uri.host, 'main.example');
        expect(storage.reads, [StorageKeys.token]);
      },
    );
  }

  test(
    'Discovery network failures do not fall back to main or another origin',
    () async {
      final storage = MemoryStorage()..failReads = true;
      final c = ProviderContainer(
        overrides: [
          storageProvider.overrideWithValue(storage),
          configProvider.overrideWithValue(
            AppConfig(
              'http://main.example:8000/api/v1',
              discoveryBaseUrl: 'http://mock.example:4010/api/v1',
            ),
          ),
        ],
      );
      addTearDown(c.dispose);
      final main = FakeAdapter((_) => (200, {'data': []}));
      final public = FakeAdapter(
        (r) => throw DioException.connectionError(
          requestOptions: r,
          reason: 'Simulated connection failure',
        ),
      );
      c.read(dioProvider).httpClientAdapter = main;
      c.read(publicDioProvider).httpClientAdapter = public;
      await expectLater(
        c.read(restaurantRepositoryProvider).list(const RestaurantFilters(), 1),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'network')),
      );
      expect(main.requests, isEmpty);
      expect(public.requests.length, 1);
      expect(storage.reads, isEmpty);
    },
  );
}
