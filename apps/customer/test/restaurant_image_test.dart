import 'package:customer/core/l10n/generated/app_localizations.dart';
import 'package:customer/features/restaurants/presentation/restaurant_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'Network cover is never blank while awaiting the first image frame',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const RestaurantImage(
            url: 'https://example.invalid/cover.jpg',
            height: 150,
          ),
        ),
      );
      expect(find.byIcon(Icons.restaurant_outlined), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.restaurant_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
