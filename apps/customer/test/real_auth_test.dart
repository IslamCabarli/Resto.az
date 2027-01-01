import 'dart:async';

import 'package:customer/core/l10n/error_message.dart';
import 'package:customer/core/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resto_core/resto_core.dart';

import 'auth_test.dart' show FakeAuth, makeContainer, user, userJson;
import 'support/fakes.dart';

ProviderContainer networkContainer(MemoryStorage storage, FakeAdapter adapter) {
  final c = ProviderContainer(
    overrides: [
      storageProvider.overrideWithValue(storage),
      configProvider.overrideWithValue(
        AppConfig('http://main.example:8000/api/v1'),
      ),
    ],
  );
  c.read(dioProvider).httpClientAdapter = adapter;
  return c;
}

class GatedStorage extends MemoryStorage {
  Completer<void>? deleteGate;
  Completer<void>? writeGate;
  final deleteStarted = Completer<void>();
  final writeStarted = Completer<void>();

  @override
  Future<void> delete(String key) async {
    if (!deleteStarted.isCompleted) deleteStarted.complete();
    await deleteGate?.future;
    await super.delete(key);
  }

  @override
  Future<void> write(String key, String value) async {
    if (!writeStarted.isCompleted) writeStarted.complete();
    await writeGate?.future;
    await super.write(key, value);
  }
}

