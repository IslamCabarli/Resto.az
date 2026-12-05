import 'package:customer/app.dart';
import 'package:customer/core/l10n/locale_controller.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_test.dart' show FakeAuth;
import 'support/fakes.dart';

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
      await tester.scrollUntilVisible(find.text(labels[locale]!), 150);
      await tester.tap(find.text(labels[locale]!));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('phoneInput')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
