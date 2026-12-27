import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../menu/presentation/cart_widgets.dart';

final loyaltyProvider = FutureProvider.autoDispose.family<Loyalty, int>((
  ref,
  owner,
) {
  final cancel = CancelToken();
  ref.onDispose(cancel.cancel);
  return ref.watch(profileRepositoryProvider).loyalty(cancel);
}, retry: (_, _) => null);

class LoyaltyCard extends ConsumerWidget {
  const LoyaltyCard(this.owner, {super.key});
  final int owner;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final provider = loyaltyProvider(owner);
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.loyaltyTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            ref
                .watch(provider)
                .when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.loyaltyError),
                      TextButton(
                        onPressed: () => ref.invalidate(provider),
                        child: Text(l.retry),
                      ),
                    ],
                  ),
                  data: (loyalty) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${loyalty.count}/${loyalty.requiredCount}',
                        key: const Key('loyalty-count'),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: loyalty.count / loyalty.requiredCount,
                        minHeight: 8,
                        borderRadius: AppTheme.controlRadius,
                        backgroundColor: Theme.of(context).colorScheme.surface,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${l.loyaltyMinimum}: ${previewMoney(context, loyalty.minimumMinor)}',
                      ),
                      Text(
                        '${l.couponLabel}: ${previewMoney(context, loyalty.rewardMinor)}',
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class NameEditor extends ConsumerStatefulWidget {
  const NameEditor(this.owner, this.original, {super.key});
  final int owner;
  final String? original;
  @override
  ConsumerState<NameEditor> createState() => _NameEditorState();
}

class _NameEditorState extends ConsumerState<NameEditor> {
  late final name = TextEditingController(text: widget.original);
  Object? failure;
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy) return;
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .updateProfile(widget.owner, name: name.text);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() {
          failure = error;
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider).asData?.value;
    if (session?.id != widget.owner) {
      return AlertDialog(
        content: Text(l.errorSession),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.close),
          ),
        ],
      );
    }
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(l.profileEdit),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('profile-name'),
              controller: name,
              enabled: !busy,
              decoration: InputDecoration(labelText: l.profileName),
            ),
            const SizedBox(height: 12),
            Text(l.profileVisibility),
            if (failure != null)
              Text(
                errorMessage(l, failure!),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: Text(l.close),
          ),
          FilledButton(
            key: const Key('save-profile'),
            onPressed: busy ? null : save,
            child: Text(busy ? l.pleaseWait : l.profileSave),
          ),
        ],
      ),
    );
  }
}