void main() {
  test('Repository logout posts no body, authenticates to main and accepts 204', () async {
    final storage = MemoryStorage()..values[StorageKeys.token] = 'saved-token';
    final adapter = FakeAdapter((_) => (204, null));
    final c = networkContainer(storage, adapter);
    addTearDown(c.dispose);
    await c.read(authRepositoryProvider).logout();
    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.followRedirects, isFalse);
    expect(
      request.uri.toString(),
      'http://main.example:8000/api/v1/auth/logout',
    );
    expect(request.data, isNull);
    expect(request.extra['authenticated'], isTrue);
    expect(request.headers['Authorization'] == 'Bearer saved-token', isTrue);
    expect(request.headers['Accept-Language'], 'az');
    // Revocation does not itself mutate secure storage; the session owns that.
    expect(storage.deletes, isEmpty);
  });

  test(
    'Native token/user envelope and nullable name remain unchanged',
    () async {
      final adapter = FakeAdapter(
        (request) => request.path == 'auth/otp/verify'
            ? (
                200,
                {
                  'token': 'new-token',
                  'user': {...userJson, 'name': null},
                },
              )
            : (
                200,
                {
                  'data': {...userJson, 'name': null},
                },
              ),
      );
      final c = networkContainer(MemoryStorage(), adapter);
      addTearDown(c.dispose);
      final repo = c.read(authRepositoryProvider);
      final login = await repo.verifyOtp('+994501234567', '123456');
      expect(login.token == 'new-token', isTrue);
      expect(login.user.name, isNull);
      expect(login.user.role, 'guest');
      expect(login.user.locale, 'az');
      expect((await repo.me()).name, isNull);
    },
  );

  for (final (status, code) in [
    (422, 'genericValidationException'),
    (401, 'unauthenticated'),
    (429, 'rate_limited'),
  ]) {
    test(
      'Backend $status/$code preserves structured errors and localizes by status',
      () async {
        final adapter = FakeAdapter(
          (_) => (
            status,
            {
              'code': code,
              'message': 'Do not render raw backend text',
              'errors': {
                'phone': ['Do not render raw field text'],
              },
            },
          ),
        );
        final c = networkContainer(MemoryStorage(), adapter);
        addTearDown(c.dispose);
        AppError? received;
        try {
          await c.read(authRepositoryProvider).requestOtp('+994501234567');
        } on AppError catch (error) {
          received = error;
        }
        expect(received?.status, status);
        expect(received?.code, code);
        expect(received?.fields.containsKey('phone'), isTrue);
        for (final locale in ['az', 'en', 'ru']) {
          final l = await AppLocalizations.delegate.load(Locale(locale));
          expect(errorMessage(l, received!), switch (status) {
            422 => l.errorValidation,
            401 => l.errorSession,
            _ => l.errorRateLimit,
          });
        }
      },
    );
  }

  test(
    'Logout waits for server success; duplicate calls share one request',
    () async {
      final storage = MemoryStorage()
        ..values[StorageKeys.token] = 'saved-token';
      final started = Completer<void>();
      final response = Completer<(int, Object?)>();
      final adapter = FakeAdapter((request) {
        if (request.path == 'me') return (200, {'data': userJson});
        started.complete();
        return response.future;
      });
      final c = networkContainer(storage, adapter);
      addTearDown(c.dispose);
      await c.read(sessionProvider.future);
      final session = c.read(sessionProvider.notifier);
      final first = session.logout();
      final duplicate = session.logout();
      expect(identical(first, duplicate), isTrue);
      await started.future;
      expect(storage.values[StorageKeys.token] == 'saved-token', isTrue);
      expect(storage.deletes, isEmpty);
      expect(c.read(sessionProvider).value?.id, user.id);
      response.complete((204, null));
      await Future.wait([first, duplicate]);
      expect(adapter.requests.where((r) => r.path == 'auth/logout').length, 1);
      expect(storage.values.containsKey(StorageKeys.token), isFalse);
      expect(c.read(sessionProvider).value, isNull);
      await session.logout();
      expect(adapter.requests.length, 2); // /me and just one /logout.
    },
  );

  test(
    'Server 401 means already invalid and permits secure deletion',
    () async {
      final storage = MemoryStorage()
        ..values[StorageKeys.token] = 'revoked-token';
      final adapter = FakeAdapter(
        (request) => request.path == 'me'
            ? (200, {'data': userJson})
            : (401, {'code': 'unauthenticated'}),
      );
      final c = networkContainer(storage, adapter);
      addTearDown(c.dispose);
      await c.read(sessionProvider.future);
      await c.read(sessionProvider.notifier).logout();
      expect(storage.values.containsKey(StorageKeys.token), isFalse);
      expect(c.read(sessionProvider).value, isNull);
    },
  );

  for (final failure in ['network', '200', '202', '403', '429', '500', '503']) {
    test(
      'Logout $failure retains current session and token, restart restores, retry revokes',
      () async {
        final storage = MemoryStorage()
          ..values[StorageKeys.token] = 'saved-token';
        var shouldFail = true;
        final adapter = FakeAdapter((request) {
          if (request.path == 'me') return (200, {'data': userJson});
          if (!shouldFail) return (204, null);
          if (failure == 'network') {
            throw DioException.connectionError(
              requestOptions: request,
              reason: 'Simulated offline',
            );
          }
          return (int.parse(failure), {'code': 'server_error'});
        });
        final c = networkContainer(storage, adapter);
        addTearDown(c.dispose);
        await c.read(sessionProvider.future);
        await expectLater(
          c.read(sessionProvider.notifier).logout(),
          throwsA(isA<AppError>()),
        );
        expect(storage.values[StorageKeys.token] == 'saved-token', isTrue);
        expect(storage.deletes, isEmpty);
        expect(c.read(sessionProvider).value?.id, user.id);
        final restarted = networkContainer(storage, adapter);
        addTearDown(restarted.dispose);
        expect((await restarted.read(sessionProvider.future))?.id, user.id);
        expect(adapter.requests.where((r) => r.path == 'me').length, 2);
        shouldFail = false;
        await restarted.read(sessionProvider.notifier).logout();
        expect(storage.values.containsKey(StorageKeys.token), isFalse);
        expect(restarted.read(sessionProvider).value, isNull);
      },
    );
  }

  test('Secure delete failure is surfaced; retry handles revoked server token via 401', () async {
    final storage = MemoryStorage()..values[StorageKeys.token] = 'saved-token';
    var revocations = 0;
    final adapter = FakeAdapter((request) {
      if (request.path == 'me') return (200, {'data': userJson});
      revocations++;
      return revocations == 1
          ? (204, null)
          : (401, {'code': 'unauthenticated'});
    });
    final c = networkContainer(storage, adapter);
    addTearDown(c.dispose);
    await c.read(sessionProvider.future);
    storage.failDeletes = true;
    await expectLater(
      c.read(sessionProvider.notifier).logout(),
      throwsA(isA<AppError>().having((e) => e.code, 'code', 'storage')),
    );
    expect(c.read(sessionProvider).value, isNull);
    expect(c.read(sessionProvider).hasError, isTrue);
    expect(storage.values[StorageKeys.token] == 'saved-token', isTrue);
    storage.failDeletes = false;
    await c.read(sessionProvider.notifier).logout();
    expect(revocations, 2);
    expect(storage.deletes.length, 2);
    expect(storage.values.containsKey(StorageKeys.token), isFalse);
    expect(c.read(sessionProvider).value, isNull);
  });

  test('Logout 401 cleanup retry never restores the revoked user', () async {
    final storage = MemoryStorage()..values[StorageKeys.token] = 'saved-token';
    final repo = FakeAuth()
      ..logoutError = const AppError('unauthenticated', status: 401);
    final c = makeContainer(storage, repo);
    addTearDown(c.dispose);
    await c.read(sessionProvider.future);
    final session = c.read(sessionProvider.notifier);
    storage.failDeletes = true;
    await expectLater(session.logout(), throwsA(isA<AppError>()));
    expect(c.read(sessionProvider).value, isNull);
    await session.retry();
    expect(c.read(sessionProvider).hasError, isTrue);
    expect(c.read(sessionProvider).value, isNull);
    storage.failDeletes = false;
    await session.retry();
    expect(c.read(sessionProvider).requireValue, isNull);
    expect(storage.values.containsKey(StorageKeys.token), isFalse);
    expect(repo.meCalls, 1);
    expect(repo.logouts, 1);
  });

  test('/me 401 with failed deletion retries only local cleanup', () async {
    final storage = MemoryStorage()
      ..values[StorageKeys.token] = 'saved-token'
      ..failDeletes = true;
    final repo = FakeAuth()
      ..restoreError = const AppError('unauthenticated', status: 401);
    final c = makeContainer(storage, repo);
    addTearDown(c.dispose);
    await expectLater(
      c.read(sessionProvider.future),
      throwsA(isA<AppError>().having((e) => e.code, 'code', 'storage')),
    );
    expect(c.read(sessionProvider).value, isNull);
    repo.restoreError = null;
    storage.failDeletes = false;
    await c.read(sessionProvider.notifier).retry();
    expect(c.read(sessionProvider).requireValue, isNull);
    expect(storage.values.containsKey(StorageKeys.token), isFalse);
    expect(repo.meCalls, 1);
  });

  test(
    'Logout storage read failure preserves state and remains retryable',
    () async {
      final storage = MemoryStorage()
        ..values[StorageKeys.token] = 'saved-token';
      final repo = FakeAuth();
      final c = makeContainer(storage, repo);
      addTearDown(c.dispose);
      await c.read(sessionProvider.future);
      storage.failReads = true;
      await expectLater(
        c.read(sessionProvider.notifier).logout(),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'storage')),
      );
      expect(repo.logouts, 0);
      expect(c.read(sessionProvider).value?.id, user.id);
      expect(storage.values[StorageKeys.token] == 'saved-token', isTrue);
      storage.failReads = false;
      await c.read(sessionProvider.notifier).logout();
      expect(repo.logouts, 1);
      expect(storage.values.containsKey(StorageKeys.token), isFalse);
    },
  );

  for (final status in [401, 500]) {
    test(
      '/me $status on restart ${status == 401 ? 'clears invalid' : 'preserves transient'} token',
      () async {
        final storage = MemoryStorage()
          ..values[StorageKeys.token] = 'saved-token';
        var healthy = false;
        final adapter = FakeAdapter(
          (_) => healthy
              ? (200, {'data': userJson})
              : (
                  status,
                  {'code': status == 401 ? 'unauthenticated' : 'server_error'},
                ),
        );
        final c = networkContainer(storage, adapter);
        addTearDown(c.dispose);
        if (status == 401) {
          expect(await c.read(sessionProvider.future), isNull);
          expect(storage.values.containsKey(StorageKeys.token), isFalse);
        } else {
          await expectLater(
            c.read(sessionProvider.future),
            throwsA(isA<AppError>()),
          );
          expect(storage.values[StorageKeys.token] == 'saved-token', isTrue);
          healthy = true;
          await c.read(sessionProvider.notifier).retry();
          expect(c.read(sessionProvider).value?.id, user.id);
        }
      },
    );
  }

  test(
    'Initial 401 restoration cannot delete a later accepted login token',
    () async {
      final storage = MemoryStorage()..values[StorageKeys.token] = 'old-token';
      final repo = FakeAuth()
        ..restoreGate = Completer<void>()
        ..restoreError = const AppError('unauthenticated', status: 401);
      final c = makeContainer(storage, repo);
      addTearDown(c.dispose);
      final restoration = c.read(sessionProvider.future);
      await pumpEventQueue();
      final login = c.read(sessionProvider.notifier).accept((
        token: 'new-token',
        user: user,
      ));
      repo.restoreGate!.complete();
      await restoration;
      await login;
      expect(storage.values[StorageKeys.token] == 'new-token', isTrue);
      expect(c.read(sessionProvider).value?.id, user.id);
    },
  );

  test(
    'Queued logout waits for delayed login write and sends the correct token',
    () async {
      final storage = GatedStorage()..writeGate = Completer<void>();
      final adapter = FakeAdapter((_) => (204, null));
      final c = networkContainer(storage, adapter);
      addTearDown(c.dispose);
      await c.read(sessionProvider.future);
      final session = c.read(sessionProvider.notifier);
      final login = session.accept((token: 'new-token', user: user));
      final logout = session.logout();
      await storage.writeStarted.future;
      expect(adapter.requests, isEmpty);
      storage.writeGate!.complete();
      await Future.wait([login, logout]);
      expect(
        adapter.requests.single.headers['Authorization'] == 'Bearer new-token',
        isTrue,
      );
      expect(storage.values.containsKey(StorageKeys.token), isFalse);
      expect(c.read(sessionProvider).value, isNull);
    },
  );

  test('Delayed logout request and secure deletion cannot send/delete a later login token', () async {
    final storage = GatedStorage()
      ..values[StorageKeys.token] = 'old-token'
      ..deleteGate = Completer<void>();
    final requestStarted = Completer<void>();
    final response = Completer<(int, Object?)>();
    final adapter = FakeAdapter((request) {
      if (request.path == 'me') return (200, {'data': userJson});
      requestStarted.complete();
      return response.future;
    });
    final c = networkContainer(storage, adapter);
    addTearDown(c.dispose);
    await c.read(sessionProvider.future);
    final session = c.read(sessionProvider.notifier);
    final logout = session.logout();
    final login = session.accept((token: 'later-token', user: user));
    await requestStarted.future;
    expect(
      adapter.requests.last.headers['Authorization'] == 'Bearer old-token',
      isTrue,
    );
    expect(storage.values[StorageKeys.token] == 'old-token', isTrue);
    response.complete((204, null));
    await storage.deleteStarted.future;
    expect(c.read(sessionProvider).value, isNull);
    expect(storage.writeStarted.isCompleted, isFalse);
    expect(storage.values[StorageKeys.token] == 'old-token', isTrue);
    storage.deleteGate!.complete();
    await Future.wait([logout, login]);
    expect(storage.values[StorageKeys.token] == 'later-token', isTrue);
    expect(c.read(sessionProvider).value?.id, user.id);
    final restoredAdapter = FakeAdapter((_) => (200, {'data': userJson}));
    final restarted = networkContainer(storage, restoredAdapter);
    addTearDown(restarted.dispose);
    expect((await restarted.read(sessionProvider.future))?.id, user.id);
    expect(
      restoredAdapter.requests.single.headers['Authorization'] ==
          'Bearer later-token',
      isTrue,
    );
  });

  test('Retry /me 401 is serialized ahead of a queued acceptance', () async {
    final storage = MemoryStorage()..values[StorageKeys.token] = 'old-token';
    final repo = FakeAuth()..restoreError = const AppError('network');
    final c = makeContainer(storage, repo);
    addTearDown(c.dispose);
    await expectLater(c.read(sessionProvider.future), throwsA(isA<AppError>()));
    repo
      ..restoreError = const AppError('unauthenticated', status: 401)
      ..restoreGate = Completer<void>();
    final session = c.read(sessionProvider.notifier);
    final retry = session.retry();
    final login = session.accept((token: 'later-token', user: user));
    await pumpEventQueue();
    repo.restoreGate!.complete();
    await Future.wait([retry, login]);
    expect(storage.values[StorageKeys.token] == 'later-token', isTrue);
    expect(c.read(sessionProvider).value?.id, user.id);
  });
}
