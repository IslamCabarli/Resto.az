import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/app_error.dart';
import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../menu/presentation/cart_widgets.dart';
import '../data/order_repository.dart';
import '../domain/order.dart';
import 'order_screen.dart';
import 'order_widgets.dart';

final historyProvider = FutureProvider.autoDispose
    .family<OrderPage, ({int owner, int page})>((ref, key) {
      final cancel = CancelToken();
      ref.onDispose(cancel.cancel);
      return ref.watch(orderRepositoryProvider).history(key.page, cancel);
    }, retry: (_, _) => null);

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.orderHistory)),
      body: SafeArea(child: SignedInOrder(builder: (owner) => _History(owner))),
    );
  }
}

class _History extends ConsumerStatefulWidget {
  const _History(this.owner);
  final int owner;
  @override
  ConsumerState<_History> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<_History> {
  int page = 1;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final key = (owner: widget.owner, page: page);
    final provider = historyProvider(key);
    final data = ref.watch(provider);
    final locale = Localizations.localeOf(context).languageCode;
    return RefreshIndicator(
      onRefresh: () async {
        try {
          ref.invalidate(provider);
          await ref.read(provider.future);
        } catch (_) {
          /* Error rendered from provider below. */
        }
      },
      child: ListView(
        key: ValueKey(key),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (data.isLoading) const LinearProgressIndicator(),
          if (data.hasError) ...[
            Text(errorMessage(l, data.error!)),
            if (data.error is AppError &&
                (data.error as AppError).status == 401)
              TextButton(
                onPressed: () => context.pushNamed('phone'),
                child: Text(l.signIn),
              )
            else
              TextButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(l.retry),
              ),
          ] else if (data.asData?.value case final result?) ...[
            if (result.items.isEmpty) Text(l.historyEmpty),
            for (final order in result.items)
              Card(
                child: InkWell(
                  key: ValueKey('history-${order.id}'),
                  onTap: () async {
                    await context.pushNamed(
                      'order',
                      pathParameters: {'id': '${order.id}'},
                      extra: (owner: widget.owner, order: order),
                    );
                    if (mounted) ref.invalidate(provider);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.orderNumber(order.id),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          DateFormat.yMMMd(locale)
                              .add_Hm()
                              .format(order.createdAt.toLocal()),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${l.restaurantNumber(order.table.restaurantId)} · ${l.tableNumber(order.table.number)}',
                        ),
                        Text(
                          order.items.map((line) => line.name).join(', '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 16,
                          runSpacing: 6,
                          children: [
                            Text(orderStatusLabel(l, order.status)),
                            Text(
                              previewMoney(context, order.totalMinor),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
          if (page > 1 || data.asData?.value.meta.hasMore == true)
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.center,
              children: [
                if (page > 1)
                  IconButton(
                    tooltip: l.pagePrevious,
                    onPressed: () => setState(() => page--),
                    icon: const Icon(Icons.chevron_left),
                  ),
                Text(l.pageNumber(page)),
                if (data.asData?.value.meta.hasMore == true)
                  IconButton(
                    tooltip: l.pageNext,
                    onPressed: () => setState(() => page++),
                    icon: const Icon(Icons.chevron_right),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
