import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../settings/presentation/language_picker.dart';
import '../../profile/presentation/profile_options.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _busy = false;

  Future<void> _confirmDeletion(int owner) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(l.deleteAccountTitle),
        content: Text(l.deleteAccountInfo),
        actions: [
          TextButton(
            key: const Key('keep-account'),
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l.keepAccount),
          ),
          FilledButton(
            key: const Key('confirm-delete-account'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialog).colorScheme.error,
              foregroundColor: Theme.of(dialog).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.deleteAccount),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(sessionProvider.notifier).deleteAccount(owner);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.accountDeleted)));
      context.goNamed('restaurants');
    } catch (error) {
      if (!mounted) return;
      final message = error is AppError && error.status == 409
          ? l.deleteAccountPending
          : errorMessage(l, error);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    final owner = session.asData?.value?.id;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.profile),
        leading: IconButton(
          tooltip: l.backHome,
          onPressed: () => context.goNamed('restaurants'),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            session.when(
              loading: () => Semantics(
                label: l.pleaseWait,
                child: const Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Column(
                children: [
                  Text(errorMessage(l, error)),
                  TextButton(
                    onPressed: () => ref.read(sessionProvider.notifier).retry(),
                    child: Text(l.retry),
                  ),
                ],
              ),
              data: (user) => user == null
                  ? Column(
                      children: [
                        Text(l.guestNotice),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => context.pushNamed('phone'),
                          child: Text(l.signIn),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name ?? l.guestName,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(user.phone),
                        TextButton(
                          key: const Key('edit-name'),
                          onPressed: _busy
                              ? null
                              : () => showDialog<void>(
                                  context: context,
                                  builder: (_) =>
                                      NameEditor(user.id, user.name),
                                ),
                          child: Text(l.profileEdit),
                        ),
                        FilledButton(
                          key: const Key('history'),
                          onPressed: _busy
                              ? null
                              : () => context.pushNamed('history'),
                          child: Text(l.orderHistory),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 24),
            LanguagePicker(
              key: ValueKey(owner),
              saveToProfile: owner == null
                  ? null
                  : (locale) => ref
                        .read(sessionProvider.notifier)
                        .updateProfile(owner, locale: locale),
            ),
            const SizedBox(height: 24),
            if (session.value != null || session.hasError)
              OutlinedButton(
                key: const Key('logout'),
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        try {
                          await ref.read(sessionProvider.notifier).logout();
                          if (context.mounted) context.goNamed('restaurants');
                        } catch (error) {
                          // Cleanup failures already have an inline retry.
                          if (context.mounted &&
                              !identical(
                                ref.read(sessionProvider).error,
                                error,
                              )) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(errorMessage(l, error))),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
                child: Text(_busy ? l.pleaseWait : l.logout),
              ),
            if (owner != null) ...[
              const SizedBox(height: 16),
              LoyaltyCard(owner, key: ValueKey('loyalty-$owner')),
              if (session.asData?.value?.role == 'guest' &&
                  session.asData?.value?.restaurantId == null)
                TextButton(
                  key: const Key('delete-account'),
                  onPressed: _busy ? null : () => _confirmDeletion(owner),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  child: Text(l.deleteAccount),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
