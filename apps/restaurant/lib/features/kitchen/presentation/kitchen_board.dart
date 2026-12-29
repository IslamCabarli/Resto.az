import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../menu/presentation/menu_panel.dart';
import '../data/kitchen_feed.dart';
import '../data/staff_orders.dart';
import '../domain/ticket.dart';
import 'board_controller.dart';

class KitchenBoard extends ConsumerStatefulWidget {
  const KitchenBoard(this.venue, {super.key});
  final int venue;
  @override
  ConsumerState<KitchenBoard> createState() => _KitchenBoardState();
}

class _KitchenBoardState extends ConsumerState<KitchenBoard>
    with WidgetsBindingObserver {
  late final BoardController board;
  int? highlight, table;
  Timer? clear;
  bool awakeFailed = false, foreground = true, showMenu = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    board =
        BoardController(
            widget.venue,
            ref.read(staffOrdersProvider),
            ref.read(feedProvider),
            alert,
          )
          ..addListener(checkAccess)
          ..start();
    keepAwake(true);
  }

  void checkAccess() {
    if (board.accessError != null) {
      clear?.cancel();
      keepAwake(false);
    }
  }

  Future<void> keepAwake(bool enable) async {
    try {
      await WakelockPlus.toggle(enable: enable);
      if (mounted && enable && awakeFailed) {
        setState(() => awakeFailed = false);
      }
    } catch (_) {
      if (mounted && enable) {
        setState(() {
          awakeFailed = true;
        });
      }
    }
  }

  Future<void> sound() async {
    if (Platform.isAndroid) {
      try {
        final ok = await const MethodChannel('az.resto.restaurant/alerts')
            .invokeMethod<bool>('newOrder');
        if (ok == true) return;
      } catch (_) {
        // Try the platform alert if the custom channel is unavailable.
      }
    }
    try {
      await SystemSound.play(SystemSoundType.alert);
    } catch (_) {
      /* Visual notification remains available on muted devices. */
    }
  }

  void alert(CustomerOrder ticket) {
    if (!mounted || !foreground) return;
    unawaited(sound());
    clear?.cancel();
    setState(() {
      highlight = ticket.id;
      table = ticket.table.number;
    });
    clear = Timer(const Duration(seconds: 6), dismiss);
  }

  void dismiss() {
    if (mounted) {
      setState(() {
        highlight = null;
        table = null;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      board.start();
      keepAwake(board.accessError == null);
      setState(() {
        foreground = true;
      });
    } else {
      clear?.cancel();
      board.stop();
      keepAwake(false);
      setState(() {
        foreground = false;
        highlight = null;
        table = null;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    clear?.cancel();
    board.dispose();
    keepAwake(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (!foreground) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: board,
      builder: (context, _) {
        if (board.accessError != null) {
          return Center(
            child: Text(board.accessError == 401 ? l.sessionError : l.denied),
          );
        }
        if (!board.loaded) {
          if (!board.refreshFailed) {
            return const Center(child: CircularProgressIndicator());
          }
          return Center(
            child: TextButton(
              onPressed: board.refresh,
              child: Text('${l.failure}  ${l.retry}'),
            ),
          );
        }
        final compact = MediaQuery.sizeOf(context).width < 600;
        final largeText = MediaQuery.textScalerOf(context).scale(16) > 23;
        final toggleLabel = showMenu ? l.ordersTab : l.menu;
        final toggleIcon = Icon(
          showMenu ? Icons.receipt_long : Icons.restaurant_menu,
        );
        void toggleMenu() => setState(() => showMenu = !showMenu);
        final connection = Row(
          children: [
            Icon(
              board.live ? Icons.sensors : Icons.wifi_off,
              size: 20,
              color: board.live
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.error,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  board.live ? l.live : l.polling,
                  key: const ValueKey('connection'),
                ),
              ),
            ),
          ],
        );
        return Column(
          children: [
            if (compact)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: connection,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  if (!compact) Expanded(child: connection),
                  Expanded(child: Text(l.venue(widget.venue))),
                  if (compact && largeText)
                    IconButton(
                      key: const ValueKey('toggle-menu'),
                      tooltip: toggleLabel,
                      onPressed: toggleMenu,
                      icon: toggleIcon,
                    )
                  else
                    TextButton.icon(
                      key: const ValueKey('toggle-menu'),
                      onPressed: toggleMenu,
                      icon: toggleIcon,
                      label: Text(toggleLabel),
                    ),
                  IconButton(
                    tooltip: l.refresh,
                    onPressed: board.refresh,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
            if (awakeFailed) Text(l.wakeFailed),
            if (board.refreshFailed || board.actionFailed)
              TextButton(
                onPressed: () {
                  setState(() {
                    board.actionFailed = false;
                  });
                  board.refresh();
                },
                child: Text(board.refreshFailed ? l.stale : l.updateError),
              ),
            if (table != null)
              Material(
                color: Theme.of(context).colorScheme.tertiaryContainer,
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(AppTheme.alertIcon),
                    ),
                    Expanded(
                      child: Text(
                        l.newTicket(table!),
                        key: const ValueKey('alert'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: l.dismiss,
                      onPressed: dismiss,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: showMenu
                  ? MenuPanel(
                      widget.venue,
                      board.denyAccess,
                      key: ValueKey((widget.venue, l.localeName)),
                    )
                  : LayoutBuilder(
                      builder: (context, box) {
                        final min = largeText ? 1080.0 : 780.0;
                        final row = Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final lane in Lane.values)
                              Expanded(child: _Lane(lane, board, highlight)),
                          ],
                        );
                        return box.maxWidth >= min
                            ? row
                            : SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: SizedBox(width: min, child: row),
                              );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _Lane extends StatelessWidget {
  const _Lane(this.lane, this.board, this.highlight);
  final Lane lane;
  final BoardController board;
  final int? highlight;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final orders = board.lane(lane);
    final (title, color, icon) = switch (lane) {
      Lane.fresh => (l.fresh, AppTheme.freshLane, Icons.receipt_long_outlined),
      Lane.preparing => (
        l.preparing,
        AppTheme.preparingLane,
        Icons.soup_kitchen_outlined,
      ),
      Lane.ready => (l.ready, AppTheme.forest, Icons.check_circle_outline),
    };
    return Container(
      key: ValueKey(lane),
      margin: const EdgeInsets.fromLTRB(6, 2, 6, 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppTheme.white),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: AppTheme.laneTitle)),
                Text(orders.length.toString(), style: AppTheme.laneTitle),
              ],
            ),
          ),
          Expanded(
            child: orders.isEmpty
                ? Center(child: Text(l.empty))
                : ListView.builder(
                    padding: const EdgeInsets.all(5),
                    itemCount: orders.length,
                    itemBuilder: (context, i) =>
                        _Ticket(orders[i], board, orders[i].id == highlight),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Ticket extends StatelessWidget {
  const _Ticket(this.order, this.board, this.highlighted);
  final CustomerOrder order;
  final BoardController board;
  final bool highlighted;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final title = switch (order.status) {
      OrderStatus.paid => l.accept,
      OrderStatus.accepted => l.start,
      OrderStatus.preparing => l.finish,
      _ => l.serve,
    };
    return Card(
      key: ValueKey('order-${order.id}'),
      color: highlighted
          ? Theme.of(context).colorScheme.tertiaryContainer
          : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.table(order.table.number),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              '${l.ticket(order.id)}  ·  ${DateFormat.Hm(l.localeName).format(order.createdAt.toLocal())}',
            ),
            const Divider(),
            for (final item in order.items) ...[
              Text(
                '${item.quantity} × ${item.name}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (item.note?.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    item.note!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              key: ValueKey('advance-${order.id}'),
              onPressed: board.busy(order.id) || board.refreshFailed
                  ? null
                  : () => board.advance(order),
              child: Text(title),
            ),
            if (board.busy(order.id)) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
