import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SentrySignal.install(MobileApp.customer);
  await MobileApp.customer.applyStartupOrientation();
  String locale = 'az';
  try {
    locale = await const SecureAppStorage().read(StorageKeys.locale) ?? 'az';
  } catch (_) {
    // A locale read failure must not prevent public browsing.
  }
  runApp(
    ProviderScope(
      overrides: [initialLocaleProvider.overrideWithValue(locale)],
      child: const RestoApp(),
    ),
  );
}
