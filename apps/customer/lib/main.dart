import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/l10n/locale_controller.dart';
import 'core/storage/app_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
