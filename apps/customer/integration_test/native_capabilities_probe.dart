// Standalone TEST APK only. Build once, then force-stop/start the same APK.
// Phase 0 Maps installed; 1 Maps temporarily disabled; 2 Waze absent; 3 dialer;
// 4 pregranted foreground location. Host must verify the resumed activity too.
import 'package:customer/app.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/restaurants/data/location_service.dart';
import 'package:customer/features/restaurants/data/restaurant_links.dart';
import 'package:customer/features/restaurants/domain/restaurant.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class RecordingDeviceLauncher implements LinkLauncher {
  final modes = <LaunchMode>[];
  @override
  Future<bool> launch(Uri uri, LaunchMode mode) async {
    modes.add(mode);
    return const DeviceLinkLauncher().launch(uri, mode);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Native direction/dialer/location probe, never place a call', (
    tester,
  ) async {
    const storage = SecureAppStorage();
    const key = 'test.native.week2.phase';
    final phase = int.tryParse(await storage.read(key) ?? '') ?? 0;
    await tester.pumpWidget(const ProviderScope(child: RestoApp()));
    await tester.pumpAndSettle();
    final launcher = RecordingDeviceLauncher();
    final links = RestaurantLinks(launcher);
    if (phase <= 2) {
      final success = await links.directions(
        phase == 2 ? DirectionsApp.waze : DirectionsApp.googleMaps,
        Coordinates(40.3777, 49.892),
      );
      expect(success, isTrue);
      expect(
        launcher.modes,
        phase == 0
            ? [LaunchMode.externalNonBrowserApplication]
            : [
                LaunchMode.externalNonBrowserApplication,
                LaunchMode.externalApplication,
              ],
      );
      await storage.write(key, '${phase + 1}');
      debugPrint('RESTO_NATIVE_PHASE_${phase}_PASS');
    } else if (phase == 3) {
      expect(await links.phone('+994125551122'), isTrue);
      expect(launcher.modes.single, LaunchMode.externalApplication);
      await storage.write(key, '4');
      debugPrint('RESTO_NATIVE_PHASE_3_PASS');
    } else if (phase == 4) {
      final location = await const DeviceLocationService().locate();
      expect(location.latitude, closeTo(40.3777, 0.1));
      expect(location.longitude, closeTo(49.892, 0.1));
      await storage.delete(key);
      debugPrint('RESTO_NATIVE_PHASE_4_LOCATION_PASS');
    } else {
      fail('Unexpected native probe phase');
    }
  });
}
