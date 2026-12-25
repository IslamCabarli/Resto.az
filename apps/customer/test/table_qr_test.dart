import 'package:customer/features/qr/data/table_repository.dart';
import 'package:customer/features/qr/domain/table_qr.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resto_core/resto_core.dart';

import 'support/fakes.dart';

void main() {
  const url = 'https://resto.az/t/';
  const code = 'aA_2.b-9';
  test(
    'preserves case in the only token segment and supports a configured host',
    () {
      expect(TableQr.parse('$url$code', expectedHost: 'resto.az'), code);
      expect(
        TableQr.parse(
          'https://Pilot.Example/t/$code',
          expectedHost: 'pilot.example',
        ),
        code,
      );
      expect(TableQr.parse('$url$code', expectedHost: 'pilot.example'), isNull);
      expect(
        TableQr.parse(url + 'a' * 255, expectedHost: 'resto.az'),
        hasLength(255),
      );
    },
  );
  test('no configured QR origin means no scans', () {
    expect(TableQr.parse('$url$code', expectedHost: ''), isNull);
  });
  for (final (index, value) in [
    null,
    '',
    code,
    'http://resto.az/t/$code',
    'https://@resto.az/t/$code',
    'https://resto.az:443/t/$code',
    'https://resto.az./t/$code',
    'https://resto.az.example/t/$code',
    'https://resto.az@foo/t/$code',
    'https://resto.az/%74/$code',
    'https://resto.az/a/../t/$code',
    'https://resto.az/T/$code',
    url + 'x' * 7,
    url + 'x' * 256,
    ' $url$code',
    '$url$code ',
    '$url$code?',
    '$url$code#x',
    '$url$code/',
    '$url$code%2F',
    '$url$code\n',
    '$url$code\\x',
  ].indexed) {
    test('reject noncanonical QR case $index', () {
      expect(TableQr.parse(value, expectedHost: 'resto.az'), isNull);
    });
  }
  test(
    'resolver sends one guest request, no storage, minimal context',
    () async {
      final storage = MemoryStorage();
      final c = ProviderContainer(
        overrides: [
          testApi,
          storageProvider.overrideWithValue(storage),
          initialLocaleProvider.overrideWithValue('ru'),
        ],
      );
      addTearDown(c.dispose);
      final fake = FakeAdapter(
        (_) => (
          200,
          {
            'data': {
              'restaurant': {'id': 3},
              'table': {'id': 44, 'number': 5},
            },
          },
        ),
      );
      c.read(publicDioProvider).httpClientAdapter = fake;
      final repo = c.read(tableRepositoryProvider);
      await expectLater(
        repo.resolve('short', CancelToken()),
        throwsA(isA<AppError>()),
      );
      expect(await repo.resolve(code, CancelToken()), (
        restaurantId: 3,
        id: 44,
        number: 5,
      ));
      final r = fake.requests.single;
      expect(r.method, 'GET');
      expect(r.path, 'tables/resolve');
      expect(r.queryParameters, {'token': code});
      expect(r.extra['authenticated'], false);
      expect(r.headers['Accept-Language'], 'ru');
      expect(
        r.headers.keys.map((s) => s.toLowerCase()),
        isNot(contains('authorization')),
      );
      expect(storage.reads, isEmpty);
      expect(storage.values, isEmpty);
    },
  );
  test('malformed resolution is never a table binding', () async {
    final c = ProviderContainer(overrides: [testApi]);
    addTearDown(c.dispose);
    for (final table in [
      null,
      {},
      {'id': 4, 'number': '5'},
      {'id': 0, 'number': 5},
    ]) {
      c.read(publicDioProvider).httpClientAdapter = FakeAdapter(
        (_) => (
          200,
          {
            'data': {
              'restaurant': {'id': 3},
              'table': table,
            },
          },
        ),
      );
      await expectLater(
        c.read(tableRepositoryProvider).resolve(code, CancelToken()),
        throwsA(isA<AppError>()),
      );
    }
  });
}
