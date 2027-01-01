import 'dart:async';

import 'package:customer/app.dart';
import 'package:customer/core/l10n/generated/app_localizations.dart';
import 'package:customer/features/restaurants/data/restaurant_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'auth_test.dart' show FakeAuth, user;
import 'support/fakes.dart';
import 'support/restaurant_fakes.dart';

void main() {
  testWidgets('Phone validation, OTP error, resend lock, login and logout UI', (
    tester,
  ) async {
    final storage = MemoryStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(FakeAuth()),
        ],
        child: const RestoApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daxil ol'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('requestOtp')));
    await tester.pumpAndSettle();
    expect(
      find.text('9 rəqəmli Azərbaycan nömrəsi daxil edin.'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('phoneInput')), '501234567');
    await tester.tap(find.byKey(const Key('requestOtp')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextButton>(find.byKey(const Key('resendOtp'))).onPressed,
      isNull,
    );
    await tester.enterText(find.byKey(const Key('otpInput')), '999999');
    await tester.tap(find.byKey(const Key('verifyOtp')));
    await tester.pumpAndSettle();
    expect(find.text('Daxil etdiyiniz məlumatı yoxlayın.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('otpInput')), '123456');
    await tester.tap(find.byKey(const Key('verifyOtp')));
    await tester.pumpAndSettle();
    expect(find.text('Murad'), findsOneWidget);
    expect(storage.values[StorageKeys.token], 'test-token');
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    expect(storage.values[StorageKeys.token], isNull);
    expect(find.text('Bakının dadını kəşf et'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  for (final failure in ['network', 'server', 'storage', 'expired']) {
    testWidgets(
      'Logout $failure shows localized retry and hides only revoked profiles',
      (tester) async {
        final storage = MemoryStorage()
          ..values[StorageKeys.token] = 'saved-token';
        final repo = FakeAuth()..logoutGate = Completer<void>();
        final revoked = failure == 'storage' || failure == 'expired';
        if (revoked) {
          storage.failDeletes = true;
          if (failure == 'expired') {
            repo.logoutError = const AppError('unauthenticated', status: 401);
          }
        } else {
          repo.logoutError = failure == 'network'
              ? const AppError('network')
              : const AppError('server_error', status: 500);
        }
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storageProvider.overrideWithValue(storage),
              authRepositoryProvider.overrideWithValue(repo),
              restaurantRepositoryProvider.overrideWithValue(FakeRestaurants()),
            ],
            child: const RestoApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Profil'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('logout')));
        await tester.pump();
        expect(
          tester
              .widget<OutlinedButton>(find.byKey(const Key('logout')))
              .onPressed,
          isNull,
        );
        expect(repo.logouts, 1);
        repo.logoutGate!.complete();
        await tester.pumpAndSettle();
        final l = AppLocalizations.of(
          tester.element(find.byKey(const Key('logout'))),
        );
        final message = switch (failure) {
          'network' => l.errorNetwork,
          'storage' || 'expired' => l.errorStorage,
          _ => l.errorGeneric,
        };
        expect(find.text(message), findsOneWidget);
        expect(find.text('Murad'), revoked ? findsNothing : findsOneWidget);
        expect(find.text(user.phone), revoked ? findsNothing : findsOneWidget);
        expect(
          find.byKey(const Key('history')),
          revoked ? findsNothing : findsOneWidget,
        );
        expect(storage.values[StorageKeys.token] == 'saved-token', isTrue);
        expect(
          tester
              .widget<OutlinedButton>(find.byKey(const Key('logout')))
              .onPressed,
          isNotNull,
        );
        storage.failDeletes = false;
        repo
          ..logoutGate = null
          ..logoutError = null;
        await tester.tap(find.byKey(const Key('logout')));
        await tester.pumpAndSettle();
        expect(storage.values.containsKey(StorageKeys.token), isFalse);
        expect(find.text('Bakının dadını kəşf et'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      },
    );
  }
  for (final locale in ['az', 'en', 'ru']) {
    testWidgets('Phone screen fits a small screen in $locale', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageProvider.overrideWithValue(MemoryStorage()),
            authRepositoryProvider.overrideWithValue(FakeAuth()),
            initialLocaleProvider.overrideWithValue(locale),
          ],
          child: const RestoApp(),
        ),
      );
      await tester.pumpAndSettle();
      final labels = {'az': 'Daxil ol', 'en': 'Sign in', 'ru': 'Войти'};
      await tester.ensureVisible(find.text(labels[locale]!));
      await tester.tap(find.text(labels[locale]!));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('phoneInput')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
