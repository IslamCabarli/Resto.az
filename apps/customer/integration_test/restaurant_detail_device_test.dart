import 'package:customer/app.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_device_test.dart' show waitFor;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Prism HTTP: list to detail, reviews, menu placeholder and back',
    (tester) async {
      const storage = SecureAppStorage();
      await storage.delete(StorageKeys.token);
      await storage.delete(StorageKeys.locale);
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const RestoApp()),
      );
      await waitFor(tester, find.text('42 restoran'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('restaurant-search')),
        'Dolma',
      );
      await tester.pump(const Duration(milliseconds: 450));
      await waitFor(tester, find.text('42 restoran'));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('restaurant-1')));
      await waitFor(tester, find.byKey(const ValueKey('restaurant-name')));
      await tester.pumpAndSettle();
      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle();
      expect(find.text('Dolma House'), findsOneWidget);
      expect(find.text('Nizami küç. 12, Bakı'), findsOneWidget);
      await binding.takeScreenshot('restaurant-detail-az');
      await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
      await tester.pumpAndSettle();
      await waitFor(tester, find.text('Çox dadlı idi'));
      await binding.takeScreenshot('restaurant-reviews-az');
      await tester.ensureVisible(find.byKey(const ValueKey('view-menu')));
      await tester.tap(find.byKey(const ValueKey('view-menu')));
      await tester.pumpAndSettle();
      expect(
        find.text('Bu bölmə növbəti mərhələdə hazırlanacaq.'),
        findsOneWidget,
      );
      expect(c.read(routerProvider).state.uri.path, '/restaurants/1/menu');
      c.read(routerProvider).pop();
      await tester.pumpAndSettle();
      c.read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('restaurant-search')))
            .controller!
            .text,
        'Dolma',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
