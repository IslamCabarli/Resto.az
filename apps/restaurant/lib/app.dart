import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'core/l10n/generated/app_localizations.dart';
import 'features/auth/presentation/staff_login.dart';
import 'features/kitchen/presentation/kitchen_board.dart';

class KitchenApp extends ConsumerWidget {
  const KitchenApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    debugShowCheckedModeBanner: false,
    onGenerateTitle: (context) => AppLocalizations.of(context).title,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    locale: ref.watch(localeProvider),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: const _Home(),
  );
}

class _Home extends ConsumerWidget {
  const _Home();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    Future<void> run(Future<void> Function() action) async {
      try {
        await action();
      } catch (error) {
        if (context.mounted &&
            !identical(ref.read(sessionProvider).error, error)) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(safeError(l, error))));
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.title),
        actions: [
          PopupMenuButton<String>(
            tooltip: l.language,
            icon: const Icon(Icons.language),
            onSelected: (v) =>
                run(() => ref.read(localeProvider.notifier).select(v)),
            itemBuilder: (_) => [
              for (final v in LocaleController.supported)
                PopupMenuItem(value: v, child: Text(v.toUpperCase())),
            ],
          ),
          if (session.asData?.value != null || session.hasError)
            IconButton(
              tooltip: l.signOut,
              onPressed: () =>
                  run(() => ref.read(sessionProvider.notifier).logout()),
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      body: SafeArea(
        child: session.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: TextButton(
              onPressed: () =>
                  run(() => ref.read(sessionProvider.notifier).retry()),
              child: Text('${safeError(l, error)} ${l.retry}'),
            ),
          ),
          data: (user) {
            if (user == null) return const StaffLogin();
            final venue = user.restaurantId;
            if (user.role != 'staff' || venue == null || venue <= 0) {
              return Center(child: Text(l.denied));
            }
            return KitchenBoard(venue, key: ValueKey((user.id, venue)));
          },
        ),
      ),
    );
  }
}
