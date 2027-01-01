import 'dart:async';

import 'package:customer/app.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'auth_test.dart' show FakeAuth, makeContainer, user, userJson;
import 'real_auth_test.dart' show networkContainer;
import 'support/fakes.dart';

final _invalid = throwsA(
  isA<AppError>().having((error) => error.code, 'code', 'invalid_response'),
);

void main() {
  for (final status in [200, 202]) {
    test(
      'logout $status cannot silently discard an unrevoked session',
      () async {
        final storage = MemoryStorage()..values[StorageKeys.token] = 'fixture';
        var revoke = false;
        final adapter = FakeAdapter((request) {
          if (request.path == 'me') return (200, {'data': userJson});
          return revoke ? (204, null) : (status, {});
        });
        final c = networkContainer(storage, adapter);
        addTearDown(c.dispose);
        await c.read(sessionProvider.future);
        final session = c.read(sessionProvider.notifier);
        await expectLater(session.logout(), _invalid);
        expect(c.read(sessionProvider).requireValue?.id, user.id);
        expect(storage.deletes, isEmpty);
        expect(adapter.requests, hasLength(2));
        revoke = true;
        await session.logout();
        expect(c.read(sessionProvider).requireValue, isNull);
        expect(storage.deletes, [StorageKeys.token]);
        expect(adapter.requests, hasLength(3));
      },
    );
    test('challenge $status must not start a success countdown', () async {
      final c = networkContainer(
        MemoryStorage(),
        FakeAdapter((_) => (status, {})),
      );
      addTearDown(c.dispose);
      await expectLater(
        c.read(otpProvider.notifier).request(user.phone),
        _invalid,
      );
      expect(c.read(otpProvider), isNull);
    });
  }

  for (final (description, status, token, account) in [
    ('unconfirmed', 202, 'fixture', userJson),
    (
      'different phone',
      200,
      'fixture',
      {...userJson, 'phone': '+994500000000'},
    ),
    ('blank credential', 200, '  ', userJson),
    ('unsafe credential', 200, 'test\r\nheader', userJson),
    ('invalid owner', 200, 'fixture', {...userJson, 'id': 0}),
  ]) {
    test('$description login never creates a session', () async {
      final storage = MemoryStorage();
      final adapter = FakeAdapter(
        (request) => request.path == 'auth/otp/request'
            ? (204, null)
            : (status, {'token': token, 'user': account}),
      );
      final c = networkContainer(storage, adapter);
      addTearDown(c.dispose);
      await c.read(sessionProvider.future);
      final otp = c.read(otpProvider.notifier);
      await otp.request(user.phone);
      await expectLater(otp.verify('123456'), _invalid);
      expect(c.read(sessionProvider).requireValue, isNull);
      expect(storage.values.containsKey(StorageKeys.token), isFalse);
      expect(adapter.requests, hasLength(2));
    });
  }

  test('profile restore and update require final 200, never a 202', () async {
    final storage = MemoryStorage()..values[StorageKeys.token] = 'fixture';
    var success = false;
    final adapter = FakeAdapter(
      (_) => (
        success ? 200 : 202,
        {
          'data': {...userJson, 'name': success ? 'Original' : 'Unconfirmed'},
        },
      ),
    );
    final c = networkContainer(storage, adapter);
    addTearDown(c.dispose);
    await expectLater(c.read(sessionProvider.future), _invalid);
    expect(storage.deletes, isEmpty);
    final session = c.read(sessionProvider.notifier);
    success = true;
    await session.retry();
    success = false;
    await expectLater(session.updateProfile(user.id, name: 'New'), _invalid);
    expect(c.read(sessionProvider).requireValue?.name, 'Original');
  });

  test('auth and profile requests never accept redirected success', () async {
    final adapter = FakeAdapter(
      (request) => switch (request.path) {
        'auth/otp/verify' => (200, {'token': 'fixture', 'user': userJson}),
        'me' => (200, {'data': userJson}),
        _ => (204, null),
      },
    );
    final c = networkContainer(MemoryStorage(), adapter);
    addTearDown(c.dispose);
    final auth = c.read(authRepositoryProvider);
    await auth.requestOtp(user.phone);
    await auth.verifyOtp(user.phone, '123456');
    await auth.me();
    await c.read(profileRepositoryProvider).update(user.id, locale: 'en');
    await auth.logout();
    expect(adapter.requests, hasLength(5));
    expect(
      adapter.requests.every((request) => !request.followRedirects),
      isTrue,
    );
  });

  test('a delayed verification cannot overwrite a newer session', () async {
    final storage = MemoryStorage();
    final repo = FakeAuth();
    final c = makeContainer(storage, repo);
    addTearDown(c.dispose);
    await c.read(sessionProvider.future);
    final otp = c.read(otpProvider.notifier);
    await otp.request(user.phone);
    repo.gate = Completer<void>();
    final lateLogin = otp.verify('123456');
    final next = AuthUser.fromJson({...userJson, 'id': 42});
    await c.read(sessionProvider.notifier).accept((token: 'later', user: next));
    repo.gate!.complete();
    await expectLater(lateLogin, throwsA(isA<AppError>()));
    expect(c.read(sessionProvider).requireValue?.id, next.id);
    expect(storage.values[StorageKeys.token] == 'later', isTrue);
  });

  test(
    'logout also cancels an in-flight verification before token storage',
    () async {
      final storage = MemoryStorage();
      final repo = FakeAuth();
      final c = makeContainer(storage, repo);
      addTearDown(c.dispose);
      await c.read(sessionProvider.future);
      final otp = c.read(otpProvider.notifier);
      await otp.request(user.phone);
      repo.gate = Completer<void>();
      final lateLogin = otp.verify('123456');
      await c.read(sessionProvider.notifier).logout();
      repo.gate!.complete();
      await expectLater(lateLogin, throwsA(isA<AppError>()));
      expect(c.read(sessionProvider).requireValue, isNull);
      expect(storage.values.containsKey(StorageKeys.token), isFalse);
    },
  );

  testWidgets('going back during verification discards the late login', (
    t,
  ) async {
    final storage = MemoryStorage();
    final repo = FakeAuth();
    final c = makeContainer(storage, repo);
    addTearDown(c.dispose);
    c.read(routerProvider).go('/sign-in');
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const RestoApp()),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('phoneInput')), '501234567');
    await t.tap(find.byKey(const Key('requestOtp')));
    await t.pumpAndSettle();
    repo.gate = Completer<void>();
    await t.enterText(find.byKey(const Key('otpInput')), '123456');
    await t.tap(find.byKey(const Key('verifyOtp')));
    await t.pump();
    expect(repo.verifies, 1);
    expect(await t.binding.handlePopRoute(), isTrue);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('phoneInput')), findsOneWidget);
    repo.gate!.complete();
    await t.pumpAndSettle();
    expect(c.read(sessionProvider).requireValue, isNull);
    expect(storage.values.containsKey(StorageKeys.token), isFalse);
    expect(t.takeException(), isNull);
  });
}
