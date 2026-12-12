import 'dart:async';

import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/api/app_error.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/auth/domain/auth_user.dart';
import 'package:customer/features/auth/domain/phone.dart';
import 'package:customer/features/auth/presentation/otp_controller.dart';
import 'package:customer/features/auth/presentation/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

const userJson = {
  'id': 7,
  'phone': '+994501234567',
  'name': 'Murad',
  'locale': 'az',
  'role': 'guest',
};
final user = AuthUser.fromJson(userJson);

class FakeAuth implements AuthRepository {
  int requests = 0;
  int verifies = 0;
  int meCalls = 0;
  int logouts = 0;
  AppError? restoreError;
  AppError? logoutError;
  Completer<void>? gate;
  Completer<void>? logoutGate;
  Completer<void>? restoreGate;
  @override
  Future<void> requestOtp(String phone) async {
    requests++;
    await gate?.future;
  }

  @override
  Future<({String token, AuthUser user})> verifyOtp(
    String phone,
    String code,
  ) async {
    verifies++;
    await gate?.future;
    if (code != '123456') {
      throw const AppError('validation_failed', status: 422);
    }
    return (token: 'test-token', user: user);
  }

  @override
  Future<AuthUser> me() async {
    meCalls++;
    await restoreGate?.future;
    if (restoreError != null) throw restoreError!;
    return user;
  }

  @override
  Future<void> logout() async {
    logouts++;
    await logoutGate?.future;
    if (logoutError != null) throw logoutError!;
  }
}

ProviderContainer makeContainer(
  MemoryStorage storage,
  FakeAuth repo, {
  DateTime Function()? clock,
}) => ProviderContainer(
  overrides: [
    storageProvider.overrideWithValue(storage),
    authRepositoryProvider.overrideWithValue(repo),
    if (clock != null) clockProvider.overrideWithValue(clock),
  ],
);

