import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'core/l10n/generated/app_localizations.dart';
import 'core/router/app_router.dart';
import 'features/menu/presentation/cart_controller.dart';
import 'features/qr/presentation/table_links.dart';
import 'features/restaurants/presentation/restaurant_list_controller.dart';

class RestoApp extends ConsumerWidget {
  const RestoApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(tableLinkListenerProvider);
    // Restore /me only when a token exists; public browsing is never blocked.
    ref.listen(sessionProvider, (previous, next) {
      // The list route can be unmounted while the account changes. Clear
      // its provider state here too, before any later refresh can reuse GPS.
      if (leftDiscoveryOwner(previous, next)) {
        ref.invalidate(restaurantFiltersProvider);
        ref.invalidate(restaurantListProvider);
      }
      final oldUser = previous?.asData?.value;
      // Keep a guest cart through login, not across sign-out or user changes.
      if (oldUser != null &&
          next.asData != null &&
          oldUser.id != next.asData?.value?.id) {
        ref.invalidate(cartProvider);
        ref.invalidate(tableProvider);
      }
    });
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      locale: ref.watch(localeProvider),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
