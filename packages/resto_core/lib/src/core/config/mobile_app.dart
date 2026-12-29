import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

enum MobileApp {
  customer,
  kitchen;

  Future<void> applyStartupOrientation() async {
    // Use the full display, not a potentially letterboxed app window. The
    // shortest side stays the same when switching from a landscape activity.
    if (defaultTargetPlatform == TargetPlatform.android) {
      final display =
          WidgetsBinding.instance.platformDispatcher.views.first.display;
      if (display.size.shortestSide / display.devicePixelRatio < 600) {
        await SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.portraitUp,
        ]);
        return;
      }
    }
    if (this == kitchen) {
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }
}
