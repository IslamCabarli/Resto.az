import 'package:customer/app.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_device_test.dart' show waitFor;

// Run once with flutter test, then force-stop/start the SAME installed test APK.
// Do not rebuild/reinstall between phases: some Flutter install paths clear data.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Secure session survives a real process restart', (tester) async {
    const storage = SecureAppStorage();
    const phaseKey = 'test.persistence.phase';
    final phase = await storage.read(phaseKey);
    if (phase == 'restore') {
      expect(await storage.read(StorageKeys.token), isNotEmpty);
      await tester.pumpWidget(const ProviderScope(child: RestoApp()));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Profil'));
      await waitFor(tester, find.byKey(const Key('logout')));
      await tester.pumpAndSettle();
      expect(find.text('Murad'), findsOneWidget);
      await tester.tap(find.byKey(const Key('logout')));
      await tester.pumpAndSettle();
      expect(await storage.read(StorageKeys.token), isNull);
      expect(find.text('Bakının dadını kəşf et'), findsOneWidget);
      await storage.write(phaseKey, 'complete');
      // Test milestone only, no credentials or personal data.
      debugPrint('RESTO_PROCESS_RESTORE_AND_LOGOUT_PASS');
    } else {
      await storage.delete(StorageKeys.token);
      await storage.delete(StorageKeys.locale);
      await tester.pumpWidget(const ProviderScope(child: RestoApp()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daxil ol'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('phoneInput')), '501234567');
      await tester.tap(find.byKey(const Key('requestOtp')));
      await waitFor(tester, find.byKey(const Key('otpInput')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('otpInput')), '123456');
      await tester.tap(find.byKey(const Key('verifyOtp')));
      await waitFor(tester, find.byKey(const Key('logout')));
      await tester.pumpAndSettle();
      expect(await storage.read(StorageKeys.token), isNotEmpty);
      await storage.write(phaseKey, 'restore');
      debugPrint('RESTO_PROCESS_LOGIN_SAVED_PASS');
    }
    expect(tester.takeException(), isNull);
  });
}
