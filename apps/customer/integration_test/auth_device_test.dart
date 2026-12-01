import 'package:customer/app.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 150; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('Timed out waiting for UI');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Real Prism HTTP: phone -> OTP -> secure persisted login', (
    tester,
  ) async {
    const storage = SecureAppStorage();
    await storage.delete(StorageKeys.token);
    await storage.delete(StorageKeys.locale);
    await tester.pumpWidget(const ProviderScope(child: RestoApp()));
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daxil ol'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('auth-phone-az');
    await tester.enterText(find.byKey(const Key('phoneInput')), '501234567');
    await tester.tap(find.byKey(const Key('requestOtp')));
    await waitFor(tester, find.byKey(const Key('otpInput')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextButton>(find.byKey(const Key('resendOtp'))).onPressed,
      isNull,
    );
    await binding.takeScreenshot('auth-otp-az');
    await tester.enterText(find.byKey(const Key('otpInput')), '123456');
    await tester.tap(find.byKey(const Key('verifyOtp')));
    await waitFor(tester, find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    expect(find.text('Murad'), findsOneWidget);
    expect(await storage.read(StorageKeys.token), isNotEmpty);
    await binding.takeScreenshot('auth-profile-az');
    expect(tester.takeException(), isNull);
    // Intentionally retain the MOCK token for the separate-process restart test.
  });
}
