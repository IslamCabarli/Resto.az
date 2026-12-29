import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resto_core/resto_core.dart';

void main() {
  const portrait = ['DeviceOrientation.portraitUp'];
  const landscape = [
    'DeviceOrientation.landscapeLeft',
    'DeviceOrientation.landscapeRight',
  ];

  for (final (platform, size, customer, kitchen) in [
    (TargetPlatform.android, const Size(1080, 2340), portrait, portrait),
    (TargetPlatform.android, const Size(2340, 1080), portrait, portrait),
    (TargetPlatform.android, const Size(1799, 2400), portrait, portrait),
    (TargetPlatform.android, const Size(1800, 2400), null, landscape),
    (TargetPlatform.android, const Size(3000, 1920), null, landscape),
    (TargetPlatform.iOS, const Size(1080, 2340), null, landscape),
  ]) {
    testWidgets('$platform display $size at 3x', (t) async {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final display = t.view.display;
      display.devicePixelRatio = 3;
      display.size = size;
      addTearDown(display.reset);
      final calls = <Object?>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemChrome.setPreferredOrientations') {
            calls.add(call.arguments);
          }
          return null;
        },
      );
      await MobileApp.customer.applyStartupOrientation();
      expect(calls, [?customer]);
      calls.clear();
      await MobileApp.kitchen.applyStartupOrientation();
      expect(calls, [kitchen]);
    });
  }
}
