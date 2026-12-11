import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/api/app_error.dart';
import 'package:customer/core/config/app_config.dart';
import 'package:customer/core/l10n/locale_controller.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/core/utils/money.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  test('Money formatting is integer-only and handles boundary values', () {
    expect(formatMoney(3500), '35.00 ₼');
    expect(formatMoney(0), '0.00 ₼');
    expect(formatMoney(1), '0.01 ₼');
    expect(formatMoney(109), '1.09 ₼');
    expect(formatMoney(-1), '-0.01 ₼');
    expect(formatMoney(9007199254740991), '90071992547409.91 ₼');
  });
  test('Config validates URLs and preserves API prefix', () {
    expect(
      AppConfig('http://localhost:4010/api/v1///').apiBaseUrl,
      'http://localhost:4010/api/v1/',
    );
    for (final url in [
      'bad',
      'ftp://host',
      'https://x?key=secret',
      'https://user:pass@x',
    ]) {
      expect(() => AppConfig(url), throwsArgumentError);
    }
  });
  test(
    'Language persistence, unsupported locale and storage failure',
    () async {
      final storage = MemoryStorage();
      final container = ProviderContainer(
        overrides: [storageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      await container.read(localeProvider.notifier).select('ru');
      expect(container.read(localeProvider).languageCode, 'ru');
      expect(storage.values[StorageKeys.locale], 'ru');
      await expectLater(
        container.read(localeProvider.notifier).select('xx'),
        throwsArgumentError,
      );
      storage.failWrites = true;
      await expectLater(
        container.read(localeProvider.notifier).select('en'),
        throwsStateError,
      );
      expect(container.read(localeProvider).languageCode, 'ru');
    },
  );
  test(
    'Dio preserves prefix, sets locale and token; public OTP omits token',
    () async {
      final storage = MemoryStorage()
        ..values[StorageKeys.token] = 'test-only-token';
      final container = ProviderContainer(
        overrides: [storageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      final adapter = FakeAdapter((_) => (200, {'data': {}}));
      container.read(dioProvider).httpClientAdapter = adapter;
      final api = container.read(apiClientProvider);
      await api.request('me');
      expect(adapter.requests.last.uri.path, '/api/v1/me');
      expect(
        adapter.requests.last.headers['Authorization'] ==
            'Bearer test-only-token',
        isTrue,
      );
      expect(adapter.requests.last.headers['Accept-Language'], 'az');
      await container.read(localeProvider.notifier).select('en');
      await api.request(
        'auth/otp/request',
        method: 'POST',
        authenticated: false,
      );
      expect(adapter.requests.last.headers['Accept-Language'], 'en');
      expect(
        adapter.requests.last.headers.containsKey('Authorization'),
        isFalse,
      );
      await expectLater(api.request('/me'), throwsArgumentError);
    },
  );
  test('Contract validation errors become AppError', () async {
    final container = ProviderContainer(
      overrides: [storageProvider.overrideWithValue(MemoryStorage())],
    );
    addTearDown(container.dispose);
    container.read(dioProvider).httpClientAdapter = FakeAdapter(
      (_) => (
        422,
        {
          'code': 'validation_failed',
          'message': 'Invalid phone',
          'errors': {
            'phone': ['Invalid'],
          },
        },
      ),
    );
    await expectLater(
      container
          .read(apiClientProvider)
          .request('auth/otp/request', method: 'POST'),
      throwsA(
        isA<AppError>().having((e) => e.status, 'status', 422).having(
          (e) => e.fields['phone'],
          'fields',
          ['Invalid'],
        ),
      ),
    );
  });
}
