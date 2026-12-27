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
          home: const Center(
            child: RestaurantImage(
              url: 'https://example.invalid/cover.jpg',
              height: 150,
            ),
          ),
        ),
      );
      final plate = find.byKey(const ValueKey('resto-plate'));
      expect(plate, findsOneWidget);
      expect(tester.getSize(plate).height, 150);
      await tester.pumpAndSettle();
      expect(plate, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
