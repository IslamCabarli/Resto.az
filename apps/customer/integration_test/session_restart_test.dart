import 'package:customer/app.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/auth/presentation/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_device_test.dart' show waitFor;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Fresh app root restores /me; logout clears token', (
    tester,
  ) async {
    const storage = SecureAppStorage();
    await storage.delete(StorageKeys.token);
    final setup = ProviderContainer();
    await setup.read(sessionProvider.future);
    final repo = setup.read(authRepositoryProvider);
    await repo.requestOtp('+994501234567');
    final result = await repo.verifyOtp('+994501234567', '123456');
    await setup.read(sessionProvider.notifier).accept(result);
    setup.dispose();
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
    expect(tester.takeException(), isNull);
  });
}
