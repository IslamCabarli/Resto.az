import 'package:customer/app.dart';
import 'package:customer/core/l10n/locale_controller.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Device language switch and persisted locale after root restart',
    (tester) async {
      const storage = SecureAppStorage();
      await storage.delete(StorageKeys.locale);
      await tester.pumpWidget(const ProviderScope(child: RestoApp()));
      await tester.pumpAndSettle();
      expect(find.text('Bakının dadını kəşf et'), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      expect(find.text('Discover the taste of Baku'), findsOneWidget);
      expect(await storage.read(StorageKeys.locale), 'en');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      final saved = await storage.read(StorageKeys.locale);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [initialLocaleProvider.overrideWithValue(saved!)],
          child: const RestoApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Discover the taste of Baku'), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Русский').last);
      await tester.pumpAndSettle();
      expect(find.text('Откройте вкус Баку'), findsOneWidget);
      await storage.delete(StorageKeys.locale);
    },
  );
}