void main() {
  test('Azerbaijan number and OTP validation', () {
    expect(normalizeAzPhone('50 123 45 67'), '+994501234567');
    for (final value in [
      '',
      '012345678',
      '123',
      '5012345678',
      '+994501234567',
      'abc',
    ]) {
      expect(normalizeAzPhone(value), isNull);
    }
    expect(validOtp('123456'), isTrue);
    expect(validOtp('12345'), isFalse);
    expect(validOtp('12345a'), isFalse);
  });
  test(
    'Auth repository honors exact paths, body and distinct response envelopes',
    () async {
      final container = ProviderContainer(
        overrides: [storageProvider.overrideWithValue(MemoryStorage())],
      );
      addTearDown(container.dispose);
      final adapter = FakeAdapter(
        (request) => switch (request.path) {
          'auth/otp/request' => (204, null),
          'auth/otp/verify' => (200, {'token': 'test-token', 'user': userJson}),
          'me' => (200, {'data': userJson}),
          _ => (404, {}),
        },
      );
      container.read(dioProvider).httpClientAdapter = adapter;
      final repo = container.read(authRepositoryProvider);
      await repo.requestOtp('+994501234567');
      final result = await repo.verifyOtp('+994501234567', '123456');
      expect(result.user.id, 7);
      expect(result.token, 'test-token');
      expect(adapter.requests[1].data, {
        'phone': '+994501234567',
        'code': '123456',
      });
      expect(adapter.requests[1].headers.containsKey('Authorization'), isFalse);
      expect((await repo.me()).phone, '+994501234567');
      expect(adapter.requests.last.uri.path, '/api/v1/me');
    },
  );
  test('Malformed login response never persists a token', () async {
    final container = ProviderContainer(
      overrides: [storageProvider.overrideWithValue(MemoryStorage())],
    );
    addTearDown(container.dispose);
    container.read(dioProvider).httpClientAdapter = FakeAdapter(
      (_) => (
        200,
        {
          'data': {'token': 'wrong-envelope'},
        },
      ),
    );
    await expectLater(
      container
          .read(authRepositoryProvider)
          .verifyOtp('+994501234567', '123456'),
      throwsA(
        isA<AppError>().having((e) => e.code, 'code', 'invalid_response'),
      ),
    );
  });
  test('Guest startup does not request /me', () async {
    final repo = FakeAuth();
    final container = makeContainer(MemoryStorage(), repo);
    addTearDown(container.dispose);
    expect(await container.read(sessionProvider.future), isNull);
    expect(repo.meCalls, 0);
  });
  test(
    'OTP cooldown uses elapsed time and duplicate requests are prevented',
    () async {
      var now = DateTime(2026, 12, 1);
      final repo = FakeAuth();
      final container = makeContainer(MemoryStorage(), repo, clock: () => now);
      addTearDown(container.dispose);
      final otp = container.read(otpProvider.notifier);
      repo.gate = Completer<void>();
      final first = otp.request('+994501234567');
      await expectLater(otp.request('+994501234567'), throwsA(isA<AppError>()));
      expect(repo.requests, 1);
      repo.gate!.complete();
      await first;
      repo.gate = null;
      expect(container.read(otpProvider)!.remaining(now), 60);
      await expectLater(
        otp.request('+994501234567'),
        throwsA(isA<AppError>().having((e) => e.status, 'status', 429)),
      );
      now = now.add(const Duration(seconds: 61));
      await otp.request('+994501234567');
      expect(repo.requests, 2);
    },
  );
  test('Wrong OTP does not sign in, successful OTP persists and logout clears token', () async {
    final storage = MemoryStorage();
    final repo = FakeAuth();
    final container = makeContainer(storage, repo);
    addTearDown(container.dispose);
    await container.read(sessionProvider.future);
    final otp = container.read(otpProvider.notifier);
    await otp.request('+994501234567');
    await expectLater(otp.verify('999999'), throwsA(isA<AppError>()));
    expect(storage.values[StorageKeys.token], isNull);
    await otp.verify('123456');
    expect(container.read(sessionProvider).value?.id, 7);
    expect(storage.values[StorageKeys.token], 'test-token');
    expect(container.read(otpProvider), isNull);
    await container.read(sessionProvider.notifier).logout();
    expect(storage.values[StorageKeys.token], isNull);
    expect(container.read(sessionProvider).value, isNull);
  });
  test('Duplicate verification sends only one request', () async {
    final storage = MemoryStorage();
    final repo = FakeAuth();
    final container = makeContainer(storage, repo);
    addTearDown(container.dispose);
    await container.read(sessionProvider.future);
    final otp = container.read(otpProvider.notifier);
    await otp.request('+994501234567');
    repo.gate = Completer<void>();
    final first = otp.verify('123456');
    await expectLater(otp.verify('123456'), throwsA(isA<AppError>()));
    expect(repo.verifies, 1);
    repo.gate!.complete();
    await first;
  });
  test('Session restores from persisted token in a new container', () async {
    final storage = MemoryStorage()..values[StorageKeys.token] = 'saved-token';
    final repo = FakeAuth();
    final container = makeContainer(storage, repo);
    addTearDown(container.dispose);
    expect((await container.read(sessionProvider.future))?.id, 7);
    expect(repo.meCalls, 1);
  });
  test('401 clears saved session but network failure preserves it and allows retry', () async {
    final storage = MemoryStorage()..values[StorageKeys.token] = 'saved-token';
    final repo = FakeAuth()..restoreError = const AppError('network');
    final container = makeContainer(storage, repo);
    addTearDown(container.dispose);
    await expectLater(
      container.read(sessionProvider.future),
      throwsA(isA<AppError>()),
    );
    expect(storage.values[StorageKeys.token], 'saved-token');
    repo.restoreError = const AppError('unauthorized', status: 401);
    await container.read(sessionProvider.notifier).retry();
    expect(container.read(sessionProvider).value, isNull);
    expect(storage.values[StorageKeys.token], isNull);
  });
  test('Storage failure does not mark user signed in', () async {
    final storage = MemoryStorage();
    final container = makeContainer(storage, FakeAuth());
    addTearDown(container.dispose);
    await container.read(sessionProvider.future);
    storage.failWrites = true;
    await expectLater(
      container.read(sessionProvider.notifier).accept((
        token: 'secret',
        user: user,
      )),
      throwsA(isA<AppError>().having((e) => e.code, 'code', 'storage')),
    );
    expect(container.read(sessionProvider).value, isNull);
  });
  test('Queued login and logout cannot leave a late saved token', () async {
    final storage = MemoryStorage();
    final container = makeContainer(storage, FakeAuth());
    addTearDown(container.dispose);
    await container.read(sessionProvider.future);
    final session = container.read(sessionProvider.notifier);
    final login = session.accept((token: 'test-token', user: user));
    final logout = session.logout();
    await Future.wait([login, logout]);
    expect(storage.values[StorageKeys.token], isNull);
    expect(container.read(sessionProvider).value, isNull);
  });
}
