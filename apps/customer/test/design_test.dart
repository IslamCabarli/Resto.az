import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'menu_cart_widget_test.dart' as menu;
import 'restaurant_list_widget_test.dart' as browse;
import 'support/restaurant_fakes.dart';

void main() {
  for (final lang in ['az', 'en', 'ru']) {
    for (final mode in Brightness.values) {
      testWidgets('$lang $mode browse and filter at 320px / 200%', (t) async {
        t.platformDispatcher.platformBrightnessTestValue = mode;
        t.platformDispatcher.textScaleFactorTestValue = 2;
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(320, 680);
        addTearDown(() {
          t.view.resetPhysicalSize();
          t.view.resetDevicePixelRatio();
          t.platformDispatcher.clearPlatformBrightnessTestValue();
          t.platformDispatcher.clearTextScaleFactorTestValue();
        });
        await browse.mount(t, FakeRestaurants(), locale: lang);
        expect(Theme.of(t.element(menu.key('scan-table'))).brightness, mode);
        final scan = find.descendant(
          of: menu.key('scan-table'),
          matching: find.byType(RichText),
        );
        expect(
          t.widget<RichText>(scan).text.style?.color,
          Theme.of(t.element(scan)).colorScheme.onPrimary,
        );
        await t.ensureVisible(menu.key('open-filters'));
        await t.pumpAndSettle();
        await t.tap(menu.key('open-filters'));
        await t.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(t.takeException(), isNull);
      });
      testWidgets('$lang $mode menu and cart at 320px / 200%', (t) async {
        t.platformDispatcher.platformBrightnessTestValue = mode;
        addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
        await menu.mount(t, locale: lang, scale: 2);
        expect(Theme.of(t.element(menu.key('menu-items'))).brightness, mode);
        for (final category in [1, 2]) {
          final label = find.descendant(
            of: menu.key('category-$category'),
            matching: find.byType(Text),
          );
          final context = t.element(label);
          final colors = Theme.of(context).colorScheme;
          expect(
            DefaultTextStyle.of(context).style.color,
            category == 1 ? colors.onPrimary : colors.onPrimaryContainer,
          );
        }
        await menu.press(t, 'plus-31');
        await menu.press(t, 'open-cart');
        expect(menu.key('note-31'), findsOneWidget);
        expect(
          t.getSize(menu.key('checkout')).height,
          greaterThanOrEqualTo(54),
        );
        expect(t.takeException(), isNull);
      });
    }
  }
}
