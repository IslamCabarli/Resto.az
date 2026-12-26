import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SentrySignal.install(MobileApp.kitchen);
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  String locale = 'az';
  try {
    locale = await const SecureAppStorage().read(StorageKeys.locale) ?? 'az';
  } catch (_) {
    /* Locale preference is optional. */
  }
  runApp(
    ProviderScope(
      overrides: [initialLocaleProvider.overrideWithValue(locale)],
      child: const KitchenApp(),
    ),
  );
}
